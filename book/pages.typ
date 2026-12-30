// datum/pages.typ — cover, front matter, chapter openers.
//
// These pages share the grid with the week pages but are allowed more air: the cover
// is the one place the design argues for itself.

#import "theme.typ": *
#import "chapters.typ": chapters
#import "week.typ": chapter-ink, spaced-label, week-dates
#import "notestrip.typ": spell, staff
#import "harmony.typ": letter-to-pc

// The page geometry itself lives in `main.typ`: a `set page` inside a function body only
// reaches content inside that body, so per-page geometry has to be the document default
// (or an explicit `page(...)` element). Only the type settings are set here.
#let base-page(fill: paper) = {
  set text(font: sans, size: size-body, fill: ink, lang: "en")
  set par(leading: 0.66em)
  set par(justify: false)
}

#let furniture(running: none, folio: none) = {
  if running != none {
    place(top + left, dx: 0pt, dy: -8.5mm, text(
      font: mono,
      size: size-micro,
      weight: 500,
      tracking: 0.12em,
      fill: ink-faint,
      caps(running),
    ))
  }
  if folio != none {
    place(bottom + right, dx: 0pt, dy: 8mm, text(
      font: serif,
      size: size-small,
      weight: 500,
      fill: ink-soft,
      str(folio),
    ))
  }
}

// ---------------------------------------------------------------------------
// The cover: chaos on the left, order on the right, the title in between.

// The cover: ink to the trim. It bleeds the same way the chapter openers do — a `place`
// offset by the margin — rather than with a `page(margin: 0mm)`, which would leak its
// geometry into every page after it.
#let cover() = {
  base-page()
  set par(leading: 0.62em, justify: false)

  // Five full-bleed bands from the top edge to 168 mm, divided by a 15 mm measure grid
  // ruled in paper. A register test as much as a title.
  place(left + top, dx: -margin-left, dy: -margin-top, box(
    width: page-width,
    height: 168mm,
    {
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
    },
  ))
  place(left + top, dx: -margin-left, dy: -margin-top, box(
    width: page-width,
    height: 0.4mm,
    fill: ink,
  ))
  place(left + top, dx: -margin-left, dy: 166.8mm - margin-top, box(
    width: page-width,
    height: 1.2mm,
    fill: ink,
  ))

  // Title block, placed absolutely so it can never collide with the colophon.
  place(left + top, dx: 0pt, dy: 158mm, block(width: 88mm, {
    text(
      font: mono,
      size: size-micro,
      weight: 500,
      tracking: 0.16em,
      fill: ink-soft,
      "A WEEKLY ALMANAC OF JAZZ HARMONY · 2027",
    )
    v(3.5mm)
    linebreak()
    text(
      font: serif,
      size: 58pt,
      weight: 900,
      tracking: -0.035em,
      fill: ink,
      [Datum],
    )
    linebreak()
    text(
      font: serif,
      size: 34pt,
      weight: 300,
      style: "italic",
      tracking: -0.03em,
      fill: ink-soft,
      [2027],
    )
    v(6mm)
    linebreak()
    line(length: 100%, stroke: (paint: rule, thickness: heavy))
    v(3.5mm)
    linebreak()
    text(font: sans, size: 9.6pt, fill: ink-soft, [
      Fifty-two progressions, one per week, from the first ii–V–I to the last symmetrical
      cycle. Each week is one page: the form, the voice leading, the analysis, one thing to
      practise, one thing to hear — and seven ruled days to write in.
    ])
  }))

  // Colophon, set as a printer's slug at the foot.
  let slug(lines) = block({
    for (i, l) in lines.enumerate() {
      if i > 0 { linebreak() }
      text(font: mono, size: 6.2pt, tracking: 0.1em, fill: ink-soft, l)
    }
  })
  // Absolute too, so it cannot land on the blurb: 279 mm from the trim, 18 mm from the foot.
  place(left + top, dx: 0pt, dy: 264mm, block(width: 100%, {
    grid(
      columns: (1fr, 1fr, 1fr),
      column-gutter: 4mm,
      slug((
        "DATUM · EDITION 01",
        "SET IN FRAUNCES, INTER,",
        "JETBRAINS MONO, BRAVURA",
        "PRINTED A4 PORTRAIT",
      )),
      slug(("52 WEEKS", "7 CHAPTERS", "5 SPOT INKS", "1 PAGE PER WEEK")),
      align(right + top, slug((
        "SET IN TYPST",
        "FROM ONE SET OF RECORDS",
        "THE SAME BOOK ON SCREEN",
      ))),
    )
  }))
}

