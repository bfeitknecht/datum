// The book as data, for the web edition. tools/build.py reads `book` with `typst eval`.

#import "chapters.typ": chapters
#import "weeks.typ": all-weeks
#import "week.typ": week-dates
#import "theme.typ": listen-url, pad2
#import "listen-links.typ": listen-links
#import "harmony.typ": chord-sym, pretty

// Content to plain text.
#let plain(c) = {
  if c == none {
    ""
  } else if type(c) == str {
    c
  } else if c.func() == smartquote {
    if c.double { "\"" } else { "'" }
  } else if c.has("text") {
    plain(c.text)
  } else if c.has("children") {
    c.children.map(plain).join()
  } else if c.has("body") {
    plain(c.body)
  } else if c == [ ] {
    " "
  } else {
    panic("no plain text for " + repr(c))
  }
}

#let week-data(w) = (
  n: w.n,
  chapter: w.chapter,
  chapterName: chapters.at(w.chapter - 1).name,
  title: w.title,
  subtitle: w.subtitle,
  thesis: plain(w.thesis),
  key: w.key,
  mode: w.mode,
  meter: w.meter,
  tempo: w.tempo,
  form: w.form,
  dates: week-dates(w.n).join("-"),
  numerals: plain(w.numerals),
  chords: w.chords.map(c => (
    root: pretty(c.root),
    qual: c.qual,
    sym: chord-sym(c),
    beats: c.at("beats", default: 4),
  )),
  moves: w.moves.map(((head, body)) => (head: plain(head), body: plain(body))),
  drill: plain(w.drill),
  listen: plain(w.listen),
  listenLink: listen-links.at(str(w.n), default: listen-url),
  weekLabel: "W" + pad2(w.n),
)

#let book = (
  title: "Datum",
  chapters: chapters.map(c => (
    n: c.n,
    name: c.name,
    tag: c.tag,
    subtitle: c.subtitle,
  )),
  weeks: all-weeks.map(week-data),
)
