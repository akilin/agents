# UI Prototype

Generate **several radically different UI variations** on a single route, switchable from a floating bottom bar. The user flips between variants in the browser, picks one (or steals bits from each), then throws the rest away.

If the question is about logic/state rather than what something looks like, this is the wrong branch. Use [LOGIC.md](LOGIC.md).

## When this is the right shape

- "What should this page look like?"
- "I want to see a few options for this dashboard before committing."
- "Try a different layout for the settings screen."
- Any time the user would otherwise spend a day picking between three vague mockups in their head.

## Two sub-shapes: strongly prefer sub-shape A

A UI prototype is much easier to judge when it's **butting up against the rest of the app**: real header, real sidebar, real data, real density. A throwaway route on its own is a vacuum: every variant looks fine in isolation. Default to sub-shape A whenever there's a plausible existing page to host the variants. Only reach for sub-shape B if the prototype genuinely has no nearby home.

### Sub-shape A: adjustment to an existing page (preferred)

The route already exists. Variants are rendered **on the same route**, gated by a `?variant=` URL search param. The existing data fetching, params, auth and submit handlers all stay. Only the rendering swaps. This is the default; pick it unless there's a specific reason not to.

If the prototype is for something that doesn't yet have a page but *would naturally live inside one* (a new section of the dashboard, a new card on the settings screen, a new step in an existing flow), it's still sub-shape A. Mount the variants inside the host page.

### Sub-shape B: a new page (last resort)

Only use this when the thing being prototyped genuinely has no existing page to live inside (e.g. an entirely new top-level surface, or a flow that can't be embedded anywhere sensible).

Create a **throwaway route** following whatever routing convention the project already uses. Don't invent a new top-level structure. Name it so it's obviously a prototype (e.g. include the word `prototype` in the path or filename). Same `?variant=` pattern.

Before committing to sub-shape B, sanity-check: is there really no existing page this could be embedded in? An empty route hides design problems that a populated one would expose.

In both sub-shapes the floating bottom bar is identical.

## Process

### 1. State the question and pick N

Default to **3-5 variants**.

For a redesign of an existing page, make the current design the first variant and name it `Current`. It is extra: it does not count toward the default of 3-5, or toward the number of variants that the user asked for.

Write down the plan in one line, in the prototype's location or a top-of-file comment:

> "Three variants of the settings page, switchable via `?variant=`, on the existing `/settings` route."

This works whether the user is here to push back or not.

### 2. Generate radically different variants

Draft each variant. Hold each one to:

- The page's purpose and the data it has access to.
- The project's component library / styling system (TailwindCSS, shadcn, MUI, plain CSS, whatever).
- A clear exported component name, e.g. `VariantA`, `VariantB`, `VariantC`.

Variants must be **structurally different**: different layout, different information hierarchy, different primary affordance, not just different colours. Three slightly-tweaked card grids isn't a UI prototype, it's wallpaper. If two drafts come out too similar, redo one with explicit "do not use a card grid" guidance.

The switcher bar from step 3 floats above the bottom of the page. Design each variant as if the bar is not there. Do not add padding or move content to keep the page clear of it: the user can hide the bar with `H`.

### 3. Add the switcher

Use the ready-made switcher, which sits next to this file. **Do not write your own switcher, and do not restyle this one.** The user knows its keys and its look, so it must be the same in every prototype.

Copy the files with `cp` into the prototype's folder. Do not retype them. You do not need to read them: step 4 shows all that you need.

- **React**: [PrototypeSwitcher.tsx](PrototypeSwitcher.tsx) and [prototype-switcher.js](prototype-switcher.js).
- **Plain HTML, or another framework**: only [prototype-switcher.js](prototype-switcher.js).

It has no other dependencies, and it contains its own styles. It handles the bar, the hotkeys, the likes and the `?variant=` URL param.

Give each variant a short name that says what is different about it, e.g. `Sidebar layout`. The variants have the letters `A`, `B`, `C`, … as keys.

Do not rename, reorder, add or remove variants while the user is still choosing. The switcher sees a changed list as a new round and clears the user's likes.

### 4. Wire the variants

**React.** Pass the variants by name. The component gives them the letters in order, shows only the open one, and leaves the bar out of production builds. In a test (`NODE_ENV` is `test`) it renders only the open variant, without the bar. It needs React 19.2 or later.

```tsx
import { PrototypeSwitcher } from './PrototypeSwitcher';

export function JobsPage() {
  const jobs = useJobs(); // Existing data fetching stays here, above the variants.

  return (
    <PrototypeSwitcher
      variants={{
        'Table': <JobsTable jobs={jobs} />,
        'Board': <JobsBoard jobs={jobs} />,
      }}
    />
  );
}
```

Each variant keeps its own state while another one is open. State that the user wants to see in every variant, such as filters, a selected row or form input, belongs above the switcher: keep it in the page and pass it to each variant as props.

**Plain HTML.** Put `data-variant` and `data-name` on each variant, and `hidden` on all but the first. The switcher shows one and hides the rest. The page also works when the user double-clicks the file.

```html
<main data-variant="A" data-name="Table">…</main>
<main data-variant="B" data-name="Board" hidden>…</main>

<prototype-switcher></prototype-switcher>
<script src="prototype-switcher.js"></script>
```

**Another framework.** Put a `<prototype-switcher>` element on the page, with a `variants` attribute that contains JSON: `[{"key":"A","name":"Table"}]`. Render the variant that is in `?variant=`, and render again on the `variantchange` event on `window` (`event.detail.key`). Leave the element out of production builds, so a stray prototype merge can't ship the bar to users.

For sub-shape A (existing page), keep all the existing data fetching above the variants, so only the rendered subtree changes. For sub-shape B (new page), the throwaway route mounts the variants in the same way.

### 5. Hand it over

Surface the URL (and the `?variant=` keys). The user will flip through whenever they get to it. The interesting feedback is usually **"I want the header from B with the sidebar from C"**, which is the actual design they want.

### 6. Capture the answer and clean up

Once a variant has won, capture the answer (which variant and why), then capture the prototype the way the [SKILL](SKILL.md) describes. Fold the winner into the real code and move the rest onto the throwaway branch, not into main:

- **Sub-shape A**: fold the winner into the existing page; drop the losing variants and the switcher files from main.
- **Sub-shape B**: promote the winning variant to a real route; drop the throwaway route and the switcher files from main.

The full set of variants is the primary source, so it lands on the throwaway branch, not the bin, since variant components and the switcher left in the main branch rot fast and confuse the next reader.

## Anti-patterns

- **Variants that differ only in colour or copy.** That's a tweak, not a prototype. Real variants disagree about structure.
- **Sharing too much code between variants.** A shared `<Header>` is fine; a shared `<Layout>` defeats the point. Each variant should be free to throw out the layout.
- **Wiring variants to new real mutations.** Keep the submit handler that the page already has, and pass it to each variant. If a variant needs a mutation that the page does not have, point it at a stub: the question is "what should this look like", not "does the backend work".
- **Promoting the prototype directly to production.** The variant code was written under prototype constraints (no tests, minimal error handling). Rewrite it properly when you fold it in.
