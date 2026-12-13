// datum/week.typ — one week of the almanac: a single A4 portrait page.
//
//   ┌──┬────────┬──────────────────────────────────────────┐
//   │  │ W07    │  title · deck · thesis                   │
//   │in│ Feb    │  progression strip                       │
//   │k │ key    │  pitch field                             │
//   │  │ meter  │  analysis · drill · listening            │
//   └──┴────────┴──────────────────────────────────────────┘
//
// Everything is data: `weeks.typ` holds 52 records, this file turns one into a page.

#import "theme.typ": *
#import "harmony.typ": *

#let chapter-ink(ch) = inks.at(calc.rem(ch - 1, inks.len()))

// Mon 4 Jan 2027 is the Monday of ISO week 1.
#let week-dates(n) = {
  let monday = datetime(year: 2027, month: 1, day: 4) + duration(days: 7 * (n - 1))
  let sunday = monday + duration(days: 6)
  let months = ("Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec")
  let short(d, with-month) = {
    let mon = months.at(d.month() - 1)
    if with-month { mon + " " + str(d.day()) } else { str(d.day()) }
  }
  (short(monday, true), short(sunday, monday.month() != sunday.month()))
}

#let spaced-label(body, color: ink-soft) = text(
  font: mono,
  size: size-micro,
  weight: 500,
  tracking: 0.14em,
  fill: color,
  caps(body),
)

// A small two-line label/value block, grid-exact so stacks never drift.
#let kv(k, val, ink: ink, k-ink: ink-faint, v-size: 8.6pt) = grid(
  rows: auto,
  row-gutter: 0.9mm,
  text(font: mono, size: size-micro, weight: 500, tracking: 0.14em, fill: k-ink, caps(k)),
  text(font: sans, size: v-size, weight: 500, fill: ink, val),
)

// The spec strip: key, mode, meter, tempo, form across the text block.
#let spec-strip(items, ink: ink) = {
  let cells = items.map(((k, v)) => kv(k, v, ink: ink, v-size: 8.2pt))
  grid(columns: (1fr,) * items.len(), stroke: (top: heavy), row-gutter: 0pt, ..cells.map(c => box(inset: (top: 2.4mm, bottom: 1.5mm, x: 0pt), width: 100%, c)))
}

// Beats in a bar, from a meter string like "4/4" or "6/8".
#let beats-per-bar(meter) = {
  let t = if type(meter) == str { meter } else { meter.text }
  let m = t.match(regex("^([0-9]+)/([0-9]+)$"))
  if m == none { 4 } else { int(m.captures.at(0)) * 4 / int(m.captures.at(1)) }
}

// Group a chord list into bars. Chords with `beats` that cross a bar line are split,
// so `(root: "C", qual: "maj7", beats: 8)` in 4/4 fills two bars.
#let into-bars(chords, meter) = {
  let per = beats-per-bar(meter)
  let bars = ()
  let bar = ()
  let filled = 0
  for c in chords {
    let left = c.at("beats", default: 4)
    while left > 0 {
      let take = calc.min(left, per - filled)
      bar.push((chord: c, beats: take))
      filled += take
      left -= take
      if filled == per {
        bars.push(bar)
        bar = ()
        filled = 0
      }
    }
  }
  if bar.len() > 0 { bars.push(bar) }
  bars
}

// A chord symbol, sized to the editorial voice.
#let sym(c, ink: ink, size: 17pt) = text(font: serif, size: size, weight: 600, tracking: -0.01em, fill: ink, chord-sym(c))

// One bar: chords separated by hairline beats, framed above and below.
#let bar-cell(bar, per, ink: ink, size: 17pt) = {
  set text(font: mono, size: size-micro)
  let inner = bar.map(((chord, beats)) => box(
    width: 100% * beats / per,
    inset: (y: 1.9mm, x: 0.8mm),
    align(center, sym(chord, ink: ink, size: size)),
  ))
  box(
    width: 100%,
    stroke: (top: heavy, bottom: hair),
    grid(columns: bar.map(((chord, beats)) => 1fr * beats), column-gutter: 0pt, ..inner),
  )
}

