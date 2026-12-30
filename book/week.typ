// datum/week.typ — one week of the almanac: a single A4 portrait page.
//
//   ┌──┬────────┬──────────────────────────────────────────┐
//   │  │ W07    │  title · deck · thesis                   │
//   │in│ Feb    │  progression strip                       │
//   │k │ key    │  notes · circle · analysis                │
//   │  │ meter  │  analysis · drill · listening            │
//   └──┴────────┴──────────────────────────────────────────┘
//
// Everything is data: `weeks.typ` holds 52 records, this file turns one into a page.

#import "theme.typ": *
#import "harmony.typ": *
#import "notestrip.typ": key-flats, week-staffs
#import "weekcircle.typ": week-circle
#import "listen-links.typ": listen-links
#import "@preview/tiaoma:0.3.0": qrcode

#let chapter-ink(ch) = inks.at(calc.rem(ch - 1, inks.len()))

// Mon 4 Jan 2027 is the Monday of ISO week 1.
#let week-days(n) = {
  let monday = (
    datetime(year: 2027, month: 1, day: 4) + duration(days: 7 * (n - 1))
  )
  range(0, 7).map(i => monday + duration(days: i))
}

// "04.01.2027-10.01.2027": Monday and Sunday of the week, each DD.MM.YYYY.
#let week-dates(n) = {
  let days = week-days(n)
  let f(d) = pad2(d.day()) + "." + pad2(d.month()) + "." + str(d.year())
  (f(days.at(0)), f(days.at(6)))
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
  text(
    font: mono,
    size: size-micro,
    weight: 500,
    tracking: 0.14em,
    fill: k-ink,
    caps(k),
  ),
  text(font: sans, size: v-size, weight: 500, fill: ink, val),
)

// The spec strip: key, mode, meter, tempo, form across the text block.
#let spec-strip(items, ink: ink) = {
  let cells = items.map(((k, v)) => kv(k, v, ink: ink, v-size: 8.2pt))
  grid(columns: (1fr,) * items.len(), stroke: (
      top: heavy,
    ), row-gutter: 0pt, ..cells.map(c => box(
      inset: (top: 2.4mm, bottom: 1.5mm, x: 0pt),
      width: 100%,
      c,
    )))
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
#let sym(c, ink: ink, size: 17pt) = text(
  font: serif,
  size: size,
  weight: 600,
  tracking: -0.01em,
  fill: ink,
  chord-sym(c),
)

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
    grid(columns: bar.map(((chord, beats)) => (
        1fr * beats
      )), column-gutter: 0pt, ..inner),
  )
}

// The progression, four bars to a line.
// Long progressions take more bars to the line rather than shrinking the type: a week
// with fourteen chords reads as four rows of four, a week with twenty-six as four rows of
// seven, and both stay at a legible size.
#let prog-per-row(n) = if n > 20 {
  7
} else if n > 16 {
  6
} else if n > 12 {
  5
} else if n > 8 {
  4
} else {
  4
}
#let prog-size(n) = if n > 16 { 14pt } else if n > 12 { 15pt } else { 17pt }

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
  grid(columns: (1fr,)
      * per-row, column-gutter: 2.6mm, row-gutter: 3.4mm, ..cells)
}

// One numbered analysis point.
#let move(n, head, body, ink: ink) = grid(
  columns: (5.5mm, 1fr),
  column-gutter: 2mm,
  align(left + top, text(
    font: mono,
    size: 7pt,
    weight: 700,
    fill: ink,
    pad2(n),
  )),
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
    place(left + top, dx: 0pt, dy: 0.2mm, box(
      width: rail-width,
      spaced-label(label),
    ))
  }
  pad(left: rail-width + gutter, body)
})

// Fit a head and a tail into the text block, then share the slack between the tail's gaps.
// The tail is measured once per candidate squeeze (at most eight times, and usually once);
// the leftover is handed out arithmetically, since `v(x)` adds exactly x. Measuring the
// stack repeatedly is the one expensive thing in this file — a bisection here once took
// five minutes for one book.
#let fit-page(
  head,
  tail,
  room-clear: 13mm,
  gaps: 6,
  band: none,
  band-min: 11mm,
  band-gap: 5mm,
  band-max: 24mm,
) = layout(size => {
  let head-h = measure(head, width: size.width).height
  // Layout once with the smallest useful diary strip, so a dense week is fitted against a
  // strip that is guaranteed to fit; any room left over then makes the strip taller.
  let room = size.height - head-h - room-clear - band-gap - band-min

  let ks = (
    1.0,
    0.96,
    0.92,
    0.88,
    0.84,
    0.80,
    0.76,
    0.72,
    0.68,
    0.64,
    0.60,
    0.56,
    0.52,
    0.48,
    0.44,
    0.40,
    0.36,
    0.32,
    0.28,
    0.24,
    0.20,
  )
  let chosen = ks.last()
  for k in ks {
    if measure(tail(k), width: size.width).height <= room {
      chosen = k
      break
    }
  }

  let need = measure(tail(chosen), width: size.width).height
  let slack = calc.max(0pt, room - need)
  let band-h = calc.min(band-max, band-min + slack)
  // Whatever is still spare after the taller strip goes into the six gaps. A short week
  // should look spare, not stretched.
  let extra = calc.min(calc.max(0pt, slack - (band-h - band-min)), 84mm) / gaps

  block(width: size.width, height: size.height, {
    head
    if band != none {
      v(band-gap)
      band(band-h)
    }
    tail(chosen, extra: extra)
  })
})

