// The design tokens and the shapes that the book and the web edition share.
//
// Each week is a poster. The number of the week is a big shape, and the voices of the hands go across it.
// One typeface, STIX Two. Its thick and thin strokes are the same idea as the thick and thin parts of a voice.

#let ink = rgb("#111111")
#let paper = white

#let margin = 10mm
#let gutter = 4mm
#let page-width = 148mm
#let page-height = 210mm
#let width = page-width - 2 * margin
#let column = (width - 3 * gutter) / 4

#let serif = ("STIX Two Text", "STIX Two Math")
#let small(body) = text(size: 8.4pt, body)

#let display(size, body) = {
  set par(leading: 0.16em)
  text(
    size: size,
    tracking: -0.022em,
    top-edge: "cap-height",
    bottom-edge: -0.2em,
    body,
  )
}

/// Four columns, the same on every page.
#let columns-4(..cells) = grid(
  columns: (1fr,) * 4,
  column-gutter: gutter,
  ..cells,
)

#let issues = toml("issues.toml").issue
#let palettes = (
  toml("issues.toml")
    .palette
    .map(p => (
      ground: rgb(p.ground),
      shape: rgb(p.shape),
    ))
)
#let weeks = json("/build/weeks.json").map(w => (
  w
    + (
      issue: calc.quo(w.n - 1, 13) + 1,
      palette: palettes.at(calc.rem(w.n - 1, palettes.len())),
    )
))

#let read-date(iso) = {
  let (year, month, day) = iso.split("-").map(int)
  datetime(year: year, month: month, day: day)
}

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

/// The voices of a progression. Time goes right, pitch goes up. Black is the left hand, white is the right hand.
///
/// A voice is as thick as a broad pen where it stays, and thin where it jumps.
#let voices(chords, width, height, limit: 9mm) = {
  let total = chords.map(c => c.beats).sum()
  let midi = chords.map(c => c.notes.map(n => n.midi)).flatten()
  let (low, high) = (calc.min(..midi), calc.max(..midi))
  // The two closest voices decide how thick the pen can be.
  let near = calc.min(
    1.9,
    ..chords
      .map(c => c.notes.windows(2).map(((a, b)) => b.midi - a.midi))
      .flatten(),
  )
  let pen = calc.min(height / (high - low + near) * near * 0.76, limit)
  let step = (height - pen) / calc.max(high - low, 1)
  let x(beat) = width * beat / total
  let y(note) = (high - note.midi) * step
  let most = calc.max(..chords.map(c => c.notes.len()))
  box(width: width, height: height, for voice in range(most) {
    let own = chords.map(c => c.notes.at(voice, default: none))
    let points = ()
    for (i, chord) in chords.enumerate() {
      let note = own.at(i)
      if note == none { continue }
      let next = own.at(i + 1, default: none)
      let (from, to) = (x(chord.start), x(chord.start + chord.beats))
      let turn = calc.min((to - from) * 0.4, width * 0.035)
      points += (
        (from, y(note)),
        (if next == none { to } else { to - turn }, y(note)),
      )
      if next == none or next.hand != note.hand {
        if next != none { points.push((to, y(next))) }
        place(polygon(
          fill: if note.hand == "left" { ink } else { paper },
          ..points,
          ..points.rev().map(((px, py)) => (px, py + pen)),
        ))
        points = ()
      }
    }
  })
}

/// A number as a big shape. It stands on the lower edge and it can go over the sides.
#let numeral(n, width, height, colour) = {
  // The web edition has no font of its own here, so the font is explicit.
  let glyphs(size) = text(
    font: serif,
    size: size,
    weight: 700,
    tracking: -0.06em,
    top-edge: "cap-height",
    bottom-edge: "baseline",
    fill: colour,
    str(n),
  )
  context {
    let natural = measure(glyphs(100pt))
    let wide = if n < 10 { 0.86 } else { 1.06 }
    let scale = calc.min(
      width * wide / natural.width,
      height * 1.04 / natural.height,
    )
    let size = measure(glyphs(100pt * scale))
    // Each number stands somewhere else.
    let free = width - size.width
    let part = (0.5, 0.86, 0.3, 0.7, 0.14).at(calc.rem(n, 5))
    place(
      dx: free * part,
      dy: height - size.height * 0.97,
      glyphs(100pt * scale),
    )
  }
}

/// The poster of a week without its title. `top` is the space above the voices.
#let poster(week, width, height, top: 0pt, bottom: margin) = box(
  width: width,
  height: height,
  fill: week.palette.ground,
  clip: true,
  {
    numeral(week.n, width, height, week.palette.shape)
    place(dy: top, voices(week.chords, width, height - top - bottom))
  },
)

/// Each different voicing of the week, in order.
#let voicings(week) = {
  let seen = ()
  let out = ()
  for chord in week.chords {
    let key = (chord.symbol, chord.notes)
    if key not in seen {
      seen.push(key)
      out.push(chord)
    }
  }
  out
}

#let note-names(chord) = (
  chord
    .notes
    .map(n => n.name.replace("b", "♭").replace("#", "♯").trim(regex("\d")))
    .join(" ")
)

/// A small keyboard with the notes of one chord. A black dot is the left hand, a white dot is the right hand.
///
/// All keyboards of a week have the same keys, from C or F to B or E.
#let keyboard(week, chord, width, height) = {
  let black = (1, 3, 6, 8, 10)
  let midi = week.chords.map(c => c.notes.map(n => n.midi)).flatten()
  let low = calc.min(..midi)
  while calc.rem(low, 12) not in (0, 5) { low -= 1 }
  let high = calc.max(..midi)
  while calc.rem(high, 12) not in (4, 11) { high += 1 }
  let keys = range(low, high + 1)
  let whites = keys.filter(k => calc.rem(k, 12) not in black)
  let line = 0.4pt
  let w = (width - line) / whites.len()
  let key(midi, dx, w, h, fill) = {
    let hit = chord.notes.find(n => n.midi == midi)
    place(dx: dx + line / 2, dy: line / 2, rect(
      width: w,
      height: h,
      fill: if hit == none { fill } else { week.palette.shape },
      stroke: line + ink,
    ))
    if hit != none {
      let r = w * 0.31
      place(dx: dx + line / 2 + w / 2 - r, dy: h - w * 0.35 - 2 * r, circle(
        radius: r,
        fill: if hit.hand == "left" { ink } else { paper },
      ))
    }
  }
  box(width: width, height: height, {
    let h = height - line
    for (i, midi) in whites.enumerate() { key(midi, i * w, w, h, paper) }
    for midi in keys.filter(k => calc.rem(k, 12) in black) {
      key(
        midi,
        whites.filter(k => k < midi).len() * w - w * 0.35,
        w * 0.7,
        h * 0.6,
        ink,
      )
    }
  })
}
