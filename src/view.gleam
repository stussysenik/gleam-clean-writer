// ============================================================
// VIEW — Pure Function: Model → HTML String
// Mirrors original clean-writer: sidebar, bookmark, toolbar,
// theme dots, centered editor, right-side analysis panel.
// ============================================================

import gleam/string
import gleam/list
import gleam/int
import state.{
  type Model, type Theme, type Stats, type Sidebar,
  Write, Preview, Classic, Blueprint, Midnight, Sepia, Paper, Terminal, Warmth,
  Ocean, Forest, FlexokiLight, FlexokiDark, AppleMusic, Spotify,
  None, FocusLine, FocusParagraph, FocusSentence,
}

pub fn view(model: Model) -> String {
  let editor = case model.mode {
    Write -> "<textarea id='editor' class='editor' spellcheck='false'>" <> escape(model.text) <> "</textarea>"
    Preview -> "<div class='preview'>" <> markdown_to_html(model.text) <> "</div>"
  }
  let focus_cls = case model.focus_mode {
    FocusLine -> " focus-line"
    FocusParagraph -> " focus-paragraph"
    FocusSentence -> " focus-sentence"
    None -> ""
  }

  "<div class='app" <> focus_cls <> "'>"
  // Sidebar (overlay when open)
  <> sidebar_html(model.sidebar, model.theme)
  // Bookmark trigger
  <> bookmark_html(model.sidebar.open, model.theme)
  // Top bar with theme dots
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
  // Main editor area
  <> "<main class='main-area'>"
  <> "<div class='editor-container'>" <> editor <> "</div>"
  <> "</main>"
  // Right-side syntax panel
  <> "<div class='syntax-panel'>" <> stats_view(model.stats) <> "</div>"
  // Bottom toolbar
  <> "<footer class='bottom-bar'>"
  <> "<div class='actions'>"
  <> pill("Write", "mode-write", model.mode == Write)
  <> pill("Preview", "mode-preview", model.mode == Preview)
  <> pill("Strikethrough", "strikethrough", False)
  <> pill("Clean", "clean", False)
  <> pill("Sample", "sample", False)
  <> pill("Focus", "focus", model.focus_mode != None)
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

fn sidebar_html(sb: Sidebar, _theme: Theme) -> String {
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

fn bookmark_html(open: Bool, _theme: Theme) -> String {
  case open {
    True -> ""
    False -> "<button class='bookmark' data-action='toggle-sidebar' aria-label='Open documents sidebar'></button>"
  }
}

fn stats_view(s: Stats) -> String {
  "<div class='panel-head'>Analysis</div>"
  <> "<div class='stat-row'><span>Words</span><span>" <> int.to_string(s.words) <> "</span></div>"
  <> "<div class='stat-row'><span>Chars</span><span>" <> int.to_string(s.chars) <> "</span></div>"
  <> "<div class='stat-row'><span>Lines</span><span>" <> int.to_string(s.lines) <> "</span></div>"
  <> token_block("URLs", s.urls)
  <> token_block("Numbers", s.numbers)
  <> token_block("Hashtags", s.hashtags)
}

fn token_block(title: String, items: List(String)) -> String {
  case items {
    [] -> ""
    _ -> "<div class='token-block'><div class='token-title'>" <> title <> "</div>" <> string.join(items, ", ") <> "</div>"
  }
}

fn escape(s: String) -> String {
  s |> string.replace("&", "&amp;") |> string.replace("<", "&lt;") |> string.replace(">", "&gt;")
}

fn markdown_to_html(md: String) -> String {
  string.split(md, "\n")
  |> list.map(fn(line) {
    case string.starts_with(line, "# ") {
      True -> "<h1>" <> escape(string.drop_start(line, 2)) <> "</h1>"
      False -> case string.starts_with(line, "## ") {
        True -> "<h2>" <> escape(string.drop_start(line, 3)) <> "</h2>"
        False -> case string.starts_with(line, "### ") {
          True -> "<h3>" <> escape(string.drop_start(line, 4)) <> "</h3>"
          False -> "<p>" <> escape(line) <> "</p>"
        }
      }
    }
  })
  |> string.join("")
}
