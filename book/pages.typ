// datum/pages.typ — cover, front matter, chapter openers.
//
// These pages share the grid with the week pages but are allowed more air: the cover
// is the one place the design argues for itself.

#import "theme.typ": *
#import "chapters.typ": chapters
#import "week.typ": week-dates, spaced-label, chapter-ink
#import "lib.typ": chaos-into-order

#let base-page(fill: paper) = {
  set page(
    width: page-width,
    height: page-height,
    margin: (top: margin-top, bottom: margin-bottom, left: margin-left, right: margin-right),
    fill: fill,
  )
  set text(font: sans, size: size-body, fill: ink, lang: "en")
  set par(leading: 0.66em)
  set par(justify: false)
}

#let furniture(running: none, folio: none) = {
  if running != none {
    place(top + left, dx: 0pt, dy: -8.5mm, text(font: mono, size: size-micro, weight: 500, tracking: 0.12em, fill: ink-faint, caps(running)))
  }
  if folio != none {
    place(bottom + right, dx: 0pt, dy: 8mm, text(font: serif, size: size-small, weight: 500, fill: ink-soft, str(folio)))
  }
}

// ---------------------------------------------------------------------------
// The cover: chaos on the left, order on the right, the title in between.

#let cover() = {
  // No margins: the cover is ink to the trim, so the grid can be placed from absolute
  // page coordinates rather than from the text block.
  set page(width: page-width, height: page-height, margin: 0mm, fill: paper)
  set text(font: sans, size: size-body, fill: ink, lang: "en")
  set par(leading: 0.62em, justify: false)

  // Five full-bleed bands from the top edge to 168 mm, divided by a 15 mm measure grid
  // ruled in paper. A register test as much as a title.
  place(left + top, dx: 0mm, dy: 0mm, box(width: page-width, height: 168mm, {
    grid(
      columns: (1fr,) * 5,
      rows: (1fr,) * 11,
      stroke: 0.3pt + paper.transparentize(45%),
      ..range(0, 55).map(i => box(
        width: 100%,
        height: 100%,
        fill: overprint(inks.at(calc.rem(i, 5)), amount: 34%),
      )),
    )
  }))
  place(left + top, dx: 0mm, dy: 0mm, box(width: page-width, height: 0.4mm, fill: ink))
  place(left + top, dx: 0mm, dy: 166.8mm, box(width: page-width, height: 1.2mm, fill: ink))

  // Title block, on the text grid.
  place(left + top, dx: margin-left, dy: 182mm, block(width: page-width - margin-left - margin-right, {
    text(font: mono, size: size-micro, weight: 500, tracking: 0.16em, fill: ink-soft, "A WEEKLY ALMANAC OF JAZZ HARMONY · 2027")
    v(3.5mm)
    linebreak()
    text(font: serif, size: 56pt, weight: 900, tracking: -0.035em, fill: ink, [Chords])
    linebreak()
    text(font: serif, size: 56pt, weight: 300, style: "italic", tracking: -0.03em, fill: ink-soft, [of 2027])
    v(6mm)
    linebreak()
    line(length: 100%, stroke: (paint: rule, thickness: heavy))
    v(3.5mm)
    linebreak()
    text(font: sans, size: 10.5pt, fill: ink-soft, [
      Fifty-two progressions, one per week, from the first ii–V–I to the last symmetrical
      cycle. Each week is one page: the form, the voice leading, the analysis, one thing
      to practise and one thing to hear.
    ])
  }))

  // Colophon, set as a printer's slug across the foot.
  let slug(lines) = block({
    for (i, l) in lines.enumerate() {
      if i > 0 { linebreak() }
      text(font: mono, size: 6.2pt, tracking: 0.1em, fill: ink-soft, l)
    }
  })
  place(left + top, dx: margin-left, dy: page-height - margin-bottom + 2mm, block(width: page-width - margin-left - margin-right, {
    grid(
      columns: (1fr, 1fr, 1fr),
      column-gutter: 4mm,
      slug(("DATUM · EDITION 01", "SET IN FRAUNCES, INTER,", "JETBRAINS MONO", "PRINTED A4 PORTRAIT")),
      slug(("52 WEEKS", "7 CHAPTERS", "5 SPOT INKS", "1 PAGE PER WEEK")),
      align(right + top, slug(("SET IN TYPST", "FROM ONE SET OF RECORDS", "THE SAME BOOK ON SCREEN"))),
    )
  }))
}

