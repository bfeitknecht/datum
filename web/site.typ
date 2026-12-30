// The web edition, built with thyme. The posters and the keyboards are the same functions as in the book.
//
// index.html              the wall of posters and how to print
// weeks/1.html … 52.html  one page for each week, with a player

#import "@preview/thyme:0.6.0": mount, site, webpage
#import "../book/theme.typ": *

// A stamp for the URLs of the files that thyme does not write
#let stamp = "?v=" + sys.inputs.at("stamp", default: "0")
#let source = "https://github.com/bfeitknecht/datum"
#let about = "A year of jazz piano. One progression a week, written out for the hands."

#let el(tag, body, ..attrs) = html.elem(tag, attrs: attrs.named(), body)
#let colours(palette) = (
  "--ground: "
    + palette.ground.to-hex()
    + "; --shape: "
    + palette.shape.to-hex()
)
#let picture(class, body) = el(
  "div",
  html.frame(body),
  class: class,
  aria-hidden: "true",
)
#let paragraphs(items) = for item in items { el("p", item) }

#show: site.with(
  title: "Datum 2027",
  url: "https://datum.0xbf.ch",
  description: about,
  authors: "Basil Feitknecht",
  stylesheets: ((path: "styles.css", data: read("styles.css")),),
  scripts: ((path: "datum.js", data: read("datum.js")),),
  favicon: (path: "icon.svg", data: read("icon.svg")),
  image: "https://datum.0xbf.ch/cover-1.png",
  opengraph: true,
  source: false,
  css: false,
  wrap: false,
  missing: {
    el("h1", "No such page")
    el("p", el("a", href: "/", "Back to the posters"))
  },
  slots: (top-bar: (data, default) => none),
)

// ---------------------------------------------------------------- the weeks

#let neighbour(n, id, label) = if n in range(1, 53) {
  let week = weeks.at(n - 1)
  el(
    "a",
    {
      el("small", label)
      el("b", [#week.n \ #week.title])
    },
    href: str(n) + ".html",
    id: id,
    style: colours(week.palette),
  )
}

#let section(name, body) = el("section", {
  el("h2", name)
  el("div", body)
})

