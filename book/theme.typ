// The design tokens and the shapes that all pages share. web/styles.css has the same tokens.
//
// Each week is a poster of its own voice leading. One typeface, two weights, flat colour, four columns.

#let ink = rgb("#111111")
#let paper = white

#let margin = 10mm
#let gutter = 4mm
#let page-width = 148mm
#let page-height = 210mm
#let width = page-width - 2 * margin
#let column = (width - 3 * gutter) / 4

#let sans = ("Instrument Sans", "Datum Signs")
#let display(size, body) = {
  set par(leading: 0.12em)
  text(
    size: size,
    weight: 600,
    tracking: -0.035em,
    top-edge: "cap-height",
    bottom-edge: -0.18em,
    body,
  )
}
#let small(body) = text(size: 7.6pt, body)
#let bold(body) = text(weight: 600, body)

/// Four columns, the same on every page.
#let columns-4(..cells) = grid(
  columns: (1fr,) * 4,
  column-gutter: gutter,
  ..cells,
)

#let read-date(iso) = {
  let (year, month, day) = iso.split("-").map(int)
  datetime(year: year, month: month, day: day)
}

/// The voices of a progression. Time goes right, pitch goes up. The left hand is black, the right hand has its colour.
///
/// A voice moves at 45 degrees when there is room.
#let voices(chords, width, height, issue, weight: 0.68, limit: 9mm) = {
  let total = chords.map(c => c.beats).sum()
  let midi = chords.map(c => c.notes.map(n => n.midi)).flatten()
  let (low, high) = (calc.min(..midi), calc.max(..midi))
  // The two closest voices decide how thick the lines can be.
  let near = calc.min(
    // A thicker line loses its small steps.
    1.9,
    ..chords
      .map(c => c.notes.windows(2).map(((a, b)) => b.midi - a.midi))
      .flatten(),
  )
  let thick = calc.min(height / (high - low + near) * near * weight, limit)
  // The outer voices touch the edges of the box.
  let step = (height - thick) / calc.max(high - low, 1)
  let x(beat) = width * beat / total
  let y(note) = (high - note.midi) * step + thick / 2
  let most = calc.max(..chords.map(c => c.notes.len()))
  box(width: width, height: height, for voice in range(most) {
    let own = chords.map(c => c.notes.at(voice, default: none))
    let points = ()
    for (i, chord) in chords.enumerate() {
      let note = own.at(i)
      if note == none { continue }
      let next = own.at(i + 1, default: none)
      let to = x(chord.start + chord.beats)
      points.push((x(chord.start), y(note)))
      if next != none {
        let rise = calc.abs(next.midi - note.midi) * step
        points.push((
          to - calc.min(rise, (to - x(chord.start)) * 0.7),
          y(note),
        ))
      }
      if next == none or next.hand != note.hand {
        points.push((to, y(if next == none { note } else { next })))
        let line(paint, thickness) = place(curve(
          stroke: (
            paint: paint,
            thickness: thickness,
            join: "miter",
            miter-limit: 8,
          ),
          curve.move(points.first()),
          ..points.slice(1).map(p => curve.line(p)),
        ))
        // A line of the ground colour keeps two close voices apart.
        line(rgb(issue.ground), thick + calc.min(step * near * 0.24, 2mm))
        line(if note.hand == "left" { ink } else { rgb(issue.right) }, thick)
        points = ()
      }
    }
  })
}

/// A small keyboard with the notes of one chord. The left hand has the ground colour, the right hand its own colour.
#let keyboard(notes, low, high, width, height, issue) = {
  let black = (1, 3, 6, 8, 10)
  let keys = range(low, high + 1)
  let whites = keys.filter(k => calc.rem(k, 12) not in black)
  let w = width / whites.len()
  let key(midi, dx, w, h, fill) = {
    let hit = notes.find(n => n.midi == midi)
    place(dx: dx, rect(
      width: w,
      height: h,
      fill: if hit == none {
        fill
      } else if hit.hand == "left" {
        rgb(issue.ground)
      } else {
        rgb(issue.right)
      },
      stroke: 0.4pt + ink,
    ))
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

/// Twelve circles with a name in each. The filled one is where you start.
#let circles(names, home, issue) = grid(
  columns: (1fr,) * names.len(),
  ..names.map(name => circle(
    radius: 4mm,
    stroke: 0.5pt + ink,
    fill: if name == home { rgb(issue.ground) },
    inset: 0pt,
    align(center + horizon, small(name)),
  )),
)
