# UI approach rules

## Color

### Semantic color tokens, not raw color values

Colors are named for their role, such as `text-primary`, `bg-surface` and `border-default`. In code that uses a color, take the first option that works:

1. Use a component or variant that carries the meaning, such as an error message component or a `variant="danger"` button. The call site then names no color.
2. Refer to the token by the name the styling API accepts: a theme color name, a utility class or a typed theme object. Don't write the CSS variable or generated class name behind that name.
3. If the styling API has no name for the role, register the role once in the theme or design-token config, then use option 2.

Raw references (hex, `rgb()`, `var(--…)`) belong only in the theme and token definition files. A `var(--…)` string in component code names a role but is still a magic string: nothing checks it, the editor can't complete it and a typo fails silently. Exception: in a stylesheet, when the tokens are plain CSS custom properties, `var(--…)` is the name the styling API accepts.

### Sufficient contrast

Text has a contrast ratio of at least 4.5:1 against its background, or 3:1 for large text.

### Color is never the only signal

When color conveys information, also convey it with an icon, text or a pattern.