// The progression, four bars to a line.
#let progression(chords, meter: "4/4", ink: ink, per-row: 4, size: 17pt) = {
  let bars = into-bars(chords, meter)
  let per = beats-per-bar(meter)
  let rows = ()
  for i in range(0, bars.len(), step: per-row) {
    rows.push(bars.slice(i, calc.min(i + per-row, bars.len())))
  }
  let cells = ()
  for r in rows {
    for b in r { cells.push(bar-cell(b, per, ink: ink, size: size)) }
    for _ in range(0, per-row - r.len()) { cells.push(box()) }
  }
  grid(columns: (1fr,) * per-row, column-gutter: 2.6mm, row-gutter: 3.4mm, ..cells)
}

// One numbered analysis point.
#let move(n, head, body, ink: ink) = grid(
  columns: (5.5mm, 1fr),
  column-gutter: 2mm,
  align(left + top, text(font: mono, size: 7pt, weight: 700, fill: ink, pad2(n))),
  align(left + top, {
    text(font: sans, size: size-small, weight: 600, fill: ink, head)
    linebreak()
    text(font: sans, size: size-small, weight: 400, fill: ink-soft, body)
  }),
)

// ---------------------------------------------------------------------------

// A row whose rail label floats in the margin instead of taking part in the row height.
#let rail-row(label, body) = block(width: 100%, {
  if label != none {
    place(left + top, dx: 0pt, dy: 0.2mm, box(width: rail-width, spaced-label(label)))
  }
  pad(left: rail-width + gutter, body)
})

// Fit the rows to the page: measure everything, then share the leftover space between
// them. Editorial layouts fail when a paragraph grows by a line; this does not.
#let fit(rows, avail: 100%, weights: none, min-gap: 3.6mm) = layout(size => {
  let avail = if type(avail) == length { avail } else { size.height }
  let hs = rows.map(r => measure(r, width: size.width).height)
  let fixed = hs.sum()
  let free = avail - fixed
  let n = rows.len() - 1
  let gaps = if weights == none { (1,) * n } else { weights }
  let total = gaps.sum()
  if free < min-gap * n {
    // Tight but deterministic: collapse to the minimum gap and let it overflow a little.
    free = min-gap * n
  }
  let out = ()
  for (i, r) in rows.enumerate() {
    out.push(r)
    if i < n { out.push(v(free * gaps.at(i) / total)) }
  }
  out
})