#let title-page() = {
  base-page()
  furniture(folio: 1)
  v(42mm)
  text(
    font: mono,
    size: size-micro,
    weight: 500,
    tracking: 0.16em,
    fill: ink-soft,
    "DATUM · 2027",
  )
  v(4mm)
  linebreak()
  text(
    font: serif,
    size: 46pt,
    weight: 900,
    tracking: -0.03em,
    fill: ink,
    [Datum],
  )
  linebreak()
  text(
    font: serif,
    size: 28pt,
    weight: 300,
    style: "italic",
    tracking: -0.03em,
    fill: ink-soft,
    [2027],
  )
  v(8mm)
  linebreak()
  line(length: 42mm, stroke: (paint: rule, thickness: heavy))
  v(6mm)
  linebreak()
  // A 78 mm measure: the same line length the week pages use, so the book has one voice.
  block(width: 78mm, text(font: sans, size: 10pt, fill: ink-soft, [
    A week-by-week course in jazz harmony, written for players who already read chord
    symbols and want to know why they work. One progression to a page: its form, its
    voice leading, its analysis, one exercise, and what to listen to.
  ]))
  v(5mm)
  linebreak()
  block(width: 78mm, text(font: sans, size: 9pt, fill: ink-soft, [
    It is also a calendar. Every week page carries the seven days of that week, ruled and
    blank, for your own dates; two planner spreads at the front give the whole year.
  ]))
  place(bottom + left, dx: 0pt, dy: 8mm, text(
    font: mono,
    size: 6.4pt,
    tracking: 0.1em,
    fill: ink-faint,
    [
      FIRST EDITION · 2027 · PRINTED AND SCREEN EDITIONS FROM ONE SOURCE
    ],
  ))
}

