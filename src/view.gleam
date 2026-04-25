// ============================================================
// VIEW — Pure Function: Model → HTML String
// Mirrors original clean-writer: sidebar, bookmark, toolbar,
// theme dots, centered editor, right-side analysis panel.
// Preview mode renders syntax-highlighted words + strikethrough.
// ============================================================

import gleam/string
import gleam/list
import gleam/int
import syntax.{type SyntaxData}
import state.{
  type Model, type Stats, type Sidebar,
  Write, Preview, Classic, Blueprint, Midnight, Sepia, Paper, Terminal, Warmth,
  Ocean, Forest, FlexokiLight, FlexokiDark, AppleMusic, Spotify,
  NoFocus as NoFocusMode, FocusLine, FocusParagraph, FocusSentence,
}

pub fn view(model: Model) -> String {
  let editor = case model.mode {
    Write -> "<textarea id='editor' class='editor' spellcheck='false'>" <> escape(model.text) <> "</textarea>"
    Preview -> "<div class='preview'>" <> render_preview(model.text, model.syntax) <> "</div>"
  }
  let focus_cls = case model.focus_mode {
    FocusLine -> " focus-line"
    FocusParagraph -> " focus-paragraph"
    FocusSentence -> " focus-sentence"
    NoFocusMode -> ""
  }

  "<div class='app" <> focus_cls <> "'>"
  <> sidebar_html(model.sidebar)
  <> bookmark_html(model.sidebar.open)
  <> "<div class='top-bar'>"
  <> "<div class='theme-dots'>"
  <> dot("classic", "#F15060", model.theme == Classic)
  <> dot("blueprint", "#FFE800", model.theme == Blueprint)
  <> dot("midnight", "#00d9ff", model.theme == Midnight)
  <> dot("sepia", "#8b6914", model.theme == Sepia)
  <> dot("paper", "#2563EB", model.theme == Paper)
  <> dot("terminal", "#00FF00", model.theme == Terminal)
  <> dot("warmth", "#D97706", model.theme == Warmth)
  <> dot("ocean", "#38BDF8", model.theme == Ocean)
  <> dot("forest", "#4ADE80", model.theme == Forest)
  <> dot("flexoki-light", "#205EA6", model.theme == FlexokiLight)
  <> dot("flexoki-dark", "#4385BE", model.theme == FlexokiDark)
  <> dot("apple-music", "#FC3C44", model.theme == AppleMusic)
  <> dot("spotify", "#1DB954", model.theme == Spotify)
  <> "</div>"
  <> "</div>"
  <> "<main class='main-area'>"
  <> "<div class='editor-container'>" <> editor <> "</div>"
  <> "</main>"
  <> "<div class='syntax-panel'>" <> stats_view(model.stats, model.syntax) <> "</div>"
  <> "<footer class='bottom-bar'>"
  <> "<div class='actions'>"
  <> pill("Write", "mode-write", model.mode == Write)
  <> pill("Preview", "mode-preview", model.mode == Preview)
  <> pill("Strikethrough", "strikethrough", False)
  <> pill("Clean", "clean", False)
  <> pill("Sample", "sample", False)
  <> pill("Focus", "focus", model.focus_mode != NoFocusMode)
  <> pill("A−", "font-minus", False)
  <> pill(int.to_string(model.font_size_offset), "font-reset", model.font_size_offset == 0)
  <> pill("A+", "font-plus", False)
  <> pill("Delete", "delete", False)
  <> pill("Export", "export", False)
  <> "</div>"
  <> "</footer>"
  <> "</div>"
}

fn dot(id: String, color: String, active: Bool) -> String {
  let cls = case active { True -> "dot active" False -> "dot" }
  "<button class='" <> cls <> "' data-action='theme-" <> id <> "' style='background:" <> color <> "' aria-label='Theme " <> id <> "'></button>"
}

fn pill(label: String, action: String, active: Bool) -> String {
  let cls = case active { True -> "pill active" False -> "pill" }
  "<button class='" <> cls <> "' data-action='" <> action <> "'>" <> label <> "</button>"
}

fn sidebar_html(sb: Sidebar) -> String {
  let display = case sb.open { True -> "block" False -> "none" }
  "<div class='sidebar-overlay' data-action='close-sidebar' style='display:" <> display <> "'>"
  <> "<div class='sidebar' data-stop-propagation>"
  <> "<div class='sidebar-head'>"
  <> "<span>Documents</span>"
  <> "<button class='sidebar-close' data-action='close-sidebar'>×</button>"
  <> "</div>"
  <> "<div class='sidebar-body'>"
  <> "<div class='doc-item active'><span class='doc-dot'></span>Untitled</div>"
  <> "</div>"
  <> "</div>"
  <> "</div>"
}

fn bookmark_html(open: Bool) -> String {
  case open {
    True -> ""
    False -> "<button class='bookmark' data-action='toggle-sidebar' aria-label='Open documents sidebar'></button>"
  }
}

