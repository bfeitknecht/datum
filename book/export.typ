// datum/export.typ — emit the book's structure as JSON for the web edition.
//
// The print book is the source of truth. This file reads the same `weeks.typ`,
// `chapters.typ` and harmony tables, and prints one JSON object that the site embeds in
// every page: the reader's index, the week lists, and the text edition all come from it.
//
//   typst compile book/export.typ build/web/data.json  (format txt; see tools/build.py)

#import "chapters.typ": chapters
#import "weeks.typ": all-weeks
#import "week.typ": week-dates
#import "theme.typ": listen-url
#import "listen-links.typ": listen-links
#import "harmony.typ": qualities, pretty
#import "@preview/thyme:0.6.0": kit

// Content -> plain text. Weeks store text as content; `str(content)` keeps the markup
// brackets, which are trimmed here so the JSON carries sentences, not Typst syntax.
#let plain(c) = if c == none { "" } else { kit.to-plain-text(c) }

#let json-str(s) = {
  let s = plain(s)
  s = s.replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", " ")
  "\"" + s + "\""
}

#let obj(pairs) = "{" + pairs.join("") + "}"

#let week-json(w) = {
  let (d1, d2) = week-dates(w.n)
  let ch = chapters.at(w.chapter - 1)
  let chords = w.chords.map(c => obj((
    json-str("root") + ":" + json-str(pretty(c.root)) + ",",
    json-str("qual") + ":" + json-str(c.qual) + ",",
    json-str("sym") + ":" + json-str(pretty(c.root) + qualities.at(c.qual).sym) + ",",
    json-str("beats") + ":" + str(c.at("beats", default: 4)),
  )))
  let moves = w.moves.map(m => obj((
    json-str("head") + ":" + json-str(plain(m.at(0))) + ",",
    json-str("body") + ":" + json-str(plain(m.at(1))),
  )))
  obj((
    json-str("n") + ":" + str(w.n) + ",",
    json-str("chapter") + ":" + str(w.chapter) + ",",
    json-str("chapterName") + ":" + json-str(ch.name) + ",",
    json-str("title") + ":" + json-str(w.title) + ",",
    json-str("subtitle") + ":" + json-str(w.subtitle) + ",",
    json-str("thesis") + ":" + json-str(plain(w.thesis)) + ",",
    json-str("key") + ":" + json-str(w.key) + ",",
    json-str("mode") + ":" + json-str(w.mode) + ",",
    json-str("meter") + ":" + json-str(w.meter) + ",",
    json-str("tempo") + ":" + json-str(w.tempo) + ",",
    json-str("form") + ":" + json-str(w.form) + ",",
    json-str("dates") + ":" + json-str(d1 + "-" + d2) + ",",
    json-str("numerals") + ":" + json-str(if w.numerals == none { "" } else { plain(w.numerals) }) + ",",
    json-str("chords") + ":[" + chords.join(",") + "],",
    json-str("moves") + ":[" + moves.join(",") + "],",
    json-str("drill") + ":" + json-str(plain(w.drill)) + ",",
    json-str("listen") + ":" + json-str(plain(w.listen)) + ",",
    json-str("listenLink") + ":" + json-str(listen-links.at(str(w.n), default: listen-url)) + ","
    + json-str("weekLabel") + ":" + json-str("W" + (if w.n < 10 { "0" } else { "" }) + str(w.n)),
  ))
}

#{
  let chs = chapters.map(ch => obj((
    json-str("n") + ":" + str(ch.n) + ",",
    json-str("name") + ":" + json-str(ch.name) + ",",
    json-str("tag") + ":" + json-str(ch.tag) + ",",
    json-str("subtitle") + ":" + json-str(ch.subtitle),
  )))
  obj((
    json-str("title") + ":" + json-str("Chords of 2027") + ",",
    json-str("chapters") + ":[" + chs.join(",") + "],",
    json-str("weeks") + ":[" + all-weeks.map(week-json).join(",") + "]",
  ))
}