// ---------------------------------------------------------------------------
// Front matter

#let title-page() = {
  base-page()
  furniture(folio: 1)
  v(40mm)
  text(font: mono, size: size-micro, weight: 500, tracking: 0.16em, fill: ink-soft, "DATUM · 2027")
  v(4mm)
  linebreak()
  text(font: serif, size: 40pt, weight: 900, tracking: -0.03em, fill: ink, [Chords])
  linebreak()
  text(font: serif, size: 40pt, weight: 300, style: "italic", tracking: -0.03em, fill: ink-soft, [of 2027])
  v(8mm)
  linebreak()
  line(length: 42mm, stroke: (paint: rule, thickness: heavy))
  v(6mm)
  linebreak()
  text(font: sans, size: 10.5pt, fill: ink-soft, [
    A week-by-week course in jazz harmony, written for players who already read chord symbols
    and want to know why they work. One progression to a page: its form, its voice leading,
    its analysis, one exercise, and what to listen to.
  ])
  place(bottom + left, dx: 0pt, dy: 8mm, text(font: mono, size: 6.4pt, tracking: 0.1em, fill: ink-faint, [
    FIRST EDITION · 2027 · PRINTED AND SCREEN EDITIONS FROM ONE SOURCE
  ]))
}

#let how-to-read() = {
  base-page()
  furniture(running: "How to read a week", folio: 2)
  text(font: sans, size: 22pt, weight: 500, tracking: -0.01em, fill: ink, [How to read a week])
  v(5mm)
  text(font: sans, size: 9.4pt, fill: ink-soft, [
    Every week is one page, and every page has the same seven parts. Learn the order once and
    you can read any week in thirty seconds and then spend the week on the music.
  ])
  v(7mm)

  let item(n, head, body) = grid(
    columns: (7mm, 1fr),
    column-gutter: 3mm,
    align(left + top, text(font: mono, size: 7.4pt, weight: 700, fill: inks.at(1), pad2(n))),
    align(left + top, {
      text(font: sans, size: 9.2pt, weight: 600, fill: ink, head)
      linebreak()
      text(font: sans, size: 9pt, fill: ink-soft, body)
    }),
  )

  item(1, [The head], [Week number and dates, the chapter, the title, and a thesis: three or four sentences that say what the week is actually about. If you read nothing else, read this.])
  v(4mm)
  item(2, [The spec strip], [Key, mode, meter, tempo and form. Tempo is the recording's, not a rule. Form tells you how many bars are on the page.])
  v(4mm)
  item(3, [The progression], [Real measures, with bar lines: the width of a chord cell is the time it lasts. A chord that fills a whole bar is as wide as the bar.])
  v(4mm)
  item(4, [The pitch field], [The signature diagram. Twelve chromatic rungs, one column per chord. A dot marks a chord tone; the filled dot is the root and the ring is a guide tone — third or seventh. Read horizontally to see voice leading: a tone that stays is a straight line, a semitone is one rung.])
  v(4mm)
  item(5, [How it moves], [Three or four numbered observations about the harmony. These are the analysis; the numbers are in the order you should hear them.])
  v(4mm)
  item(6, [Practice], [One instruction, not a syllabus. Do it for the week and stop.])
  v(4mm)
  item(7, [Listen], [Two or three records. Prefer the earliest recording of a tune: the harmony is usually clearest before it has been reharmonised by everyone.])

  v(6mm)
  line(length: 100%, stroke: (paint: rule-soft, thickness: hair))
  v(3mm)
  text(font: mono, size: 6.6pt, tracking: 0.08em, fill: ink-faint, [
    CHORD SYMBOLS FOLLOW THE USUAL JAZZ SHORTHAND: ∆ MAJOR SEVENTH · − MINOR · ø HALF-DIMINISHED · ° DIMINISHED · ♭/♯ ALTERATIONS. ROMAN NUMERALS ARE UPPER CASE FOR MAJOR AND DOMINANT, LOWER CASE FOR MINOR, WITH ♭ AND ♯ FOR BORROWED DEGREES.
  ])
}

#let map-page(weeks) = {
  base-page()
  furniture(running: "The map", folio: 3)
  text(font: sans, size: 22pt, weight: 500, tracking: -0.01em, fill: ink, [The map])
  v(4mm)
  text(font: sans, size: 9.4pt, fill: ink-soft, [
    The year is in seven chapters. Each chapter owns a spot ink; the ink of a week's page is the
    fastest way to know where you are.
  ])
  v(7mm)

  // Two columns of chapter blocks, so the list fits one page and reads as an index.
  let cells = ()
  for ch in chapters {
    let ink = inks.at(calc.rem(ch.n - 1, inks.len()))
    let ws = weeks.filter(w => w.chapter == ch.n)
    cells.push(block(width: 100%, breakable: false, {
      box(width: 100%, height: 1.6mm, fill: ink)
      v(1.6mm)
      linebreak()
      grid(
        columns: (1fr, auto),
        align: horizon,
        text(font: mono, size: size-micro, weight: 500, tracking: 0.12em, fill: ink-soft, "CHAPTER " + pad2(ch.n)),
        text(font: mono, size: size-micro, weight: 500, tracking: 0.06em, fill: ink-faint, str(ws.first().at("n")) + "–" + str(ws.last().at("n"))),
      )
      v(1mm)
      linebreak()
      text(font: serif, size: 14pt, weight: 600, tracking: -0.01em, fill: ink, ch.name)
      v(0.8mm)
      linebreak()
      text(font: sans, size: 8pt, fill: ink-soft, ch.subtitle)
      v(1.4mm)
      linebreak()
      text(font: sans, size: 7.6pt, fill: ink-faint, ws.map(w => w.at("title")).join("  ·  "))
    }))
  }
  grid(columns: (1fr, 1fr), column-gutter: 8mm, row-gutter: 7mm, ..cells)
}