#let week-rows(w) = {
  let ink = chapter-ink(w.chapter)
  let (d1, d2) = week-dates(w.n)
  set text(font: sans, size: size-body, fill: ink, lang: "en")
  set par(leading: 0.62em, justify: true)


  // ---- 1. Head ----------------------------------------------------------
  let rail = block({
    text(font: mono, size: size-micro, weight: 500, tracking: 0.14em, fill: ink-faint, "WEEK")
    v(1mm)
    linebreak()
    text(font: serif, size: 40pt, weight: 900, tracking: -0.04em, fill: ink, pad2(w.n))
    v(-2.4mm)
    linebreak()
    text(font: mono, size: 6.2pt, weight: 500, tracking: 0.06em, fill: ink-soft, caps(d1) + " – " + caps(d2) + " 27")
    v(4mm)
    linebreak()
    line(length: 100%, stroke: (paint: rule, thickness: heavy))
  })

  let head = block({
    text(font: mono, size: size-micro, weight: 500, tracking: 0.14em, fill: ink, caps(w.chapter-name))
    v(1.8mm)
    linebreak()
    text(font: serif, size: 24pt, weight: 700, tracking: -0.022em, fill: ink, w.title)
    v(1.6mm)
    linebreak()
    text(font: serif, size: 14pt, weight: 300, style: "italic", fill: ink-soft, w.subtitle)
    v(3.6mm)
    linebreak()
    text(font: sans, size: 9.4pt, weight: 400, fill: ink-soft, w.thesis)
  })

  let head-row = grid(
    columns: (rail-width, 1fr),
    column-gutter: gutter,
    align: top,
    align(left + top, rail),
    head,
  )

  // ---- 2. Spec strip ----------------------------------------------------
  let spec = spec-strip(
    (("Key", w.key), ("Mode", w.mode), ("Meter", w.meter), ("Tempo", w.tempo), ("Form", w.form)),
    ink: ink,
  )

  // ---- 3. Progression ---------------------------------------------------
  let prog = block({
    progression(
      w.chords,
      meter: w.meter,
      ink: ink,
      per-row: if w.chords.len() > 12 { 5 } else { 4 },
      size: if w.chords.len() > 12 { 15pt } else { 17pt },
    )
    if w.numerals != none {
      v(2.4mm)
      linebreak()
      text(font: mono, size: 6.8pt, fill: ink-soft, w.numerals)
    }
  })

  // ---- 4. Pitch field ---------------------------------------------------
  let field-row = rail-row([Pitch field], {
    pitch-field(w.chords, ink: ink, row-height: 3.15mm)
    v(2mm)
    text(
      font: sans,
      size: 6.8pt,
      fill: ink-soft,
      [
        Chromatic rungs, low to high. Filled dot: the root. Ring: third or seventh, the guide tones.
        A horizontal run is a held tone; one rung is a semitone.
      ],
    )
  })

  // ---- 5. Analysis ------------------------------------------------------
  let analysis = rail-row([How it moves], {
    for (i, m) in w.moves.enumerate() {
      move(i + 1, m.at(0), m.at(1), ink: ink)
      if i < w.moves.len() - 1 { v(2.4mm) }
    }
  })

  // ---- 6. Practice + listening -----------------------------------------
  let drill = rail-row([Practice], box(
    width: 100%,
    fill: overprint(ink, amount: 90%),
    inset: (x: 3.4mm, y: 3mm),
    {
      set par(justify: false)
      text(font: sans, size: size-small, fill: ink, w.drill)
    },
  ))

  let listen = rail-row([Listen], text(font: sans, size: size-small, fill: ink-soft, w.listen))

  // ---- Page -------------------------------------------------------------
  let acc = ()
  acc.push(head-row)
  acc.push(spec)
  acc.push(rail-row([Progression], prog))
  acc.push(field-row)
  acc.push(analysis)
  acc.push(drill)
  acc.push(listen)
  acc
}