fn stats_view(s: Stats, data: SyntaxData) -> String {
  "<div class='panel-head'>Analysis</div>"
  <> "<div class='stat-row'><span>Words</span><span>" <> int.to_string(s.words) <> "</span></div>"
  <> "<div class='stat-row'><span>Chars</span><span>" <> int.to_string(s.chars) <> "</span></div>"
  <> "<div class='stat-row'><span>Lines</span><span>" <> int.to_string(s.lines) <> "</span></div>"
  <> token_block("Nouns", data.nouns, "noun")
  <> token_block("Verbs", data.verbs, "verb")
  <> token_block("Adjectives", data.adjectives, "adj")
  <> token_block("Adverbs", data.adverbs, "adv")
  <> token_block("Prepositions", data.prepositions, "prep")
  <> token_block("Conjunctions", data.conjunctions, "conj")
  <> token_block("Articles", data.articles, "art")
  <> token_block("URLs", data.urls, "url")
  <> token_block("Numbers", data.numbers, "num")
  <> token_block("Hashtags", data.hashtags, "tag")
}

fn token_block(title: String, items: List(String), cls: String) -> String {
  case items {
    [] -> ""
    _ -> "<div class='token-block'><div class='token-title " <> cls <> "'>" <> title <> "</div>" <> string.join(items, ", ") <> "</div>"
  }
}

fn escape(s: String) -> String {
  s |> string.replace("&", "&amp;") |> string.replace("<", "&lt;") |> string.replace(">", "&gt;")
}

// -- PREVIEW RENDERING with syntax highlighting ---------------

fn render_preview(text: String, data: SyntaxData) -> String {
  // Split by lines, then render each line with markdown + syntax highlighting
  string.split(text, "\n")
  |> list.map(fn(line) { render_line(line, data) })
  |> string.join("")
}

fn render_line(line: String, data: SyntaxData) -> String {
  // Check markdown headings
  case string.starts_with(line, "# ") {
    True -> "<h1>" <> render_inline(string.drop_start(line, 2), data) <> "</h1>"
    False -> case string.starts_with(line, "## ") {
      True -> "<h2>" <> render_inline(string.drop_start(line, 3), data) <> "</h2>"
      False -> case string.starts_with(line, "### ") {
        True -> "<h3>" <> render_inline(string.drop_start(line, 4), data) <> "</h3>"
        False -> case line {
          "" -> "<br>"
          _ -> "<p>" <> render_inline(line, data) <> "</p>"
        }
      }
    }
  }
}

fn render_inline(text: String, data: SyntaxData) -> String {
  // Render strikethrough ~~...~~ and syntax-highlight words
  // First handle strikethrough blocks
  let parts = string.split(text, "~~")
  parts
  |> list.index_map(fn(part, idx) {
    case idx % 2 == 1 {
      True -> "<s>" <> escape(part) <> "</s>"
      False -> highlight_words(part, data)
    }
  })
  |> string.join("")
}

fn highlight_words(text: String, data: SyntaxData) -> String {
  // Simple word-by-word highlighting
  let all_toks = list.flatten([
    data.nouns, data.verbs, data.adjectives, data.adverbs,
    data.prepositions, data.conjunctions, data.articles,
    data.urls, data.numbers, data.hashtags,
  ])

  // Process word by word (naive split on spaces)
  string.split(text, " ")
  |> list.map(fn(word) {
    let clean = string.lowercase(strip_punctuation(word))
    case list.contains(all_toks, clean) || list.contains(all_toks, word) {
      True -> {
        let cls = category_class(word, clean, data)
        "<span class='" <> cls <> "'>" <> escape(word) <> "</span>"
      }
      False -> escape(word)
    }
  })
  |> string.join(" ")
}

fn strip_punctuation(word: String) -> String {
  word
  |> string.replace(".", "") |> string.replace(",", "") |> string.replace("!", "")
  |> string.replace("?", "") |> string.replace("\"", "") |> string.replace("'", "")
  |> string.replace("(", "") |> string.replace(")", "")
}

fn category_class(word: String, clean: String, data: SyntaxData) -> String {
  case list.contains(data.nouns, word) || list.contains(data.nouns, clean) { True -> "hl-noun" False ->
  case list.contains(data.verbs, word) || list.contains(data.verbs, clean) { True -> "hl-verb" False ->
  case list.contains(data.adjectives, word) || list.contains(data.adjectives, clean) { True -> "hl-adj" False ->
  case list.contains(data.adverbs, word) || list.contains(data.adverbs, clean) { True -> "hl-adv" False ->
  case list.contains(data.prepositions, word) || list.contains(data.prepositions, clean) { True -> "hl-prep" False ->
  case list.contains(data.conjunctions, word) || list.contains(data.conjunctions, clean) { True -> "hl-conj" False ->
  case list.contains(data.articles, word) || list.contains(data.articles, clean) { True -> "hl-art" False ->
  case list.contains(data.urls, word) || list.contains(data.urls, clean) { True -> "hl-url" False ->
  case list.contains(data.numbers, word) || list.contains(data.numbers, clean) { True -> "hl-num" False ->
  case list.contains(data.hashtags, word) || list.contains(data.hashtags, clean) { True -> "hl-tag" False ->
  ""
  }}}}}}}}}}
}
