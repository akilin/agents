# Browser

Use Playwright CLI (`playwright-cli --help`). The devcontainer installs it with `npm install -g @playwright/cli@latest` and `playwright-cli install-browser`.

## Reproduce

Open the browser the report names: `--browser=chromium`, `firefox` or `webkit` (Safari). Default to `chromium`. For a phone, add `--device="iPhone 15"`.

Follow the steps up to the action that triggers the bug. This is the one-click state. Take the action, then check the page, `console` and `requests`.

A failed or wrong response means the backend: save the request and read the backend notes. Otherwise save the responses for the frontend tests.

## Setup script

Write `repro-<name>.sh` at the repo root. It rebuilds the one-click state:

1. If the app isn't running, print the start command and exit.
2. Create the data through the API with `curl`. Add a unique suffix per run, e.g. `repro-user-$(date +%s)`.
3. Log in and open the page in a named session (`-s=repro-<name>`) with the same browser. Use selectors, not snapshot refs.
4. Print the login, the action and the symptom. If the symptom shows only in the console, say to run `playwright-cli -s=repro-<name> console`.
5. Run `playwright-cli show --port=<port> --host=127.0.0.1`. Without `--host`, VS Code can't forward the port.

Read credentials from environment variables.

Write to the database only for state the API can't create. Use its CLI (`psql`, `sqlcmd`, `mysql`) and its environment variables (`PG*`, `SQLCMD*`). The values are in the project's dev config. The script refuses to write to a host that isn't local.

Run the script, take the action and confirm the symptom. Then run it again in the background, so the session you hand over is fresh. Delete `.playwright-cli/`.
