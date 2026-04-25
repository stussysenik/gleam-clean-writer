// ============================================================
// SYNTAX — Pure NLP-style token detection
// DOP: data is plain lists; logic is pure functions.
// No ML, no deps — heuristic English token classification.
// ============================================================

import gleam/string
import gleam/list
import gleam/dict.{type Dict}

pub type TokenCategory {
  Noun Verb Adjective Adverb Preposition Conjunction Article Interjection
  Url Number Hashtag Other
}

pub type Token {
  Token(text: String, category: TokenCategory)
}

pub type SyntaxData {
  SyntaxData(
    nouns: List(String),
    verbs: List(String),
    adjectives: List(String),
    adverbs: List(String),
    prepositions: List(String),
    conjunctions: List(String),
    articles: List(String),
    interjections: List(String),
    urls: List(String),
    numbers: List(String),
    hashtags: List(String),
  )
}

// -- Heuristic classifier --------------------------------------
pub fn analyze_tokens(text: String) -> SyntaxData {
  let toks = tokenize(text)
  let classified = list.map(toks, classify)
  SyntaxData(
    nouns: extract(classified, Noun),
    verbs: extract(classified, Verb),
    adjectives: extract(classified, Adjective),
    adverbs: extract(classified, Adverb),
    prepositions: extract(classified, Preposition),
    conjunctions: extract(classified, Conjunction),
    articles: extract(classified, Article),
    interjections: extract(classified, Interjection),
    urls: extract(classified, Url),
    numbers: extract(classified, Number),
    hashtags: extract(classified, Hashtag),
  )
}

fn tokenize(text: String) -> List(String) {
  // Split on whitespace and punctuation, keeping words
  string.split(text, " ")
  |> list.flat_map(fn(word) {
    let cleaned =
      word
      |> string.replace(".", "")
      |> string.replace(",", "")
      |> string.replace("!", "")
      |> string.replace("?", "")
      |> string.replace("\"", "")
      |> string.replace("'", "")
      |> string.replace("(", "")
      |> string.replace(")", "")
      |> string.replace("[", "")
      |> string.replace("]", "")
      |> string.replace("{", "")
      |> string.replace("}", "")
      |> string.replace(":", "")
      |> string.replace(";", "")
    case cleaned { "" -> [] _ -> [cleaned] }
  })
  |> list.filter(fn(w) { string.length(w) > 0 })
}

fn classify(word: String) -> Token {
  let lower = string.lowercase(word)

  // Fast path: structural tokens
  case string.starts_with(word, "http://"), string.starts_with(word, "https://"), string.starts_with(word, "#") {
    True, _, _ -> Token(word, Url)
    _, True, _ -> Token(word, Url)
    _, _, True -> Token(word, Hashtag)
    _, _, _ -> case is_number(word) {
      True -> Token(word, Number)
      False -> case dict.get(common_words(), lower) {
        Ok(cat) -> Token(word, cat)
        Error(_) -> classify_heuristic(word, lower)
      }
    }
  }
}

fn is_number(w: String) -> Bool {
  let digits = "0123456789"
  string.to_graphemes(w)
  |> list.all(fn(c) { string.contains(digits, c) || c == "." || c == "," })
}

fn classify_heuristic(word: String, lower: String) -> Token {
  // Adverbs end in -ly
  case string.ends_with(lower, "ly") && string.length(lower) > 3 {
    True -> Token(word, Adverb)
    False -> {
      // Adjectives end in -ful, -ous, -ive, -able, -ible, -al, -ic
      let adj_suffixes = ["ful", "ous", "ive", "able", "ible", "al", "ic", "less"]
      case list.any(adj_suffixes, fn(s) { string.ends_with(lower, s) && string.length(lower) > string.length(s) + 1 }) {
        True -> Token(word, Adjective)
        False -> {
          // Verbs end in -ing, -ed, -en, -ify, -ize
          let verb_suffixes = ["ing", "ed", "en", "ify", "ize", "ise"]
          case list.any(verb_suffixes, fn(s) { string.ends_with(lower, s) && string.length(lower) > string.length(s) + 1 }) {
            True -> Token(word, Verb)
            False -> {
              // Capitalized mid-sentence = proper noun heuristic
              let first = string.slice(word, 0, 1)
              case first != string.lowercase(first) && string.length(word) > 1 {
                True -> Token(word, Noun)
                False -> Token(word, Other)
              }
            }
          }
        }
      }
    }
  }
}

fn extract(tokens: List(Token), cat: TokenCategory) -> List(String) {
  tokens
  |> list.filter(fn(t) { t.category == cat })
  |> list.map(fn(t) { t.text })
}