#let chapter-opener(ch, folio: none) = {
  base-page()
  furniture(folio: folio)
  let ink = inks.at(calc.rem(ch.n - 1, inks.len()))
  // A full-bleed ink block at the top; the number sits inside it.
  place(left + top, dx: -margin-left, dy: -margin-top, box(width: page-width, height: 70mm, fill: overprint(ink, amount: 18%)))
  place(left + top, dx: -margin-left, dy: -margin-top, box(width: page-width, height: 70mm, {
    // lattice of marks in the ink
    let cols = 24
    let rows = 9
    grid(
      columns: (1fr,) * cols,
      rows: (1fr,) * rows,
      ..range(0, cols * rows).map(i => {
        let on = calc.rem(i * 5 + ch.n * 3, 9) == 0
        box(width: 100%, height: 100%, fill: if on { overprint(ink, amount: 45%) })
      }),
    )
  }))
  place(left + top, dx: 0pt, dy: 60mm, text(font: mono, size: size-micro, weight: 500, tracking: 0.16em, fill: ink, "CHAPTER " + pad2(ch.n)))
  place(left + top, dx: 0pt, dy: 64mm, text(font: serif, size: 62pt, weight: 900, tracking: -0.04em, fill: ink, pad2(ch.n)))

  v(120mm)
  text(font: serif, size: 30pt, weight: 700, tracking: -0.025em, fill: ink, ch.name)
  v(1.6mm)
  linebreak()
  text(font: serif, size: 15pt, weight: 300, style: "italic", fill: ink-soft, ch.subtitle)
  v(6mm)
  linebreak()
  line(length: 100%, stroke: (paint: rule, thickness: heavy))
  v(4mm)
  linebreak()
  text(font: sans, size: 10pt, fill: ink, ch.essay)
  v(5mm)
  linebreak()
  block(width: 100%, inset: (x: 4mm, y: 3.4mm), fill: overprint(inks.at(1), amount: 91%), {
    set par(justify: false)
    text(font: sans, size: 8.8pt, fill: ink, caps("Note") + "  " + ch.note)
  })
}