#let week-page(w, page-number: none) = {
  let ink = chapter-ink(w.chapter)
  let (d1, d2) = week-dates(w.n)
  set page(
    width: page-width,
    height: page-height,
    margin: (top: margin-top, bottom: margin-bottom, left: margin-left, right: margin-right),
    fill: paper,
  )
  set text(font: sans, size: size-body, fill: ink, lang: "en")
  set par(leading: 0.62em, justify: true)

  // Chapter ink: a printed band on the outer edge, bled to the trim.
  place(left + top, dx: -margin-left, dy: -margin-top, box(width: 3.5mm, height: page-height, fill: overprint(ink, amount: 15%)))
  place(left + bottom, dx: -margin-left, dy: 0pt, box(width: 3.5mm, height: 26mm, fill: ink))

  // 1. Head
  let rail = block({
    text(font: mono, size: size-micro, weight: 500, tracking: 0.14em, fill: ink-faint, "WEEK")
    v(1mm)
    linebreak()
    text(font: serif, size: 40pt, weight: 900, tracking: -0.04em, fill: ink, pad2(w.n))
    v(-2.4mm)
    linebreak()
    text(font: mono, size: 6.2pt, weight: 500, tracking: 0.06em, fill: ink-soft, caps(d1) + " – " + caps(d2) + " 27")
    v(4mm)
    linebreak()
    line(length: 100%, stroke: (paint: rule, thickness: heavy))
  })
  let head = block({
    text(font: mono, size: size-micro, weight: 500, tracking: 0.14em, fill: ink, caps(w.chapter-name))
    v(1.8mm)
    linebreak()
    text(font: serif, size: 24pt, weight: 700, tracking: -0.022em, fill: ink, w.title)
    v(1.6mm)
    linebreak()
    text(font: serif, size: 14pt, weight: 300, style: "italic", fill: ink-soft, w.subtitle)
    v(3.4mm)
    linebreak()
    text(font: sans, size: 9.4pt, weight: 400, fill: ink-soft, w.thesis)
  })
  let head-row = grid(columns: (rail-width, 1fr), column-gutter: gutter, align: top, align(left + top, rail), head)

  // Space kept clear at the foot for the running line and the folio.
  let footer-room = 13mm

  // The rows below the head, parameterised by a squeeze factor. A long progression
  // (week 10 has fourteen chords, week 12 a long listening note) would otherwise spill
  // onto a second page; down to 0.7 the squeeze is invisible, so the page stays one page.
  let tail(k) = {
    v(4mm * k)
    // 2. Spec strip
    spec-strip((("Key", w.key), ("Mode", w.mode), ("Meter", w.meter), ("Tempo", w.tempo), ("Form", w.form)), ink: ink)

    v(4.6mm * k)
    // 3. Progression
    rail-row([Progression], {
      progression(
        w.chords,
        meter: w.meter,
        ink: ink,
        per-row: if w.chords.len() > 12 { 5 } else { 4 },
        size: if w.chords.len() > 12 { 15pt * k } else { 17pt * k },
      )
      if w.numerals != none {
        v(2mm * k)
        text(font: mono, size: 6.8pt, fill: ink-soft, w.numerals)
      }
    })

    v(4.8mm * k)
    // 4. Pitch field
    rail-row([Pitch field], {
      pitch-field(w.chords, ink: ink, row-height: 2.95mm * k)
      v(1.8mm * k)
      text(
        font: sans,
        size: 6.8pt,
        fill: ink-soft,
        [
          Chromatic rungs, low to high. Filled dot: the root. Ring: third or seventh, the guide tones.
          A horizontal run is a held tone; one rung is a semitone.
        ],
      )
    })

    v(4.8mm * k)
    // 5. Analysis
    rail-row([How it moves], {
      for (i, m) in w.moves.enumerate() {
        move(i + 1, m.at(0), m.at(1), ink: ink)
        if i < w.moves.len() - 1 { v(2mm * k) }
      }
    })

    v(4.2mm * k)
    // 6. Practice
    rail-row([Practice], box(
      width: 100%,
      fill: overprint(ink, amount: 90%),
      inset: (x: 3.4mm, y: 2.5mm * k),
      {
        set par(justify: false)
        text(font: sans, size: size-small, fill: ink, w.drill)
      },
    ))

    v(2.6mm * k)
    // 7. Listen
    rail-row([Listen], text(font: sans, size: size-small, fill: ink-soft, w.listen))
  }

  // Measure, shrink if needed. The fit is checked page by page: rows whose measured
  // height exceeds the room (the last row is the one that would break) are squeezed.
  layout(size => {
    let room = size.height - measure(head-row, width: size.width).height - footer-room
    let ks = (1.0, 0.96, 0.92, 0.88, 0.84, 0.80, 0.76, 0.72)
    let chosen = ks.last()
    for k in ks {
      if measure(tail(k), width: size.width).height <= room {
        chosen = k
        break
      }
    }
    // The box is exactly the text block tall, head included: a week is one page, always.
    block(width: size.width, height: size.height, {
      head-row
      tail(chosen)
    })
  })

  // Furniture
  place(bottom + left, dx: 0pt, dy: 7.5mm, text(font: mono, size: size-micro, weight: 500, tracking: 0.1em, fill: ink-faint, caps("Datum · Chords of 2027")))
  if page-number != none {
    place(bottom + right, dx: 0pt, dy: 7.5mm, text(font: serif, size: size-small, weight: 500, fill: ink-soft, str(page-number)))
  }
  place(bottom + right, dx: 0pt, dy: -8mm, align(right, box(width: 26mm, height: 0.6mm, fill: overprint(ink, amount: 35%))))
}