// -- Common English word lookup --------------------------------
fn common_words() -> Dict(String, TokenCategory) {
  [
    // Articles
    #("a", Article), #("an", Article), #("the", Article),
    // Prepositions
    #("in", Preposition), #("on", Preposition), #("at", Preposition),
    #("to", Preposition), #("for", Preposition), #("with", Preposition),
    #("by", Preposition), #("from", Preposition), #("of", Preposition),
    #("about", Preposition), #("into", Preposition), #("through", Preposition),
    #("during", Preposition), #("before", Preposition), #("after", Preposition),
    #("above", Preposition), #("below", Preposition), #("between", Preposition),
    #("under", Preposition), #("over", Preposition), #("among", Preposition),
    // Conjunctions
    #("and", Conjunction), #("but", Conjunction), #("or", Conjunction),
    #("so", Conjunction), #("yet", Conjunction), #("nor", Conjunction),
    #("because", Conjunction), #("although", Conjunction), #("while", Conjunction),
    #("if", Conjunction), #("unless", Conjunction), #("since", Conjunction),
    // Common interjections
    #("oh", Interjection), #("ah", Interjection), #("wow", Interjection),
    #("hey", Interjection), #("hi", Interjection), #("hello", Interjection),
    // Common verbs
    #("be", Verb), #("is", Verb), #("are", Verb), #("was", Verb), #("were", Verb),
    #("have", Verb), #("has", Verb), #("had", Verb),
    #("do", Verb), #("does", Verb), #("did", Verb),
    #("say", Verb), #("said", Verb), #("says", Verb),
    #("go", Verb), #("went", Verb), #("goes", Verb),
    #("get", Verb), #("got", Verb), #("gets", Verb),
    #("make", Verb), #("made", Verb), #("makes", Verb),
    #("know", Verb), #("knew", Verb), #("knows", Verb),
    #("think", Verb), #("thought", Verb), #("thinks", Verb),
    #("take", Verb), #("took", Verb), #("takes", Verb),
    #("see", Verb), #("saw", Verb), #("sees", Verb),
    #("come", Verb), #("came", Verb), #("comes", Verb),
    #("want", Verb), #("wanted", Verb), #("wants", Verb),
    #("look", Verb), #("looked", Verb), #("looks", Verb),
    #("use", Verb), #("used", Verb), #("uses", Verb),
    #("find", Verb), #("found", Verb), #("finds", Verb),
    #("give", Verb), #("gave", Verb), #("gives", Verb),
    #("tell", Verb), #("told", Verb), #("tells", Verb),
    #("work", Verb), #("worked", Verb), #("works", Verb),
    #("call", Verb), #("called", Verb), #("calls", Verb),
    #("try", Verb), #("tried", Verb), #("tries", Verb),
    #("need", Verb), #("needed", Verb), #("needs", Verb),
    #("feel", Verb), #("felt", Verb), #("feels", Verb),
    #("become", Verb), #("became", Verb), #("becomes", Verb),
    #("leave", Verb), #("left", Verb), #("leaves", Verb),
    #("put", Verb), #("puts", Verb),
    #("mean", Verb), #("meant", Verb), #("means", Verb),
    #("keep", Verb), #("kept", Verb), #("keeps", Verb),
    #("let", Verb), #("lets", Verb),
    #("begin", Verb), #("began", Verb), #("begins", Verb),
    #("seem", Verb), #("seemed", Verb), #("seems", Verb),
    #("help", Verb), #("helped", Verb), #("helps", Verb),
    #("show", Verb), #("showed", Verb), #("shows", Verb),
    #("hear", Verb), #("heard", Verb), #("hears", Verb),
    #("play", Verb), #("played", Verb), #("plays", Verb),
    #("run", Verb), #("ran", Verb), #("runs", Verb),
    #("move", Verb), #("moved", Verb), #("moves", Verb),
    #("live", Verb), #("lived", Verb), #("lives", Verb),
    #("believe", Verb), #("believed", Verb), #("believes", Verb),
    #("bring", Verb), #("brought", Verb), #("brings", Verb),
    #("happen", Verb), #("happened", Verb), #("happens", Verb),
    #("write", Verb), #("wrote", Verb), #("writes", Verb),
    #("provide", Verb), #("provided", Verb), #("provides", Verb),
    #("sit", Verb), #("sat", Verb), #("sits", Verb),
    #("stand", Verb), #("stood", Verb), #("stands", Verb),
    #("lose", Verb), #("lost", Verb), #("loses", Verb),
    #("pay", Verb), #("paid", Verb), #("pays", Verb),
    #("meet", Verb), #("met", Verb), #("meets", Verb),
    #("include", Verb), #("included", Verb), #("includes", Verb),
    #("continue", Verb), #("continued", Verb), #("continues", Verb),
    #("set", Verb), #("sets", Verb),
    #("learn", Verb), #("learned", Verb), #("learns", Verb),
    #("change", Verb), #("changed", Verb), #("changes", Verb),
    #("lead", Verb), #("led", Verb), #("leads", Verb),
    #("understand", Verb), #("understood", Verb), #("understands", Verb),
    #("watch", Verb), #("watched", Verb), #("watches", Verb),
    #("follow", Verb), #("followed", Verb), #("follows", Verb),
    #("stop", Verb), #("stopped", Verb), #("stops", Verb),
    #("create", Verb), #("created", Verb), #("creates", Verb),
    #("speak", Verb), #("spoke", Verb), #("speaks", Verb),
    #("read", Verb), #("reads", Verb),
    #("allow", Verb), #("allowed", Verb), #("allows", Verb),
    #("add", Verb), #("added", Verb), #("adds", Verb),
    #("spend", Verb), #("spent", Verb), #("spends", Verb),
    #("grow", Verb), #("grew", Verb), #("grows", Verb),
    #("open", Verb), #("opened", Verb), #("opens", Verb),
    #("walk", Verb), #("walked", Verb), #("walks", Verb),
    #("offer", Verb), #("offered", Verb), #("offers", Verb),
    #("remember", Verb), #("remembered", Verb), #("remembers", Verb),
    #("love", Verb), #("loved", Verb), #("loves", Verb),
    #("consider", Verb), #("considered", Verb), #("considers", Verb),
    #("appear", Verb), #("appeared", Verb), #("appears", Verb),
    #("buy", Verb), #("bought", Verb), #("buys", Verb),
    #("wait", Verb), #("waited", Verb), #("waits", Verb),
    #("serve", Verb), #("served", Verb), #("serves", Verb),
    #("die", Verb), #("died", Verb), #("dies", Verb),
    #("send", Verb), #("sent", Verb), #("sends", Verb),
    #("expect", Verb), #("expected", Verb), #("expects", Verb),
    #("build", Verb), #("built", Verb), #("builds", Verb),
    #("stay", Verb), #("stayed", Verb), #("stays", Verb),
    #("fall", Verb), #("fell", Verb), #("falls", Verb),
    #("cut", Verb), #("cuts", Verb),
    #("reach", Verb), #("reached", Verb), #("reaches", Verb),
    #("kill", Verb), #("killed", Verb), #("kills", Verb),
    #("remain", Verb), #("remained", Verb), #("remains", Verb),
    // Common nouns
    #("time", Noun), #("person", Noun), #("year", Noun), #("way", Noun),
    #("day", Noun), #("thing", Noun), #("man", Noun), #("world", Noun),
    #("life", Noun), #("hand", Noun), #("part", Noun), #("child", Noun),
    #("eye", Noun), #("woman", Noun), #("place", Noun), #("work", Noun),
    #("week", Noun), #("case", Noun), #("point", Noun), #("government", Noun),
    #("company", Noun), #("number", Noun), #("group", Noun), #("problem", Noun),
    #("fact", Noun), #("be", Noun), #("people", Noun), #("right", Noun),
    #("water", Noun), #("room", Noun), #("mother", Noun), #("area", Noun),
    #("money", Noun), #("story", Noun), #("month", Noun), #("lot", Noun),
    #("book", Noun), #("eye", Noun), #("job", Noun), #("word", Noun),
    #("business", Noun), #("issue", Noun), #("side", Noun), #("kind", Noun),
    #("head", Noun), #("house", Noun), #("service", Noun), #("friend", Noun),
    #("father", Noun), #("power", Noun), #("hour", Noun), #("game", Noun),
    #("line", Noun), #("end", Noun), #("member", Noun), #("law", Noun),
    #("car", Noun), #("city", Noun), #("community", Noun), #("name", Noun),
    #("president", Noun), #("team", Noun), #("minute", Noun), #("idea", Noun),
    #("kid", Noun), #("body", Noun), #("information", Noun), #("back", Noun),
    #("parent", Noun), #("face", Noun), #("others", Noun), #("level", Noun),
    #("office", Noun), #("door", Noun), #("health", Noun), #("person", Noun),
    #("art", Noun), #("war", Noun), #("history", Noun), #("party", Noun),
    #("result", Noun), #("change", Noun), #("morning", Noun), #("reason", Noun),
    #("research", Noun), #("girl", Noun), #("guy", Noun), #("moment", Noun),
    #("air", Noun), #("teacher", Noun), #("force", Noun), #("education", Noun),
    // Common adjectives
    #("good", Adjective), #("new", Adjective), #("first", Adjective), #("last", Adjective),
    #("long", Adjective), #("great", Adjective), #("little", Adjective), #("own", Adjective),
    #("other", Adjective), #("old", Adjective), #("right", Adjective), #("big", Adjective),
    #("high", Adjective), #("different", Adjective), #("small", Adjective), #("large", Adjective),
    #("next", Adjective), #("early", Adjective), #("young", Adjective), #("important", Adjective),
    #("few", Adjective), #("public", Adjective), #("bad", Adjective), #("same", Adjective),
    #("able", Adjective), #("sure", Adjective), #("clear", Adjective), #("full", Adjective),
    #("special", Adjective), #("certain", Adjective), #("true", Adjective), #("real", Adjective),
    #("best", Adjective), #("local", Adjective), #("social", Adjective), #("free", Adjective),
    #("possible", Adjective), #("whole", Adjective), #("available", Adjective), #("political", Adjective),
    #("human", Adjective), #("major", Adjective), #("recent", Adjective), #("economic", Adjective),
    #("military", Adjective), #("financial", Adjective), #("international", Adjective), #("federal", Adjective),
    #("likely", Adjective), #("single", Adjective), #("personal", Adjective), #("private", Adjective),
    #("past", Adjective), #("foreign", Adjective), #("simple", Adjective), #("concerned", Adjective),
    #("central", Adjective), #("difficult", Adjective), #("various", Adjective), #("specific", Adjective),
    #("ready", Adjective), #("short", Adjective), #("main", Adjective), #("current", Adjective),
    #("final", Adjective), #("red", Adjective), #("open", Adjective), #("similar", Adjective),
    #("individual", Adjective), #("black", Adjective), #("white", Adjective), #("wrong", Adjective),
    #("historical", Adjective), #("common", Adjective), #("dead", Adjective), #("interesting", Adjective),
    #("successful", Adjective), #("future", Adjective), #("responsible", Adjective), #("beautiful", Adjective),
    #("happy", Adjective), #("serious", Adjective), #("significant", Adjective), #("medical", Adjective),
    #("prime", Adjective), #("aware", Adjective), #("total", Adjective), #("necessary", Adjective),
    #("effective", Adjective), #("dark", Adjective), #("independent", Adjective), #("traditional", Adjective),
    #("complete", Adjective), #("light", Adjective), #("green", Adjective), #("hot", Adjective),
    #("cold", Adjective), #("alive", Adjective), #("nice", Adjective), #("general", Adjective),
    #("scared", Adjective), #("physical", Adjective), #("professional", Adjective), #("environmental", Adjective),
    // Common adverbs
    #("so", Adverb), #("up", Adverb), #("out", Adverb), #("just", Adverb),
    #("now", Adverb), #("how", Adverb), #("then", Adverb), #("more", Adverb),
    #("also", Adverb), #("here", Adverb), #("well", Adverb), #("only", Adverb),
    #("very", Adverb), #("when", Adverb), #("much", Adverb), #("too", Adverb),
    #("back", Adverb), #("there", Adverb), #("still", Adverb), #("even", Adverb),
    #("as", Adverb), #("never", Adverb), #("down", Adverb), #("away", Adverb),
    #("off", Adverb), #("again", Adverb), #("often", Adverb), #("once", Adverb),
    #("already", Adverb), #("yet", Adverb), #("almost", Adverb), #("soon", Adverb),
    #("perhaps", Adverb), #("quite", Adverb), #("rather", Adverb), #("finally", Adverb),
    #("quickly", Adverb), #("simply", Adverb), #("completely", Adverb), #("certainly", Adverb),
    #("clearly", Adverb), #("easily", Adverb), #("recently", Adverb), #("probably", Adverb),
    #("particularly", Adverb), #("especially", Adverb), #("exactly", Adverb), #("actually", Adverb),
    #("usually", Adverb), #("finally", Adverb), #("suddenly", Adverb), #("generally", Adverb),
    #("carefully", Adverb), #("hard", Adverb), #("fast", Adverb), #("slowly", Adverb),
    #("directly", Adverb), #("highly", Adverb), #("immediately", Adverb), #("early", Adverb),
    #("lately", Adverb), #("frequently", Adverb), #("totally", Adverb), #("truly", Adverb),
    #("really", Adverb), #("finally", Adverb), #("constantly", Adverb), #("strongly", Adverb),
    #("quietly", Adverb), #("simply", Adverb), #("slightly", Adverb), #("widely", Adverb),
    #("properly", Adverb), #("seriously", Adverb), #("heavily", Adverb), #("mainly", Adverb),
    #("deeply", Adverb), #("warmly", Adverb), #("proudly", Adverb), #("eagerly", Adverb),
    #("brightly", Adverb), #("sharply", Adverb), #("smoothly", Adverb), #("strictly", Adverb),
    #("loosely", Adverb), #("tightly", Adverb), #("barely", Adverb), #("rarely", Adverb),
    #("merely", Adverb), #("purely", Adverb), #("largely", Adverb), #("nearly", Adverb),
    #("closely", Adverb), #("lovely", Adverb), #("friendly", Adverb), #("daily", Adverb),
  ]
  |> dict.from_list
}