// The calendar band: the week as a diary, Monday to Sunday across the full measure. Each
// column carries its day and date at the top and blank space below to write into; the
// hairlines are printed light on purpose, so your pen dominates the page.
#let calendar(w, ink: ink, height: 18mm) = {
  let days = week-days(w.n)
  let labels = ("MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN")
  block(width: 100%, {
    set text(font: mono, size: 5.8pt, weight: 500, tracking: 0.04em)
    grid(
      columns: (1fr,) * 7,
      rows: (auto, height),
      stroke: (left: hair + rule-soft),
      ..days
        .enumerate()
        .map(((i, d)) => align(left + bottom, pad(left: 1.4mm, bottom: 1.2mm, {
          text(fill: ink-faint, labels.at(i))
          h(1mm)
          text(fill: ink-soft, str(d.day()))
        }))),
      ..range(0, 7).map(_ => box(width: 100%, height: 100%)),
    )
    line(length: 100%, stroke: (paint: rule-soft, thickness: hair))
  })
}

// The QR code for a week's record: the lab86 link page (every service) for the first
// recording in the listen line. Week 52 points at lab86 itself.
#let listen-qr(w, ink: ink) = {
  let url = listen-links.at(str(w.n), default: listen-url)
  block({
    box(
      stroke: (paint: rule-soft, thickness: 0.5pt),
      inset: 1.1mm,
      qrcode(url, width: 12.4mm, options: (
        option-1: 2,
        fg-color: ink,
        bg-color: paper,
      )),
    )
    v(1.1mm)
    linebreak()
    text(
      font: mono,
      size: 4.9pt,
      weight: 500,
      tracking: 0.06em,
      fill: ink-faint,
      align(center, [SCAN THE RECORD]),
    )
  })
}

