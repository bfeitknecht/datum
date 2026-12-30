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

#let dates(week) = {
  let (first, last) = (
    read-date(week.days.first()),
    read-date(week.days.last()),
  )
  let from = first.display(if first.month() == last.month() {
    "[day padding:none]"
  } else {
    "[day padding:none] [month repr:short]"
  })
  from + "–" + last.display("[day padding:none] [month repr:short]")
}

/// Each different voicing of the week, in order.
#let voicings(week) = {
  let seen = ()
  let out = ()
  for chord in week.chords {
    let key = chord.symbol + chord.notes.map(n => n.name).join()
    if key not in seen {
      seen.push(key)
      out.push(chord)
    }
  }
  out
}

#let keyboards(week, issue) = {
  let black = (1, 3, 6, 8, 10)
  let shapes = voicings(week)
  let midi = shapes.map(c => c.notes.map(n => n.midi)).flatten()
  // From C or F to B or E, so all keyboards of a week are the same.
  let low = calc.min(..midi)
  while calc.rem(low, 12) not in (0, 5) { low -= 1 }
  let high = calc.max(..midi)
  while calc.rem(high, 12) not in (4, 11) { high += 1 }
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
      text(size: 9pt, weight: 600, c.symbol),
      keyboard(c.notes, low, high, w, calc.min(w * 0.42, 12mm), issue),
      text(
        size: if columns == 6 { 5.4pt } else { 6.6pt },
        c
          .notes
          .map(n => n
            .name
            .replace("b", "♭")
            .replace("#", "♯")
            .trim(regex("\d")))
          .join(" "),
      ),
    ))
  )
}

#let folio(week, right) = small(str(
  2 * week.n - 26 * week.issue + 28 + int(right),
))

#let left-page(week, issue) = page(grid(
  rows: (1fr, auto, 9mm),
  block(width: 100%, height: 100%, fill: rgb(issue.ground), {
    let head = block(inset: (x: margin, top: margin), grid(
      columns: (1fr, column),
      column-gutter: gutter,
      display(30pt)[#week.n \ #week.title],
      small[#dates(week) \ #week.key \ #week.bars bars],
    ))
    layout(size => {
      let start = measure(block(width: size.width, head)).height + 6mm
      let height = size.height - start - margin
      assert(
        height > 24mm,
        message: "week " + str(week.n) + ": the left page is full",
      )
      head
      place(top + left, dy: start, voices(
        week.chords,
        page-width,
        height,
        issue,
      ))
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

#let right-page(week, issue) = page({
  let (from, to) = week.tempo
  let row(name, body) = columns-4(
    bold(name),
    grid.cell(colspan: 3, body),
  )
  let lesson = {
    set text(size: 9.4pt)
    set par(leading: 0.55em, spacing: 1em)
    {
      set par(leading: 0.42em)
      text(size: 14.5pt, tracking: -0.015em, week.idea)
    }
    v(1fr)
    keyboards(week, issue)
    v(1fr)
    row[Voices][#for move in week.moves { par(move) }]
    v(5mm)
    row[Practice][#for item in week.practice { par(item) }]
    v(5mm)
    columns-4(
      bold[Tunes],
      grid.cell(colspan: 3, week.tunes.map(par).join()),
    )
    v(5mm)
    columns-4(
      bold[Listen],
      grid.cell(colspan: 2, {
        for track in week.listen { par[#bold(track.artist) \ #track.title] }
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
          least + 6mm < size.height,
          message: "week " + str(week.n) + ": the right page is full",
        )
        lesson
      },
    )),
    block(width: 100%, inset: (x: margin, bottom: 7mm), {
      circles(circle-of-fifths, week.key.split(" ").first(), issue)
      v(1mm)
      small[#week.feel, #from to #to beats per minute]
    }),
    block(width: 100%, inset: (x: margin), align(right, folio(week, true))),
  )
})

#let spread(week, issue) = {
  left-page(week, issue)
  right-page(week, issue)
}
