// ============================================================
// STATE — Immutable Model, Messages, Pure Update, Selection Logic
// FRP Core: UI = f(state) | state' = update(state, msg)
// ============================================================

import gleam/string
import gleam/list
import gleam/int
import gleam/option.{type Option} as opt

// -- MODEL ---------------------------------------------------
pub type Model {
  Model(
    text: String,
    mode: Mode,
    theme: Theme,
    stats: Stats,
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

pub type FocusMode { None FocusLine FocusParagraph FocusSentence }

pub type Stats {
  Stats(words: Int, chars: Int, lines: Int, urls: List(String), numbers: List(String), hashtags: List(String))
}

pub type Selection {
  Selection(start: Int, end: Int, text: String)
}

pub type Sidebar {
  Sidebar(open: Bool, active_doc: Option(String))
}

// Option type from gleam/option module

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
    stats: zero_stats(),
    selection: Selection(start: 0, end: 0, text: ""),
    sidebar: Sidebar(open: False, active_doc: opt.None),
    focus_mode: None,
    font_size_offset: 0,
  )
}

fn zero_stats() -> Stats {
  Stats(words: 0, chars: 0, lines: 1, urls: [], numbers: [], hashtags: [])
}

// -- UPDATE --------------------------------------------------
pub fn update(model: Model, msg: Msg) -> Model {
  case msg {
    Type(t) -> case string.starts_with(t, model.text) {
      True -> Model(..model, text: t, stats: analyze(t))
      False -> model
    }
    SetMode(m) -> Model(..model, mode: m)
    SetTheme(th) -> Model(..model, theme: th)
    Strikethrough -> Model(..model, text: apply_strikethrough(model.text, model.selection))
    CleanStrikethroughs -> Model(..model, text: remove_strikethroughs(model.text), stats: analyze(remove_strikethroughs(model.text)))
    DeleteAll -> Model(..model, text: "", stats: zero_stats())
    LoadSample -> { let s = sample_text() Model(..model, text: s, stats: analyze(s)) }
    ToggleSidebar -> Model(..model, sidebar: Sidebar(..model.sidebar, open: !model.sidebar.open))
    CycleFocusMode -> Model(..model, focus_mode: next_focus(model.focus_mode))
    ChangeFontSize(delta) -> Model(..model, font_size_offset: int.clamp(model.font_size_offset + delta, -6, 12))
    Select(sel) -> Model(..model, selection: sel)
  }
}

// -- ANALYSIS ------------------------------------------------
fn analyze(text: String) -> Stats {
  let lines = case text { "" -> 1 _ -> list.length(string.split(text, "\n")) }
  let words = string.split(text, " ") |> list.filter(fn(w) { w != "" }) |> list.length
  let toks = string.split(text, " ")
  Stats(
    words: words,
    chars: string.length(text),
    lines: lines,
    urls: list.filter(toks, fn(w) { string.starts_with(w, "http://") || string.starts_with(w, "https://") }),
    numbers: list.filter(toks, fn(w) { case int.parse(w) { Ok(_) -> True Error(_) -> False } }),
    hashtags: list.filter(toks, fn(w) { string.starts_with(w, "#") }),
  )
}

// -- SELECTION / STRIKETHROUGH -------------------------------
fn apply_strikethrough(text: String, sel: Selection) -> String {
  let before = string.slice(text, 0, sel.start)
  let after = string.slice(text, sel.end, string.length(text) - sel.end)
  before <> "~~" <> sel.text <> "~~" <> after
}

fn remove_strikethroughs(text: String) -> String {
  // Remove all ~~...~~ blocks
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
  case f { None -> FocusLine FocusLine -> FocusParagraph FocusParagraph -> FocusSentence FocusSentence -> None }
}

// -- SAMPLE TEXT ---------------------------------------------
fn sample_text() -> String {
  "\"It is the time you have wasted for your rose that makes your rose so important.\"

\"People have forgotten this truth,\" the fox said. \"But you must not forget it. You become responsible forever for what you have tamed. You are responsible for your rose.\"

\"What is essential is invisible to the eye,\" the little prince repeated, so that he would be sure to remember. \"It is the time you have wasted for your rose that makes your rose so important.\"

— Antoine de Saint-Exupéry, The Little Prince"
}