#let week-page(w, page-number: none) = {
  let ink = chapter-ink(w.chapter)
  let (d1, d2) = week-dates(w.n)
  set page(
    width: page-width,
    height: page-height,
    margin: (
      top: margin-top,
      bottom: margin-bottom,
      left: margin-left,
      right: margin-right,
    ),
    fill: paper,
  )
  set text(font: sans, size: size-body, fill: ink, lang: "en")
  set par(leading: 0.62em, justify: true)

  // Chapter ink: a printed band on the outer edge, bled to the trim.
  place(left + top, dx: -margin-left, dy: -margin-top, box(
    width: 3.5mm,
    height: page-height,
    fill: overprint(ink, amount: 15%),
  ))
  place(left + bottom, dx: -margin-left, dy: 0pt, box(
    width: 3.5mm,
    height: 26mm,
    fill: ink,
  ))

  // 1. Head. The rail carries the week number, the dates and — below the rule — the
  //    calendar: one cell per day, ruled, for writing on.
  let rail = block({
    text(
      font: mono,
      size: size-micro,
      weight: 500,
      tracking: 0.14em,
      fill: ink-faint,
      "WEEK",
    )
    v(1mm)
    linebreak()
    text(
      font: serif,
      size: 30pt,
      weight: 900,
      tracking: -0.04em,
      fill: ink,
      "W" + pad2(w.n),
    )
    v(-2.4mm)
    linebreak()
    text(
      font: mono,
      size: 5.6pt,
      weight: 500,
      tracking: 0.04em,
      fill: ink-soft,
      d1 + "-" + d2,
    )
    v(4mm)
    linebreak()
    line(length: 100%, stroke: (paint: rule, thickness: heavy))
  })
  let head = block({
    text(
      font: mono,
      size: size-micro,
      weight: 500,
      tracking: 0.14em,
      fill: ink,
      caps(w.chapter-name),
    )
    v(1.8mm)
    linebreak()
    text(
      font: serif,
      size: 24pt,
      weight: 700,
      tracking: -0.022em,
      fill: ink,
      w.title,
    )
    v(1.6mm)
    linebreak()
    text(
      font: serif,
      size: 14pt,
      weight: 300,
      style: "italic",
      fill: ink-soft,
      w.subtitle,
    )
    v(3.4mm)
    linebreak()
    text(font: sans, size: 9.4pt, weight: 400, fill: ink-soft, w.thesis)
  })
  let head-row = grid(
    columns: (rail-width, 1fr),
    column-gutter: gutter,
    align: top,
    align(left + top, rail), head,
  )

  // Space kept clear at the foot for the running line and the folio.
  let footer-room = 13mm

  // The rows below the head, parameterised by a squeeze factor. A long progression
  // (week 10 has fourteen chords, week 12 a long listening note) would otherwise spill
  // onto a second page; down to 0.7 the squeeze is invisible, so the page stays one page.
  let tail(k, extra: 0pt) = {
    let g = k
    v(4mm * g + extra)
    // 2. Spec strip
    spec-strip(
      (
        ("Key", w.key),
        ("Mode", w.mode),
        ("Meter", w.meter),
        ("Tempo", w.tempo),
        ("Form", w.form),
      ),
      ink: ink,
    )

    v(4.6mm * g + extra)
    // 3. Progression
    rail-row([Progression], {
      progression(
        w.chords,
        meter: w.meter,
        ink: ink,
        per-row: prog-per-row(w.chords.len()),
        size: prog-size(w.chords.len()) * calc.max(g, 0.68),
      )
      if w.numerals != none {
        v(2mm * g)
        text(font: mono, size: 6.8pt, fill: ink-soft, w.numerals)
      }
    })

    v(4.8mm * g + extra)
    // 4. Notes on the staff
    rail-row([Notes], week-staffs(w, ink: ink, ss: calc.max(
      0.62mm,
      1.34mm * g,
    )))

    v(4.8mm * g + extra)
    // 5. The week on the circle of fifths
    rail-row([The circle], week-circle(
      w,
      ink: ink,
      size: 25mm * calc.max(g, 0.86),
    ))

    v(4.4mm * g + extra)
    // 6. Analysis
    rail-row([How it moves], {
      for (i, m) in w.moves.enumerate() {
        move(i + 1, m.at(0), m.at(1), ink: ink)
        if i < w.moves.len() - 1 { v(2mm * g + extra * 0.5) }
      }
    })

    v(4.2mm * g + extra)
    // 7. Practice
    rail-row([Practice], box(
      width: 100%,
      fill: overprint(ink, amount: 90%),
      inset: (x: 3.4mm, y: 2.5mm * k),
      {
        set par(justify: false)
        text(font: sans, size: size-small, fill: ink, w.drill)
      },
    ))

    v(2.6mm * g + extra)
    // 8. Listen, with the record's QR code: the lab86 link page for the first recording
    //    named this week, printed so the page can be scanned straight from paper.
    rail-row([Listen], grid(
      columns: (1fr, auto),
      column-gutter: 4mm,
      align: top,
      text(font: sans, size: size-small, fill: ink-soft, w.listen),
      listen-qr(w, ink: ink),
    ))
  }

  // The head is the title block; the diary strip under it is the one part of the page that
  // is the owner's rather than the author's, and it takes its height from the slack the
  // editorial page leaves behind.
  fit-page(
    head-row,
    tail,
    room-clear: footer-room,
    gaps: 6,
    band: h => calendar(w, ink: ink, height: h),
  )

  // Furniture
  place(bottom + left, dx: 0pt, dy: 7.5mm, text(
    font: mono,
    size: size-micro,
    weight: 500,
    tracking: 0.1em,
    fill: ink-faint,
    caps("Datum · 2027"),
  ))
  // The listen link, in the foot: the only live link on the page, and it goes in the
  // margin so a long week cannot collide with it.
  place(bottom + left, dx: 52mm, dy: 7.5mm, link(listen-url, text(
    font: mono,
    size: size-micro,
    weight: 500,
    tracking: 0.08em,
    fill: ink-soft,
    caps("Hear these · " + listen-host),
  )))
  if page-number != none {
    place(bottom + right, dx: 0pt, dy: 7.5mm, text(
      font: serif,
      size: size-small,
      weight: 500,
      fill: ink-soft,
      str(page-number),
    ))
  }
  // A small ink square in the bottom margin, beside the folio: the chapter colour, carried
  // to the foot. It sits in the margin, not on the text block, so long weeks cannot run
  // into it.
  place(bottom + right, dx: -14mm, dy: 7.2mm, box(
    width: 2.6mm,
    height: 2.6mm,
    fill: ink,
  ))
}