#let how-to-read() = {
  base-page()
  furniture(running: "How to read a week", folio: 2)
  text(
    font: sans,
    size: 22pt,
    weight: 500,
    tracking: -0.01em,
    fill: ink,
    [How to read a week],
  )
  v(5mm)
  text(font: sans, size: 9.4pt, fill: ink-soft, [
    Every week is one page, and every page has the same eight parts. Learn the order once and
    you can read any week in thirty seconds, then spend the week on the music. Under the
    title is your diary strip: seven days, with room to write.
  ])
  v(7mm)

  let item(n, head, body) = grid(
    columns: (7mm, 1fr),
    column-gutter: 3mm,
    align(left + top, text(
      font: mono,
      size: 7.4pt,
      weight: 700,
      fill: inks.at(1),
      pad2(n),
    )),
    align(left + top, {
      text(font: sans, size: 9.2pt, weight: 600, fill: ink, head)
      linebreak()
      text(font: sans, size: 9pt, fill: ink-soft, body)
    }),
  )

  item(
    1,
    [The head],
    [Week number and dates, the chapter, the title, and a thesis: three or four sentences that say what the week is actually about. If you read nothing else, read this.],
  )
  v(4mm)
  item(
    2,
    [The spec strip],
    [Key, mode, meter, tempo and form. Tempo is the recording's, not a rule. Form tells you how many bars are on the page.],
  )
  v(4mm)
  item(
    3,
    [The progression],
    [Real measures, with bar lines: the width of a chord cell is the time it lasts. A chord that fills a whole bar is as wide as the bar.],
  )
  v(4mm)
  item(
    4,
    [Notes],
    [The roots of the chords on a treble and a bass staff, with clefs, at their written pitch. Read left to right and the progression is a bass line.],
  )
  v(4mm)
  item(
    5,
    [The circle],
    [The week's roots plotted on the circle of fifths, with the motion between them drawn inside the ring. Clockwise is a fifth up, anticlockwise a fifth down. A filled dot is a root the week visits; the ringed one opens the progression. The line to the right counts the chords and names the steps.],
  )
  v(4mm)
  item(
    6,
    [How it moves],
    [Three or four numbered observations about the harmony, in the order you should hear them.],
  )
  v(4mm)
  item(
    7,
    [Practice],
    [One instruction, not a syllabus. Do it for the week and stop.],
  )
  v(4mm)
  item(
    8,
    [Listen],
    [Two or three records. Prefer the earliest recording of a tune: the harmony is clearest before everyone has reharmonised it. The address in the foot of every page finds them on music.lab86.io.],
  )
  v(6mm)
  line(length: 100%, stroke: (paint: rule, thickness: heavy))
  v(3mm)
  text(font: sans, size: 9.2pt, weight: 600, fill: ink, [And the week itself])
  linebreak()
  text(font: sans, size: 9pt, fill: ink-soft, [
    The strip under the thesis is yours. Each column is a day of that week, dated, with
    room underneath for the gig, the lesson, the thing you meant to practise. The year
    planner at the front does the same job for the whole calendar.
  ])

  v(6mm)
  line(length: 100%, stroke: (paint: rule-soft, thickness: hair))
  v(3mm)
  text(font: mono, size: 6.6pt, tracking: 0.08em, fill: ink-faint, [
    CHORD SYMBOLS FOLLOW THE USUAL JAZZ SHORTHAND: ∆ MAJOR SEVENTH · − MINOR · ø HALF-DIMINISHED · ° DIMINISHED · ♭/♯ ALTERATIONS. ROMAN NUMERALS ARE UPPER CASE FOR MAJOR AND DOMINANT, LOWER CASE FOR MINOR, WITH ♭ AND ♯ FOR BORROWED DEGREES.
  ])
}

#let map-page(weeks) = {
  base-page()
  furniture(running: "The map", folio: 5)
  text(
    font: sans,
    size: 22pt,
    weight: 500,
    tracking: -0.01em,
    fill: ink,
    [The map],
  )
  v(5mm)
  block(width: 124mm, text(font: sans, size: 9.4pt, fill: ink-soft, [
    The year is in seven chapters. Each chapter owns a spot ink; the ink of a week's page is
    the fastest way to know where you are.
  ]))
  v(9mm)

  // Seven rows, one per chapter: ink chip, name and subtitle, and where it sits in the year.
  // A list, not a grid — the chapter names are the only thing worth scanning here.
  for (i, ch) in chapters.enumerate() {
    let ink = inks.at(calc.rem(ch.n - 1, inks.len()))
    let ws = weeks.filter(w => w.chapter == ch.n)
    if i > 0 { v(2.8mm) }
    linebreak()
    grid(
      columns: (5mm, 1fr, 32mm),
      column-gutter: 5mm,
      align: top,
      box(width: 5mm, height: 5mm, fill: ink),
      {
        text(
          font: serif,
          size: 17pt,
          weight: 600,
          tracking: -0.012em,
          fill: ink,
          ch.name,
        )
        h(3.2mm)
        text(
          font: serif,
          size: 10pt,
          weight: 300,
          style: "italic",
          fill: ink-faint,
          ch.subtitle,
        )
        v(1.8mm)
        linebreak()
        text(
          font: sans,
          size: 7.4pt,
          fill: ink-soft,
          ws.map(w => w.at("title")).join("  ·  "),
        )
      },
      align(right + top, {
        text(
          font: mono,
          size: 6.2pt,
          weight: 500,
          tracking: 0.1em,
          fill: ink-soft,
          "CHAPTER "
            + pad2(ch.n)
            + "  ·  WEEKS "
            + pad2(ws.first().at("n"))
            + "–"
            + pad2(ws.last().at("n")),
        )
      }),
    )
  }
}

