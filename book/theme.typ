// The design tokens and the shapes that all pages share. web/styles.css has the same tokens.
//
// Three voices that do not agree: a mathematics textbook (STIX Two), a terminal (Commit Mono), and the animals
// that live in the chords.

#let ink = rgb("#101114")
#let soft = rgb("#6A6E78")
#let paper = white
#let hair = 0.5pt

#let margin = 11mm
#let page-width = 148mm
#let page-height = 210mm
#let width = page-width - 2 * margin

#let serif = ("STIX Two Text", "STIX Two Math", "CommitMono")
#let mono(body, size: 6.4pt, ..args) = text(
  font: ("CommitMono", "STIX Two Text"),
  size: size,
  ..args,
  body,
)

#let read-date(iso) = {
  let (year, month, day) = iso.split("-").map(int)
  datetime(year: year, month: month, day: day)
}

/// Waves from three points, drawn with the characters of a terminal. The seed moves the points.
#let field(width, height, seed) = {
  let (cell, line) = (1.32mm, 2.3mm)
  let columns = calc.ceil(width / cell)
  let rows = calc.ceil(height / line)
  let marks = (" ", " ", " ", ".", "·", ":", "+", "×", "#")
  let points = range(3).map(i => (
    columns * calc.rem(seed * (37 + 11 * i) + 53 * i, 100) / 100,
    rows * calc.rem(seed * (59 + 7 * i) + 31 * i, 100) / 100 * 1.74,
    5 + calc.rem(seed + 2 * i, 4),
  ))
  let art = range(rows)
    .map(row => range(columns)
      .map(column => {
        let sum = 0
        for (px, py, size) in points {
          sum += calc.sin(
            calc.sqrt(calc.pow(column - px, 2) + calc.pow(row * 1.74 - py, 2))
              / size,
          )
        }
        marks.at(calc.min(
          calc.floor((sum + 3) / 6 * marks.len()),
          marks.len() - 1,
        ))
      })
      .join())
    .join("\n")
  box(width: width, height: height, clip: true, {
    set par(leading: 0pt, spacing: 0pt)
    set text(top-edge: 0.7 * line, bottom-edge: -0.3 * line)
    place(text(
      font: "CommitMono",
      size: cell / 0.6,
      fill: ink.transparentize(45%),
      raw(art),
    ))
  })
}

#let line-eye(r, colour) = curve(
  stroke: (paint: colour, thickness: 0.8pt, cap: "round"),
  curve.move((0pt, 0pt)),
  curve.quad((r * 0.5, r * 0.6), (r, 0pt)),
)

