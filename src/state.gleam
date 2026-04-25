// ============================================================
// STATE — Immutable Model, Messages, Pure Update, Selection Logic
// FRP Core: UI = f(state) | state' = update(state, msg)
// ============================================================

import gleam/string
import gleam/list
import gleam/int
import gleam/option.{type Option} as opt
import syntax.{type SyntaxData}

// -- MODEL ---------------------------------------------------
pub type Model {
  Model(
    text: String,
    mode: Mode,
    theme: Theme,
    stats: Stats,
    syntax: SyntaxData,
    selection: Selection,
    sidebar: Sidebar,
    focus_mode: FocusMode,
    font_size_offset: Int,
  )
}

pub type Mode { Write Preview }

pub type Theme {
  Classic Blueprint Midnight Sepia Paper Terminal Warmth Ocean Forest
  FlexokiLight FlexokiDark AppleMusic Spotify
}

pub type FocusMode { NoFocus FocusLine FocusParagraph FocusSentence }

pub type Stats {
  Stats(words: Int, chars: Int, lines: Int)
}

pub type Selection {
  Selection(start: Int, end: Int, text: String)
}

pub type Sidebar {
  Sidebar(open: Bool, active_doc: Option(String))
}

// -- MSG -----------------------------------------------------
pub type Msg {
  Type(String)
  SetMode(Mode)
  SetTheme(Theme)
  Strikethrough
  CleanStrikethroughs
  DeleteAll
  LoadSample
  ToggleSidebar
  CycleFocusMode
  ChangeFontSize(Int)
  Select(Selection)
}

// -- INIT ----------------------------------------------------
pub fn init() -> Model {
  Model(
    text: "",
    mode: Write,
    theme: Classic,
    stats: Stats(words: 0, chars: 0, lines: 1),
    syntax: syntax.analyze_tokens(""),
    selection: Selection(start: 0, end: 0, text: ""),
    sidebar: Sidebar(open: False, active_doc: opt.None),
    focus_mode: NoFocus,
    font_size_offset: 0,
  )
}

// -- UPDATE --------------------------------------------------
pub fn update(model: Model, msg: Msg) -> Model {
  case msg {
    Type(t) -> case string.starts_with(t, model.text) {
      True -> {
        let stats = analyze_stats(t)
        Model(..model, text: t, stats: stats, syntax: syntax.analyze_tokens(t))
      }
      False -> model
    }
    SetMode(m) -> Model(..model, mode: m)
    SetTheme(th) -> Model(..model, theme: th)
    Strikethrough -> Model(..model, text: apply_strikethrough(model.text, model.selection))
    CleanStrikethroughs -> {
      let cleaned = remove_strikethroughs(model.text)
      Model(..model, text: cleaned, stats: analyze_stats(cleaned), syntax: syntax.analyze_tokens(cleaned))
    }
    DeleteAll -> Model(..model, text: "", stats: Stats(words: 0, chars: 0, lines: 1), syntax: syntax.analyze_tokens(""))
    LoadSample -> {
      let s = sample_text()
      Model(..model, text: s, stats: analyze_stats(s), syntax: syntax.analyze_tokens(s))
    }
    ToggleSidebar -> Model(..model, sidebar: Sidebar(..model.sidebar, open: !model.sidebar.open))
    CycleFocusMode -> Model(..model, focus_mode: next_focus(model.focus_mode))
    ChangeFontSize(delta) -> Model(..model, font_size_offset: int.clamp(model.font_size_offset + delta, -6, 12))
    Select(sel) -> Model(..model, selection: sel)
  }
}

// -- ANALYSIS ------------------------------------------------
fn analyze_stats(text: String) -> Stats {
  let lines = case text { "" -> 1 _ -> list.length(string.split(text, "\n")) }
  let words = string.split(text, " ") |> list.filter(fn(w) { w != "" }) |> list.length
  Stats(words: words, chars: string.length(text), lines: lines)
}

// -- SELECTION / STRIKETHROUGH -------------------------------
fn apply_strikethrough(text: String, sel: Selection) -> String {
  let before = string.slice(text, 0, sel.start)
  let after = string.slice(text, sel.end, string.length(text) - sel.end)
  before <> "~~" <> sel.text <> "~~" <> after
}

fn remove_strikethroughs(text: String) -> String {
  case string.split(text, "~~") {
    [] -> text
    parts -> remove_pairs(parts, "")
  }
}

fn remove_pairs(parts: List(String), acc: String) -> String {
  case parts {
    [] -> acc
    [a] -> acc <> a
    [a, _skipped, ..rest] -> remove_pairs(rest, acc <> a)
  }
}

// -- FOCUS MODE CYCLING --------------------------------------
fn next_focus(f: FocusMode) -> FocusMode {
  case f { NoFocus -> FocusLine FocusLine -> FocusParagraph FocusParagraph -> FocusSentence FocusSentence -> NoFocus }
}

// -- SAMPLE TEXT ---------------------------------------------
fn sample_text() -> String {
  "\"It is the time you have wasted for your rose that makes your rose so important.\"

\"People have forgotten this truth,\" the fox said. \"But you must not forget it. You become responsible forever for what you have tamed. You are responsible for your rose.\"

\"What is essential is invisible to the eye,\" the little prince repeated, so that he would be sure to remember. \"It is the time you have wasted for your rose that makes your rose so important.\"

— Antoine de Saint-Exupéry, The Little Prince"
}
