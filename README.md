# Clean Writer — Gleam

> A minimal, distraction-free writing application rebuilt in **Gleam** targeting JavaScript. Inspired by the original [clean-writer](https://clean-writer.vercel.app) React/TypeScript app, but distilled to its essence with pure functional reactive programming.

**🚀 Live Deploy:** [gleam-clean-writer-7jxt50dqo-senik.vercel.app](https://gleam-clean-writer-7jxt50dqo-senik.vercel.app)

![Screenshot](screenshot3.png)

---

## Table of Contents

- [Quick Start](#quick-start)
- [Architecture](#architecture)
- [Features](#features)
- [File Structure](#file-structure)
- [Design Principles](#design-principles)
  - [FRP — Functional Reactive Programming](#frp--functional-reactive-programming)
  - [DOP — Data-Oriented Programming](#dop--data-oriented-programming)
  - [SRP — Single Responsibility Principle](#srp--single-responsibility-principle)
- [RxJS-like Streams in Gleam](#rxjs-like-streams-in-gleam)
- [NLP Syntax Highlighting](#nlp-syntax-highlighting)
- [PWA Support](#pwa-support)
- [Theme System](#theme-system)
- [Keyboard Shortcuts](#keyboard-shortcuts)
- [Development](#development)
- [License](#license)

---

## Quick Start

```bash
# Clone
git clone <repo-url>
cd gleam-clean-writer

# Build
gleam build

# Serve
python3 -m http.server 8080

# Open http://localhost:8080
```

No bundler. No Vite. No npm. Just `gleam build` → static files.

---

## Architecture

```
┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐
│   index.html    │────▶│  Compiled JS    │────▶│   DOM / DOM     │
│  (Host + CSS)   │     │ (state/view/    │     │   Events        │
│                 │◄────│  stream/syntax) │◄────│                 │
└─────────────────┘     └─────────────────┘     └─────────────────┘
         │                                               │
         └──────────────── Stream Events ◄───────────────┘
```

The browser host is a thin layer. All business logic lives in compiled Gleam:

- **`state.gleam`** — Immutable model, message types, pure update function
- **`view.gleam`** — Pure function `Model → HTML string`
- **`syntax.gleam`** — Pure NLP token classification (zero dependencies)
- **`stream.gleam`** — RxJS-like reactive primitives via JS FFI
- **`main.gleam`** — Entry point (satisfies Gleam's requirement)

---

## Features

| Feature | Description |
|---------|-------------|
| **Typewriter Mode** | Append-only input. Backspace and middle-insertions are rejected. |
| **13 Themes** | Classic, Blueprint, Midnight, Sepia, Paper, Terminal, Warmth, Ocean, Forest, Flexoki Light/Dark, Apple Music, Spotify — exact original colors. |
| **NLP Highlighting** | Nouns, verbs, adjectives, adverbs, prepositions, conjunctions, articles detected in real-time. No ML — pure heuristics + dictionary. |
| **Strikethrough** | Select text → click **Strikethrough**. Renders as `~~text~~`. Click **Clean** to remove all struck blocks. |
| **Write / Preview** | Toggle between raw textarea and rendered HTML with syntax-colored words + markdown headings. |
| **Focus Mode** | Cycles through None → Line → Paragraph → Sentence dimming. |
| **Font Size** | A− / 0 / A+ with fluid `clamp()` typography. |
| **Sidebar + Bookmark** | Document sidebar with animated bookmark trigger (original UI parity). |
| **Export** | Download as `.md`. |
| **LocalStorage** | Text, theme, and font size persist across reloads. |
| **PWA** | Offline-capable with service worker + manifest. Installable on iOS/Android. |
| **RxJS Streams** | `Subject`, `map`, `filter`, `scan`, `merge` — implemented in Gleam with JS FFI. |
| **Responsive** | Panel hides on mobile. Theme dots shrink. Fluid typography. |

---

## File Structure

```
gleam-clean-writer/
├── src/
│   ├── main.gleam       # 15 lines — entry point
│   ├── state.gleam      # 150 lines — Model, Msg, pure update (FRP core)
│   ├── view.gleam       # 216 lines — HTML string generation with syntax highlighting
│   ├── syntax.gleam     # 324 lines — Heuristic English NLP classifier
│   └── stream.gleam     # 90 lines — RxJS-like reactive primitives
├── host/
│   └── subject.mjs      # JS backing for mutable stream cells
├── index.html           # Host page + CSS + event wiring
├── manifest.json        # PWA manifest
├── service-worker.js    # Offline cache strategy
├── screenshot*.png      # Browser screenshots
├── gleam.toml           # Project config
└── openspec/            # OpenSpec spec-driven dev artifacts
```

---

## Design Principles

### FRP — Functional Reactive Programming

```
UI = f(state)
state' = update(state, msg)
```

- `update(model, msg)` is **pure**. Same inputs → same outputs. No side effects.
- `view(model)` is **pure**. The entire DOM is a function of state.
- The browser host is the only place with side effects (DOM events, localStorage, downloads).

### DOP — Data-Oriented Programming

- State is plain **immutable records**: `Model`, `Stats`, `SyntaxData`, `Selection`.
- No opaque objects. No hidden state. Data and logic are separate.
- The syntax analyzer transforms `String → SyntaxData` with pure functions.

### SRP — Single Responsibility Principle

| Module | Responsibility |
|--------|---------------|
| `state.gleam` | What the app knows + how it changes |
| `view.gleam` | How the app looks |
| `syntax.gleam` | How text is analyzed |
| `stream.gleam` | How events flow |
| `index.html` | How the app talks to the browser |

---

## RxJS-like Streams in Gleam

Gleam is immutable. Mutable subscriber lists live in JS via FFI:

```gleam
import stream

let clicks = stream.subject()
let doubled = stream.map(clicks, fn(n) { n * 2 })
let sum = stream.scan(clicks, 0, fn(acc, n) { acc + n })

stream.subscribe(doubled, fn(n) { io.println(int.to_string(n)) })
stream.next(clicks, 5)  // prints "10"
```

**Available operators:** `subject`, `next`, `subscribe`, `unsubscribe`, `map`, `filter`, `scan`, `merge`.

**Host backing:** `host/subject.mjs` provides mutable `Subject` and `MutableCell` implementations.

---

## NLP Syntax Highlighting

Zero dependencies. No ML models. Pure heuristic classification:

1. **Dictionary lookup** — 300+ common English words pre-tagged
2. **Suffix heuristics**:
   - `-ly` → Adverb
   - `-ful`, `-ous`, `-ive`, `-able`, `-al`, `-ic` → Adjective
   - `-ing`, `-ed`, `-en`, `-ize` → Verb
   - Capitalized mid-sentence → Proper noun
3. **Structural patterns**:
   - `http://` / `https://` → URL
   - `#...` → Hashtag
   - All digits → Number

Preview mode renders each word in a color-coded `<span>`:

| Category | Color |
|----------|-------|
| Nouns | Orange (`#d97706`) |
| Verbs | Blue (`#2563eb`) |
| Adjectives | Green (`#059669`) |
| Adverbs | Purple (`#7c3aed`) |
| Prepositions/Conjunctions | Gray |
| Articles | Light gray |
| URLs | Theme accent + underline |
| Numbers | Red (`#dc2626`) |
| Hashtags | Pink (`#db2777`) |

---

## PWA Support

- **`manifest.json`** — Installable app with icons
- **`service-worker.js`** — Cache-first strategy for offline writing
- **Meta tags** — `theme-color`, `apple-mobile-web-app-capable`, viewport-fit

Install on iOS: Safari → Share → Add to Home Screen.

---

## Theme System

13 themes with exact hex colors from the original clean-writer:

```css
.theme-classic   { --bg:#FDFBF7; --fg:#333; --accent:#F15060; }
.theme-blueprint { --bg:#0078BF; --fg:#FDFBF7; --accent:#FFE800; }
.theme-midnight  { --bg:#1a1a2e; --fg:#e8e8e8; --accent:#00d9ff; }
/* ...etc */
```

Themes are CSS custom properties applied to `<body>`. Every UI element reads from these variables — no hardcoded colors in components.

---

## Keyboard Shortcuts

Handled implicitly by browser + textarea:

- **Type** → Appends characters
- **Enter** → New line
- **Backspace** → Rejected (typewriter discipline)

Toolbar actions available via bottom pill buttons.

---

## Development

```bash
gleam build        # Compile to JS
gleam test         # Run unit tests
gleam run          # (Erlang target — not used here)
```

The project targets JavaScript only. The compiled output lives in `build/dev/javascript/clean_writer/` and is loaded by `index.html` via ES module imports.

---

## License

MIT