/// The voices of a progression. Time goes right, pitch goes up. Black is the left hand, white is the right hand.
///
/// Each voice is an animal. One that never moves is asleep.
#let voices(chords, width, height, ground, eyes: true, limit: 4.2mm) = {
  let total = chords.map(c => c.beats).sum()
  let midi = chords.map(c => c.notes.map(n => n.midi)).flatten()
  let (low, high) = (calc.min(..midi), calc.max(..midi))
  let step = height / (high - low + 1)
  let thick = calc.min(step * 0.92, limit)
  let length = if eyes { width - 13mm } else { width }
  let x(beat) = length * beat / total
  let y(note) = (high - note) * step + (step - thick) / 2
  let slant = calc.min(length / total * 0.7, 5mm)
  let most = calc.max(..chords.map(c => c.notes.len()))
  let line = if eyes { 0.7pt } else { 0.35pt }
  box(width: width, height: height, for voice in range(most) {
    // One shape for each run of chords that have this voice in the same hand. Voices are counted from the bottom.
    let (top, bottom) = ((), ())
    let own = chords.map(c => c.notes.at(voice, default: none))
    let asleep = own.all(n => n != none and n.midi == own.first().midi)
    for (i, chord) in chords.enumerate() {
      let note = own.at(i)
      if note == none { continue }
      let next = own.at(i + 1, default: none)
      let (from, to, at) = (
        x(chord.start),
        x(chord.start + chord.beats),
        y(note.midi),
      )
      let end = if next == none { to } else { to - slant }
      // The tail starts outside the page.
      if i == 0 { from = -2mm }
      top += ((from, at), (end, at))
      bottom += ((from, at + thick), (end, at + thick))
      if next == none or next.hand != note.hand {
        if next != none {
          top.push((to, y(next.midi)))
          bottom.push((to, y(next.midi) + thick))
        }
        let dark = note.hand == "left"
        let skin = if dark { ink } else { paper }
        // The ground colour around a voice keeps the field away from it.
        place(polygon(stroke: 3pt + ground, ..top, ..bottom.rev()))
        place(polygon(
          fill: skin,
          stroke: if dark { none } else { line + ink },
          ..top,
          ..bottom.rev(),
        ))
        if eyes and i + 1 == chords.len() {
          let r = calc.max(thick * 0.72, 1.15mm)
          let (hx, hy) = (to + r * 0.55, at + thick / 2)
          place(dx: hx - r * 1.5, dy: hy - r, ellipse(
            width: r * 3,
            height: r * 2,
            fill: skin,
            stroke: if dark { none } else { line + ink },
          ))
          if not dark {
            place(dx: to - r * 1.4, dy: at + line / 2, rect(
              width: r * 1.4,
              height: thick - line,
              fill: skin,
            ))
          }
          if asleep {
            place(dx: hx + r * 0.1, dy: hy - r * 0.1, line-eye(r, if dark {
              paper
            } else {
              ink
            }))
            place(dx: hx + r * 1.9, dy: hy - r * 2.1, mono(
              size: 6pt,
              weight: 700,
            )[z])
            place(dx: hx + r * 2.6, dy: hy - r * 3.1, mono(
              size: 4.6pt,
              weight: 700,
            )[z])
          } else {
            let e = r * 0.52
            place(dx: hx + r * 0.1, dy: hy - e - r * 0.1, circle(
              radius: e,
              fill: paper,
              stroke: 0.5pt + ink,
            ))
            // Each one looks somewhere else.
            let turn = 70deg * voice + 25deg * chords.len()
            let p = e * 0.5
            place(
              dx: hx + r * 0.1 + e - p + calc.cos(turn) * p * 0.8,
              dy: hy - r * 0.1 - p + calc.sin(turn) * p * 0.8,
              circle(radius: p, fill: ink),
            )
          }
        }
        (top, bottom) = ((), ())
      }
    }
  })
}

/// A small keyboard with the notes of one chord. A key with colour is for the left hand, a dot is for the right hand.
#let keyboard(notes, low, high, width, height, accent) = {
  let black = (1, 3, 6, 8, 10)
  let keys = range(low, high + 1)
  let whites = keys.filter(k => calc.rem(k, 12) not in black)
  let w = width / whites.len()
  let line = 0.35pt + ink
  let key(midi, dx, w, h, fill) = {
    let hit = notes.find(n => n.midi == midi)
    place(dx: dx, rect(
      width: w,
      height: h,
      fill: if hit == none { fill } else { accent },
      stroke: line,
    ))
    if hit != none and hit.hand == "right" {
      let d = w * 0.62
      place(dx: dx + (w - d) / 2, dy: h - d - w * 0.25, circle(
        radius: d / 2,
        fill: ink,
      ))
    }
  }
  box(width: width, height: height, {
    for (i, midi) in whites.enumerate() { key(midi, i * w, w, height, paper) }
    for midi in keys.filter(k => calc.rem(k, 12) in black) {
      key(
        midi,
        whites.filter(k => k < midi).len() * w - w * 0.33,
        w * 0.66,
        height * 0.6,
        ink,
      )
    }
  })
}

/// The line at the foot of a page, like the status line of a terminal multiplexer.
#let status(left, right) = block(
  width: 100%,
  height: 100%,
  fill: ink,
  inset: (x: margin),
  align(horizon, {
    set text(fill: paper)
    mono(left)
    h(1fr)
    mono(right)
  }),
)

/// A name in a heading of mathematics: Axiom 1, Proof, Exercises.
#let head(body) = text(weight: 600, body + [.])

/// A window of a terminal.
#let window(name, body, fill: paper, ..args) = block(
  width: 100%,
  stroke: hair + ink,
  fill: fill,
  inset: 3mm,
  ..args,
  {
    place(top + left, dy: -3mm - 2.4pt, box(fill: fill, inset: (x: 1mm), mono(
      name,
      top-edge: "x-height",
      bottom-edge: "baseline",
    )))
    body
  },
)
