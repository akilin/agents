#!/usr/bin/env bash
# Brings the shared configs in templates/ into the git repo of the current directory and keeps the local edits of that repo.
# Paths are relative to the repo root. The file name of a path selects the template.
#
#   sync-configs.sh                       update every synced config
#   sync-configs.sh <path>...             add or update these configs
#   sync-configs.sh --adopt <path>...     keep the files of the repo and record the installed templates as synced
#   sync-configs.sh --check [--strict] [<path>...]
#                                         fail if the installed template is not the last synced one, and with --strict also on a local edit
#
# .sync-configs in the repo root has one line for each synced config: the blob hash of its last synced template and its path.
set -euo pipefail

templates=$(cd "$(dirname "$0")/templates" && pwd)
repo=$(git rev-parse --show-toplevel)
cd "$repo"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

stop() { echo "sync-configs: $*" >&2; exit 1; }

adopt_command() { echo "bash$(printf ' %q' "$0" --adopt "$@")"; }

read_lf() { tr -d '\r' < "$1"; }

template_file() { echo "$templates/${1##*/}"; }

is_relative_to_root() { [[ /$1/ != *//* && /$1/ != */./* && /$1/ != */../* ]]; }

load_template() {
  read_lf "$(template_file "$1")" > "$work/template"
  template_hash=$(git hash-object --stdin < "$work/template")
}

record() {
  local path
  synced[$1]=$template_hash
  for path in "${!synced[@]}"; do echo "${synced[$path]} $path"; done | LC_ALL=C sort -k 2 > .sync-configs
}

print_finding() {
  if [[ ! -f $1 ]]; then
    echo "$1 is missing"
  elif [[ ${synced[$1]:-} != "$template_hash" ]]; then
    echo "$1 is not in sync with the installed template"
  elif [[ $strict == true ]] && ! read_lf "$1" | cmp -s - "$work/template"; then
    echo "$1 has local edits"
  fi
}

show_differences() {
  read_lf "$1" | diff -u --label "template $1" --label "repo $1" "$work/template" - || true
}

read_last_synced_template() {
  local hash=${synced[$1]}
  git cat-file blob "$hash" 2>/dev/null ||
    curl -fsSL -H 'Accept: application/vnd.github.raw+json' "https://api.github.com/repos/akilin/agents/git/blobs/$hash" ||
    stop "cannot find the last synced template of $1 ($hash) in local git or in github.com/akilin/agents. $1 did not change."
}

write_merged() {
  local content
  # the x keeps the empty lines at the end, which $() removes
  content=$(cat "$work/merged"; echo x)
  content=${content%x}
  if grep -q $'\r$' "$1"; then content=${content//$'\n'/$'\r\n'}; fi
  printf '%s' "$content" > "$1"
}

merge() {
  local conflicts=0
  read_lf "$1" > "$work/merged"
  read_last_synced_template "$1" > "$work/base"
  git merge-file --diff3 -L repo -L 'last synced template' -L 'new template' "$work/merged" "$work/base" "$work/template" || conflicts=$?
  # 255 is an error, not a number of conflicts: git counts at most 127
  ((conflicts < 255)) || stop "git cannot merge $1. $1 did not change."
  write_merged "$1"
  ((conflicts == 0)) || stop "conflict in $1. Resolve the conflict markers in the file, then run:
$(adopt_command "$1")"
}

add() {
  mkdir -p "$(dirname "$1")"
  cp "$work/template" "$1"
}

mode=sync
strict=false
case ${1:-} in
  --adopt) mode=adopt; shift ;;
  --check)
    mode=check
    shift
    if [[ ${1:-} == --strict ]]; then strict=true; shift; fi
    ;;
esac
[[ ${1:-} != --* ]] || stop "unknown option $1"

declare -A synced=()
if [[ -f .sync-configs ]]; then
  while read -r hash path; do synced[$path]=$hash; done < <(read_lf .sync-configs)
fi

if (($# == 0)) && [[ $mode != adopt ]]; then set -- "${!synced[@]}"; fi
(($# > 0)) || stop "no config to work on. Name the configs, for example: .editorconfig"

for path in "$@"; do
  is_relative_to_root "$path" || stop "$path is not a path relative to the repo root, such as src/.editorconfig"
  [[ -f $(template_file "$path") ]] || stop "no template for $path. The templates are:
$(ls -A "$templates")"
done

if [[ $mode == check ]]; then
  findings=$(for path in "$@"; do load_template "$path"; print_finding "$path"; done)
  [[ -z $findings ]] || stop "$findings"
  exit
fi

unrecorded=()
for path in "$@"; do
  if [[ -f $path ]]; then
    ! grep -q '^<<<<<<< repo' "$path" || stop "$path still has conflict markers. Resolve them first."
    [[ -n ${synced[$path]:-} ]] || unrecorded+=("$path")
  elif [[ $mode == adopt ]]; then
    stop "$path does not exist, so there is nothing to adopt"
  fi
done
if [[ $mode == sync ]] && ((${#unrecorded[@]} > 0)); then
  stop "the repo has these configs, but .sync-configs does not list them: ${unrecorded[*]}. Nothing changed. To keep the files and start to sync them, run:
$(adopt_command "${unrecorded[@]}")"
fi

for path in "$@"; do
  load_template "$path"
  if [[ $mode == adopt ]]; then
    show_differences "$path"
  elif [[ ! -f $path ]]; then
    add "$path"
  elif [[ ${synced[$path]} != "$template_hash" ]]; then
    merge "$path"
  fi
  record "$path"
done
