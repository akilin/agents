# React approach rules

## State management

### Choose the simplest state that works

| State | Use for |
|---|---|
| Local state (`useState`) | UI state of one component |
| Lifted state | state shared between 2-3 sibling components |
| Context | theme, auth, locale: read often, written rarely |
| URL state (`searchParams`) | filters, pagination and other shareable UI state |
| Global store (Zustand, Redux) | complex client state shared across the app |

### No prop drilling deeper than 3 levels

When props pass through components that don't use them, introduce context or restructure the component tree.