#let chapter-opener(ch, folio: none) = {
  base-page()
  furniture(folio: folio)
  let ink = inks.at(calc.rem(ch.n - 1, inks.len()))
  // A full-bleed ink block at the top; the number sits inside it.
  place(left + top, dx: -margin-left, dy: -margin-top, box(
    width: page-width,
    height: 70mm,
    fill: overprint(ink, amount: 18%),
  ))
  place(left + top, dx: -margin-left, dy: -margin-top, box(
    width: page-width,
    height: 70mm,
    {
      // lattice of marks in the ink
      let cols = 24
      let rows = 9
      grid(
        columns: (1fr,) * cols,
        rows: (1fr,) * rows,
        ..range(0, cols * rows).map(i => {
          let on = calc.rem(i * 5 + ch.n * 3, 9) == 0
          box(width: 100%, height: 100%, fill: if on {
            overprint(ink, amount: 45%)
          })
        }),
      )
    },
  ))
  place(left + top, dx: 0pt, dy: 60mm, text(
    font: mono,
    size: size-micro,
    weight: 500,
    tracking: 0.16em,
    fill: ink,
    "CHAPTER " + pad2(ch.n),
  ))
  place(left + top, dx: 0pt, dy: 64mm, text(
    font: serif,
    size: 62pt,
    weight: 900,
    tracking: -0.04em,
    fill: ink,
    pad2(ch.n),
  ))

  v(120mm)
  text(
    font: serif,
    size: 30pt,
    weight: 700,
    tracking: -0.025em,
    fill: ink,
    ch.name,
  )
  v(1.6mm)
  linebreak()
  text(
    font: serif,
    size: 15pt,
    weight: 300,
    style: "italic",
    fill: ink-soft,
    ch.subtitle,
  )
  v(6mm)
  linebreak()
  line(length: 100%, stroke: (paint: rule, thickness: heavy))
  v(4mm)
  linebreak()
  text(font: sans, size: 10pt, fill: ink, ch.essay)
  v(5mm)
  linebreak()
  block(
    width: 100%,
    inset: (x: 4mm, y: 3.4mm),
    fill: overprint(inks.at(1), amount: 91%),
    {
      set par(justify: false)
      text(font: sans, size: 8.8pt, fill: ink, caps("Note") + "  " + ch.note)
    },
  )
}

// ---------------------------------------------------------------------------
// The year at a glance: six months to a page, every day a cell big enough to write in,
// and a ruled notes block at the foot. This is the page you plan the year on.

#let month-name = (
  "January",
  "February",
  "March",
  "April",
  "May",
  "June",
  "July",
  "August",
  "September",
  "October",
  "November",
  "December",
)

#let month-grid(year, month) = {
  let first = datetime(year: year, month: month, day: 1)
  // Monday-first offset: `weekday()` is 1 for Sunday.
  let lead = calc.rem(first.weekday() + 5, 7)
  let last = (31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31).at(month - 1)
  let days = range(1, last + 1)
  set text(font: mono, size: 5.6pt, weight: 500)
  block(width: 100%, {
    text(
      font: serif,
      size: 11pt,
      weight: 700,
      tracking: -0.01em,
      fill: ink,
      month-name.at(month - 1),
    )
    v(1.6mm)
    grid(
      columns: (1fr,) * 7,
      rows: (2.8mm,) + (8.8mm,) * 6,
      stroke: hair + rule-soft,
      ..("M", "T", "W", "T", "F", "S", "S").map(d => align(
        center + horizon,
        text(fill: ink-faint, d),
      )),
      ..range(0, lead).map(_ => box()),
      ..days.map(d => {
        let date = datetime(year: year, month: month, day: d)
        let w = (
          calc.floor((date - datetime(year: 2027, month: 1, day: 4)).days() / 7)
            + 1
        )
        box(width: 100%, height: 100%, {
          place(top + left, dx: 0.9mm, dy: 0.7mm, text(fill: ink-soft, str(d)))
          if w >= 1 and w <= 52 {
            place(bottom + right, dx: -0.7mm, dy: -0.6mm, text(
              size: 4.2pt,
              fill: ink-faint,
              "W" + pad2(w),
            ))
          }
        })
      }),
    )
  })
}

