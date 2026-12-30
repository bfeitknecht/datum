// One week, one spread. The left page is a poster and the score, the right page is the lesson.

#import "@preview/tiaoma:0.3.0": qrcode
#import "theme.typ": *

#let circle-of-fifths = (
  "C",
  "F",
  "B♭",
  "E♭",
  "A♭",
  "D♭",
  "G♭",
  "B",
  "E",
  "A",
  "D",
  "G",
)

#let keyboards(week) = {
  let shapes = voicings(week)
  let columns = if shapes.len() <= 8 {
    4
  } else if shapes.len() <= 10 {
    5
  } else {
    6
  }
  let w = (width - (columns - 1) * gutter) / columns
  grid(
    columns: (w,) * columns,
    column-gutter: gutter,
    row-gutter: 3.4mm,
    ..shapes.map(c => stack(
      spacing: 1.4mm,
      text(size: 10pt, weight: 700, c.symbol),
      keyboard(week, c, w, calc.min(w * 0.42, 12mm)),
      text(size: if columns == 6 { 6pt } else { 7.4pt }, note-names(c)),
    ))
  )
}

#let folio(week, right) = small(str(
  2 * week.n - 26 * week.issue + 28 + int(right),
))

#let left-page(week) = page(grid(
  rows: (1fr, auto, 9mm),
  block(width: 100%, height: 100%, {
    let head = block(inset: (x: margin, top: margin), grid(
      columns: (1fr, column),
      column-gutter: gutter,
      display(33pt, week.title),
      small(emph[#dates(week) \ #week.key \ #week.bars bars]),
    ))
    layout(size => {
      let start = measure(block(width: size.width, head)).height + 8mm
      assert(
        size.height - start > 34mm,
        message: "week " + str(week.n) + ": the left page is full",
      )
      place(poster(week, size.width, size.height, top: start))
      head
    })
  }),
  block(width: 100%, inset: (x: margin - 1mm, top: 6mm, bottom: 2mm), image(
    "/build/scores/"
      + (if week.n < 10 { "0" } else { "" })
      + str(week.n)
      + ".svg",
    width: width + 2mm,
    alt: "Score of " + week.chords.map(c => c.symbol).join(" "),
  )),
  block(inset: (x: margin), folio(week, false)),
))

#let right-page(week) = page({
  let (from, to) = week.tempo
  let row(name, body) = columns-4(
    text(size: 13pt, emph(name)),
    grid.cell(colspan: 3, inset: (top: 0.7mm), body),
  )
  let lesson = {
    set text(size: 10.2pt)
    set par(leading: 0.55em, spacing: 0.9em)
    {
      set par(leading: 0.4em)
      text(size: 17pt, tracking: -0.01em, week.idea)
    }
    v(1fr)
    keyboards(week)
    v(1fr)
    row[Voices][#for move in week.moves { par(move) }]
    v(4mm)
    row[Practice][#for item in week.practice { par(item) }]
    v(4mm)
    row[Tunes][#for tune in week.tunes { par(tune) }]
    v(4mm)
    columns-4(
      text(size: 13pt)[_Listen_],
      grid.cell(colspan: 2, inset: (top: 0.7mm), {
        for track in week.listen { par[#track.artist \ _#(track.title)_] }
      }),
      align(right, link(week.link, qrcode(week.link, width: 22mm))),
    )
    v(1fr)
  }
  grid(
    rows: (1fr, auto, 9mm),
    block(width: 100%, height: 100%, inset: (x: margin, top: margin), layout(
      size => {
        // Without the free space, the text must fit. It cannot flow to a new page.
        let least = measure(block(width: size.width, lesson)).height
        assert(
          least + 5mm < size.height,
          message: "week " + str(week.n) + ": the right page is full",
        )
        lesson
      },
    )),
    // One circle for each key. The first one has colour.
    block(width: 100%, inset: (x: margin, bottom: 6mm), {
      let home = week.key.split(" ").first()
      stack(
        dir: ltr,
        spacing: 1fr,
        ..circle-of-fifths.map(name => circle(
          radius: 4.3mm,
          stroke: if name == home { none } else { 0.5pt + ink },
          fill: if name == home { week.palette.shape },
          inset: 0pt,
          align(center + horizon, small(name)),
        )),
      )
      v(1mm)
      small(emph[#week.feel, #from to #to beats per minute])
    }),
    block(width: 100%, inset: (x: margin), align(right, folio(week, true))),
  )
})

#let spread(week) = {
  left-page(week)
  right-page(week)
}
