// datum/book/main.typ — the printed book.
//
//   tools/build.py  →  build/datum.pdf   (A4 portrait: apparatus + 52 week pages)

#import "theme.typ": *
#import "harmony.typ": *
#import "chapters.typ": chapters
#import "weeks.typ": all-weeks
#import "week.typ": week-page
#import "pages.typ": *
#import "notestrip.typ": *

#set document(title: "Datum — a weekly almanac of jazz harmony, 2027", author: "Datum")
#set page(
  width: page-width,
  height: page-height,
  margin: (top: margin-top, bottom: margin-bottom, left: margin-left, right: margin-right),
  fill: paper,
)
#set text(font: sans, size: size-body, fill: ink, lang: "en")
#set par(leading: 0.66em)

// The page geometry is the document default, so every page is laid out explicitly.
#cover()
#pagebreak()
#title-page()
#pagebreak()
#how-to-read()
#pagebreak()
#planner()
#pagebreak()
#map-page(all-weeks)
#pagebreak()
#circle-page()

#{

  let last = 0
  let pn = 8
  for i in range(0, 52) {
    let w = all-weeks.at(i)
    if w.chapter != last {
      pagebreak()
      chapter-opener(chapters.at(w.chapter - 1), folio: pn)
      pn += 1
      last = w.chapter
    }
    pagebreak()
    week-page(w, page-number: pn)
    pn += 1
  }
}