#let planner-part(months, running: "The year", folio: none, note: "") = {
  base-page()
  furniture(running: running, folio: folio)
  text(
    font: sans,
    size: 22pt,
    weight: 500,
    tracking: -0.01em,
    fill: ink,
    [The year],
  )
  v(5mm)
  block(width: 124mm, text(font: sans, size: 9.4pt, fill: ink-soft, note))
  v(7mm)
  grid(
    columns: (1fr,) * 3,
    rows: (auto,) * 2,
    column-gutter: 7mm,
    row-gutter: 7mm,
    ..months.map(m => month-grid(2027, m)),
  )
  // Notes: ruled by hand-width, for the appointments that have no chord.
  v(6mm)
  line(length: 100%, stroke: (paint: rule, thickness: heavy))
  v(2mm)
  text(
    font: mono,
    size: size-micro,
    weight: 500,
    tracking: 0.14em,
    fill: ink-soft,
    "NOTES",
  )
  v(3mm)
  for i in range(0, 6) {
    line(length: 100%, stroke: (paint: rule-soft, thickness: hair))
    if i < 5 { v(5.4mm) }
  }
}

#let planner() = {
  planner-part(
    range(1, 7),
    running: "The year · January–June",
    folio: 3,
    note: [
      Twelve months, every day ruled. The small grey number in the corner of a day is its
      chord week, so you can find a week from a date: week 1 begins Monday 4 January.
    ],
  )
  pagebreak()
  planner-part(
    range(7, 13),
    running: "The year · July–December",
    folio: 4,
    note: [
      Weeks 27 to 52. Week 53 does not exist in 2027: the year closes on Friday 31
      December, in the last days of week 52.
    ],
  )
}

// ---------------------------------------------------------------------------
// The circle: the twelve keys, their relative minors, and the twelve roots drawn on the
// staff. A reference page between the map and the first chapter.

#let circle-keys = (
  (maj: "C", min: "a", acc: "", n: 0),
  (maj: "G", min: "e", acc: "♯", n: 1),
  (maj: "D", min: "b", acc: "♯♯", n: 2),
  (maj: "A", min: "f♯", acc: "♯♯♯", n: 3),
  (maj: "E", min: "c♯", acc: "♯♯♯♯", n: 4),
  (maj: "B", min: "g♯", acc: "♯♯♯♯♯", n: 5),
  (maj: "G♭", min: "e♭", acc: "♭♭♭♭♭♭", n: 6),
  (maj: "D♭", min: "b♭", acc: "♭♭♭♭♭", n: 5),
  (maj: "A♭", min: "f", acc: "♭♭♭♭", n: 4),
  (maj: "E♭", min: "c", acc: "♭♭♭", n: 3),
  (maj: "B♭", min: "g", acc: "♭♭", n: 2),
  (maj: "F", min: "d", acc: "♭", n: 1),
)