#let week-page(week) = {
  let (from, to) = week.tempo
  let shapes = voicings(week)
  let music = (
    meter: week.meter,
    chords: week.chords.map(c => (
      start: c.start,
      beats: c.beats,
      bass: c.bass,
      notes: c.notes.map(n => n.midi),
      shape: shapes.position(s => s.symbol == c.symbol and s.notes == c.notes),
    )),
  )
  let number = (if week.n < 10 { "0" } else { "" }) + str(week.n)
  let tick(id, label, ..attrs) = el("label", {
    el("input", none, type: "checkbox", id: id, ..attrs)
    [ #label]
  })
  webpage(
    title: str(week.n) + " " + week.title,
    description: week.idea,
    wrap: false,
    el(
      "main",
      {
        el("div", class: "poster", {
          el("header", {
            el("h1", week.title)
            el("p", {
              el("a", href: "../index.html", "Datum")
              [ \ #dates(week) \ #week.key \ #week.bars bars]
            })
          })
          el("div", class: "stage", {
            picture("art", poster(week, 150mm, 165mm, top: 46mm, bottom: 12mm))
            el("i", none, class: "playhead", hidden: "")
          })
          el("form", class: "player", id: "player", hidden: "", {
            el("button", type: "button", id: "play", "Play")
            el("label", {
              [Tempo ]
              el(
                "input",
                none,
                type: "range",
                id: "tempo",
                min: str(from),
                max: str(to),
                value: str(from),
                step: "2",
              )
              el("output", str(from))
            })
            tick("bass", "Bass", checked: "")
            tick("click", "Click")
          })
        })
        el("article", class: "lesson", {
          el("p", class: "idea", week.idea)
          el("div", class: "score", el(
            "img",
            none,
            src: "../scores/" + number + ".svg" + stamp,
            alt: "Score of " + week.chords.map(c => c.symbol).join(" "),
          ))
          el("ol", class: "shapes", for chord in shapes {
            el("li", {
              el("b", chord.symbol)
              picture("keyboard", keyboard(week, chord, 40mm, 16mm))
              el("small", note-names(chord))
            })
          })
          section("Voices", paragraphs(week.moves))
          section("Practice", {
            paragraphs(week.practice)
            el("p", emph[#week.feel, #from to #to beats per minute])
          })
          section("Tunes", paragraphs(week.tunes))
          section("Listen", {
            for track in week.listen {
              el("p", [#track.artist \ #emph(track.title)])
            }
            el("p", el("a", href: week.link, "Open in polyphony"))
          })
          el("nav", class: "around", aria-label: "Weeks", {
            neighbour(week.n - 1, "previous", "Previous")
            neighbour(week.n + 1, "next", "Next")
          })
        })
        el(
          "script",
          json.encode(music, pretty: false),
          type: "application/json",
          id: "music",
        )
      },
      id: "main",
      class: "spread",
      style: colours(week.palette),
    ),
  )
}

#for week in weeks {
  mount(
    week-page(week),
    slug: "week-" + str(week.n),
    route: "weeks/" + str(week.n) + ".html",
  )
}

// ---------------------------------------------------------------- the start page

#let hero(width, height, top) = box(
  width: width,
  height: height,
  fill: palettes.first().ground,
  clip: true,
  {
    numeral(27, width, height, palettes.first().shape)
    place(dy: top, voices(
      weeks.at(6).chords,
      width,
      height - top - 14mm,
      limit: 12mm,
    ))
  },
)

#el("main", id: "main", {
  el("header", class: "hero", style: colours(palettes.first()), {
    picture("hero__wide", hero(320mm, 208mm, 120mm))
    picture("hero__tall", hero(100mm, 150mm, 72mm))
    el("div", class: "hero__text", {
      el("h1", "Datum")
      el("p", class: "hero__line", [Jazz piano, one progression a week])
      el("p", {
        el("a", href: "weeks/1.html", id: "now", "Open week 1")
        linebreak()
        el("a", href: "#print", "Print the booklets")
      })
    })
  })
  for (i, issue) in issues.enumerate(start: 1) {
    el("section", id: "issue-" + str(i), {
      el("header", class: "issue", {
        el("h2", issue.name)
        el("p", issue.goal)
        el(
          "a",
          href: "datum-" + str(i) + ".pdf" + stamp,
          "Booklet " + str(i) + ", PDF",
        )
      })
      el("div", class: "wall", for week in weeks.filter(w => w.issue == i) {
        el(
          "a",
          {
            picture("art", poster(week, 100mm, 130mm, top: 33mm, bottom: 9mm))
            el("b", week.title)
          },
          class: "card",
          href: "weeks/" + str(week.n) + ".html",
          data-monday: week.days.first(),
        )
      })
    })
  }
  el("section", class: "print", id: "print", {
    el("h2", "Print")
    el("div", class: "covers", for (i, issue) in issues.enumerate(start: 1) {
      el("a", href: "datum-" + str(i) + ".pdf" + stamp, el(
        "img",
        none,
        src: "cover-" + str(i) + ".png" + stamp,
        width: "641",
        height: "909",
        loading: "lazy",
        alt: "Booklet " + str(i) + ", " + issue.name,
      ))
    })
    el("div", class: "steps", {
      el("p", [Take one issue. It has 13 weeks on 8 sheets of A4.])
      el("p", [Print on both sides at 100 %. Flip on the short edge.])
      el("p", [Fold the stack in the middle. Staple it twice on the fold.])
      el("p", {
        [For a screen, take ]
        el("a", href: "datum.pdf" + stamp, "all 128 pages in one PDF")
        [. The ]
        el("a", href: source, "source")
        [ is open.]
      })
    })
  })
})
