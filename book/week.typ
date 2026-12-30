// One week: a spread. The left page is for the eyes and the hands, the right page is for the head.

#import "@preview/tiaoma:0.3.0": qrcode
#import "theme.typ": *

#let width = page-width - 2 * margin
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
  from + "–" + last.display("[day padding:none] [month repr:short] [year]")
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

#let keyboards(week, accent) = {
  let black = (1, 3, 6, 8, 10)
  let shapes = voicings(week)
  let midi = shapes.map(c => c.notes.map(n => n.midi)).flatten()
  // From C or F to B or E, so all keyboards of a week are the same.
  let low = calc.min(..midi)
  while calc.rem(low, 12) not in (0, 5) { low -= 1 }
  let high = calc.max(..midi)
  while calc.rem(high, 12) not in (4, 11) { high += 1 }
  let columns = if shapes.len() <= 3 {
    3
  } else if shapes.len() <= 8 {
    4
  } else if shapes.len() <= 10 {
    5
  } else {
    6
  }
  let gap = 2.6mm
  let w = (width - (columns - 1) * gap) / columns
  let h = calc.min(w * 0.4, 13mm)
  grid(
    columns: (w,) * columns,
    column-gutter: gap,
    row-gutter: 2.6mm,
    ..shapes.map(c => stack(
      spacing: 1.1mm,
      narrow(8pt, c.symbol),
      keyboard(c.notes, low, high, w, h, accent),
      text(
        font: mono,
        size: if columns == 6 { 4.6pt } else { 5.6pt },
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

#let key-sign(accent, mark: none) = box(
  width: 2.4mm,
  height: 2.4mm,
  fill: accent,
  stroke: 0.4pt + ink,
  baseline: 15%,
  align(
    center + horizon,
    mark,
  ),
)

#let left-page(week, accent) = page(margin: 0pt, {
  grid(
    rows: (8mm, auto, 1fr, auto, auto, 9mm),
    // The facts
    block(width: 100%, height: 100%, fill: ink, inset: (x: margin), align(
      horizon,
      {
        set text(fill: paper)
        label[Week #pad2(week.n)]
        h(1fr)
        label(dates(week))
        h(1fr)
        label(week.key)
        h(1fr)
        label[#week.bars bars]
      },
    )),
    // The title
    block(width: 100%, inset: (x: margin, y: 5mm), fill-width(
      upper(week.title),
      width,
      13mm,
    )),
    // The voices
    block(
      width: 100%,
      height: 100%,
      fill: accent,
      stroke: (y: heavy + ink),
      layout(size => {
        assert(
          size.height > 16mm,
          message: "week " + str(week.n) + ": the left page is full",
        )
        let inner = size.height - 8mm
        place(dy: 4mm, voices(week.chords, size.width, inner))
      }),
    ),
    // The score
    block(width: 100%, inset: (x: margin - 1mm, top: 4mm, bottom: 3mm), image(
      "/build/scores/" + pad2(week.n) + ".svg",
      width: width + 2mm,
      alt: "Score: " + week.chords.map(c => c.symbol).join(" "),
    )),
    // The shapes
    block(width: 100%, inset: (x: margin, bottom: 2mm), keyboards(
      week,
      accent,
    )),
    block(width: 100%, height: 100%, inset: (x: margin), align(horizon, label(
      size: 5.6pt,
    )[
      #(2 * week.n - 26 * week.issue + 28) #h(1fr) #key-sign(accent) Left hand
      #h(3mm) #key-sign(accent, mark: circle(radius: 0.7mm, fill: ink)) Right hand
    ])),
  )
})

#let boxes(items, columns, size: 6pt, height: 7mm) = grid(
  columns: (1fr,) * columns,
  stroke: hair + ink,
  ..items.map(item => block(height: height, width: 100%, inset: 1.2mm, text(
    font: mono,
    weight: 700,
    size: size,
    item,
  ))),
)

#let section(name) = block(
  above: 0pt,
  below: 2mm,
  width: 100%,
  stroke: (top: heavy + ink),
  inset: (top: 1.4mm, bottom: 1mm),
  label(name),
)

#let numbered(items, accent, size: 10.4pt) = grid(
  columns: (7.5mm, 1fr),
  row-gutter: 3mm,
  ..items
    .enumerate()
    .map(((i, item)) => (
      box(fill: accent, width: 5mm, height: 5mm, align(center + horizon, wide(
        7.6pt,
        str(i + 1),
      ))),
      text(size: size, item),
    ))
    .flatten()
)

#let right-page(week, accent) = page(margin: 0pt, {
  let (from, to) = week.tempo
  let steps = range(0, 8).map(i => str(int(
    calc.round((from + (to - from) * i / 7) / 2) * 2,
  )))
  let text-part = {
    section[How it moves]
    numbered(week.moves, accent)
    v(1fr)
    section[Practise · #week.feel]
    numbered(week.practice, accent)
    v(1fr)
    grid(
      columns: (1fr, 1fr, 25mm),
      column-gutter: 4mm,
      {
        section[Play it in]
        for tune in week.tunes {
          block(below: 2.2mm, text(size: 9.4pt, weight: 600, tune))
        }
      },
      {
        section[Listen]
        for track in week.listen {
          block(below: 2.2mm, text(size: 9.4pt)[#text(
              weight: 600,
              track.title,
            ) \ #track.artist])
        }
      },
      link(week.link, qrcode(week.link, width: 25mm)),
    )
    v(1fr)
  }
  grid(
    rows: (58mm, 1fr, auto, 9mm),
    // The idea
    block(width: 100%, height: 100%, fill: ink, clip: true, {
      place(right + bottom, dx: 3mm, dy: 10mm, wide(
        150pt,
        pad2(week.n),
        fill: accent,
        tracking: -8pt,
      ))
      place(left + top, dx: margin, dy: 7mm, block(
        width: 84mm,
        {
          set par(leading: 0.5em)
          text(fill: paper, weight: 600, size: 12.4pt, week.idea)
        },
      ))
    }),
    block(width: 100%, height: 100%, inset: (x: margin, top: 6mm), layout(
      size => {
        // Without the free space, the text must fit. It cannot flow to a new page.
        let least = measure(block(width: size.width, text-part)).height
        assert(
          least + 4mm < size.height,
          message: "week " + str(week.n) + ": the right page is full",
        )
        text-part
      },
    )),
    // The log
    block(width: 100%, inset: (x: margin), {
      set block(spacing: 0pt)
      grid(
        columns: (13mm, 1fr),
        row-gutter: 1.6mm,
        align: horizon,
        label[Days],
        boxes(
          week.days.map(d => read-date(d).display(
            "[weekday repr:short] [day padding:none]",
          )),
          7,
        ),

        label[Keys], boxes(circle-of-fifths, 12),
        label[Tempo], boxes(steps, 8),
      )
    }),
    block(width: 100%, height: 100%, inset: (x: margin), align(
      right + horizon,
      label(size: 5.6pt)[#(2 * week.n - 26 * week.issue + 29)],
    )),
  )
})

#let spread(week, accent) = {
  left-page(week, accent)
  right-page(week, accent)
}