#let circle-page() = {
  base-page()
  furniture(running: "The circle", folio: 6)
  text(
    font: sans,
    size: 22pt,
    weight: 500,
    tracking: -0.01em,
    fill: ink,
    [The circle],
  )
  v(5mm)
  block(width: 124mm, text(font: sans, size: 9.4pt, fill: ink-soft, [
    Twelve keys in fifths. Clockwise adds a sharp, anticlockwise a flat. The outer name is
    the major key, the inner name its relative minor.
  ]))
  v(6mm)

  // Circle on the left, reading notes on the right.
  let cx = 55mm
  let cy = 56mm
  let r = 35mm
  let r-out = 47mm
  let r-in = 24mm
  let ring = block(width: 110mm, height: 112mm, {
    place(left + top, dx: cx - r, dy: cy - r, box(
      width: 2 * r,
      height: 2 * r,
      stroke: (paint: rule, thickness: 1.1pt),
      radius: 50%,
    ))
    // Ticks at each half-hour: the direction of fifths, clockwise.
    for i in range(0, 12) {
      let a = -90deg + i * 30deg + 15deg
      let x0 = cx + (r - 1.8mm) * calc.cos(a)
      let y0 = cy + (r - 1.8mm) * calc.sin(a)
      let x1 = cx + (r + 1.8mm) * calc.cos(a)
      let y1 = cy + (r + 1.8mm) * calc.sin(a)
      place(left + top, dx: x0, dy: y0, line(
        start: (0pt, 0pt),
        end: (x1 - x0, y1 - y0),
        stroke: (paint: rule-soft, thickness: hair),
      ))
    }
    for (i, k) in circle-keys.enumerate() {
      let a = -90deg + i * 30deg
      // Major, outside the ring: name, then the key signature in small type.
      let xo = cx + r-out * calc.cos(a)
      let yo = cy + r-out * calc.sin(a)
      place(left + top, dx: xo - 12mm, dy: yo - 5.5mm, box(
        width: 24mm,
        height: 11mm,
        align(center + horizon, {
          text(
            font: serif,
            size: 17pt,
            weight: 700,
            tracking: -0.01em,
            fill: ink,
            k.maj,
          )
          h(1.2mm)
          text(font: mono, size: 5.8pt, weight: 500, fill: ink-faint, if k.n
            == 0 {
            ""
          } else {
            str(k.n) + k.acc
          })
        }),
      ))
      // Relative minor, inside the ring.
      let xi = cx + r-in * calc.cos(a)
      let yi = cy + r-in * calc.sin(a)
      place(left + top, dx: xi - 10mm, dy: yi - 3mm, box(
        width: 20mm,
        height: 6mm,
        align(center + horizon, text(
          font: serif,
          size: 9.2pt,
          weight: 400,
          style: "italic",
          fill: ink-soft,
          k.min + " min",
        )),
      ))
    }
    place(left + top, dx: cx - 15mm, dy: cy - 4.5mm, box(
      width: 30mm,
      height: 9mm,
      align(center + horizon, {
        text(
          font: mono,
          size: 5.8pt,
          weight: 500,
          tracking: 0.1em,
          fill: ink-faint,
          "CLOCKWISE",
        )
        v(1mm)
        linebreak()
        text(
          font: mono,
          size: 5.8pt,
          weight: 500,
          tracking: 0.1em,
          fill: ink-faint,
          "UP A FIFTH",
        )
      }),
    ))
  })

  let note(head, body) = block({
    text(font: sans, size: 8.6pt, weight: 600, fill: ink, head)
    v(1mm)
    linebreak()
    text(font: sans, size: 8.2pt, fill: ink-soft, body)
  })
  let notes = block({
    note(
      [Clockwise is a fifth up],
      [C–G–D–A–E–B. This is the root motion of ii–V–I read backwards, and the bass of Autumn Leaves.],
    )
    v(6mm)
    linebreak()
    note(
      [Anticlockwise is a fourth up],
      [D–G–C: the bass of every ii–V–I. Most standards are built from this direction.],
    )
    v(6mm)
    linebreak()
    note(
      [Neighbours differ by one note],
      [Step one place and you change a single pitch: C major to G major is F to F♯.],
    )
    v(6mm)
    linebreak()
    note(
      [Opposite is a tritone],
      [C and G♭, B and F. The two poles of the circle are the two poles of the dominant.],
    )
  })

  grid(
    columns: (110mm, 1fr),
    column-gutter: 6mm,
    align: top,
    ring, notes,
  )
  v(4mm)

  // The twelve roots in circle order, treble then bass: the circle as a line of notes.
  let flats = (
    false,
    false,
    false,
    false,
    false,
    false,
    true,
    true,
    true,
    true,
    true,
    true,
  )
  let notes(oct) = circle-keys
    .enumerate()
    .map(((i, k)) => {
      let pc = (
        letter-to-pc.at(k.maj.at(0))
          + (
            if k.maj.contains("♭") {
              -1
            } else if k.maj.contains("♯") {
              1
            } else {
              0
            }
          )
      )
      let (letter, o, acc) = spell(
        calc.rem(pc, 12),
        octave: oct,
        flats: flats.at(i),
      )
      (letter: letter, oct: o, acc: acc)
    })
  text(
    font: mono,
    size: size-micro,
    weight: 500,
    tracking: 0.12em,
    fill: ink-soft,
    "THE TWELVE ROOTS IN CIRCLE ORDER · TREBLE THEN BASS",
  )
  v(2mm)
  staff(notes(4), clef: "treble", ss: 1.42mm)
  v(1mm)
  staff(notes(3), clef: "bass", ss: 1.42mm)
}
