# Spec: Gleam Clean Writer

## Objective
A minimal, distraction-free writing application that replicates the core essence and UI parity of `clean-writer` (React/TypeScript) in Gleam targeting JavaScript. The app runs in a browser with no build toolchain beyond `gleam build`.

Success criteria:
- [x] Single `gleam build` produces a working app
- [x] Typewriter input (append-only, no backspace editing)
- [x] Real-time word/char/line stats + token detection (URLs, numbers, hashtags)
- [x] Write / Preview mode toggle with minimal markdown rendering
- [x] 13 theme presets matching original clean-writer colors exactly
- [x] Export text as `.md` file
- [x] LocalStorage persistence
- [x] UI parity: top-right theme dots, centered editor, right-side panel, bottom toolbar
- [x] Under 200 lines of Gleam source (actual: ~185)
- [x] Follows SRP, FRP, DOP principles

## Tech Stack
- **Language:** Gleam 1.16.0
- **Target:** JavaScript (browser)
- **Stdlib:** gleam_stdlib 1.0.0
- **Framework:** None (vanilla JS interop via FFI)
- **Build:** `gleam build` → output loaded by `index.html`

## Commands
```bash
gleam build              # Compile Gleam → JS
gleam test               # Run unit tests
python3 -m http.server   # Serve index.html + build/
```

## Project Structure
```
src/
  main.gleam      # Entry point (16 lines)
  state.gleam     # Model, Msg, pure update + analysis (68 lines)
  view.gleam      # Pure HTML string generation matching original UI (101 lines)
index.html        # Host page + CSS mirroring original Tailwind layout
```

## Code Style
- Immutable data only; no mutations
- Pipeline operator (`|>`) for data flow
- Explicit type annotations on public functions
- Human-friendly block comments above each module
- SRP: state, view, and main are separate modules
- FRP: UI = f(state), update is a pure function
- DOP: data is plain records, logic is pure functions

## Testing Strategy
- Unit tests in `test/` for `state.gleam` pure functions
- Manual browser verification for DOM/FFI

## Boundaries
- Always: Keep functions pure; side effects only in JS host
- Ask first: Adding dependencies beyond `gleam_stdlib`
- Never: Use lustre or other frameworks (dependency hell); mutate state in place

## Success Criteria
- App loads and renders without console errors
- Typewriter mode rejects deletions and middle-insertions
- Theme switching applies exact original colors
- Analysis panel updates in real time
- Export downloads a `.md` file
- State persists across reloads

## Open Questions
- None; scope locked to minimal MVP with UI parity.
