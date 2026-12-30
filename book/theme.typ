// The design tokens and the shapes that all pages share. web/styles.css has the same values.
//
// White paper, black ink, and one cold loud colour for each issue. No grey, no texture, no round corners.

#let ink = rgb("#050608")
#let paper = white
#let heavy = 1.6pt
#let hair = 0.5pt

#let margin = 10mm
#let page-width = 148mm
#let page-height = 210mm

// Archivo has three cuts here: 400 and 600 are normal, 800 is condensed, 900 is wide.
// JetBrains Mono supplies ♭ ♯ and the other signs that Archivo does not have.
#let sans = ("Archivo", "JetBrains Mono")
#let mono = "JetBrains Mono"

#let wide(size, body, ..args) = text(
  font: sans,
  weight: 900,
  size: size,
  ..args,
  body,
)
#let narrow(size, body, ..args) = text(
  font: sans,
  weight: 800,
  size: size,
  ..args,
  body,
)
#let label(body, ..args) = text(
  font: mono,
  weight: 700,
  size: 6.2pt,
  tracking: 0.3pt,
  ..args,
  upper(body),
)

#let pad2(n) = if n < 10 { "0" + str(n) } else { str(n) }

#let read-date(iso) = {
  let (year, month, day) = iso.split("-").map(int)
  datetime(year: year, month: month, day: day)
}

/// Set a headline as large as the width and the height allow.
#let fill-width(body, width, height, ..args) = context {
  set text(top-edge: "cap-height", bottom-edge: "baseline")
  let size = 100pt
  let natural = measure(wide(size, body, ..args))
  let scale = calc.min(width / natural.width, height / natural.height)
  wide(size * scale, body, ..args)
}

/// The voices of a progression: time goes right, pitch goes up. Black is the left hand, white is the right hand.
#let voices(chords, width, height, left: ink, right: paper) = {
  let total = chords.map(c => c.beats).sum()
  let midi = chords.map(c => c.notes.map(n => n.midi)).flatten()
  let (low, high) = (calc.min(..midi), calc.max(..midi))
  let step = height / (high - low + 1)
  let thick = calc.min(step * 0.92, 4.2mm)
  let x(beat) = width * beat / total
  let y(note) = (high - note) * step + (step - thick) / 2
  let slant = calc.min(width / total * 0.7, 5mm)
  let most = calc.max(..chords.map(c => c.notes.len()))
  box(width: width, height: height, for voice in range(most) {
    // One shape for each run of chords that have this voice in the same hand. Voices are counted from the bottom.
    let (top, bottom, hand) = ((), (), none)
    for (i, chord) in chords.enumerate() {
      let note = chord.notes.at(voice, default: none)
      if note == none { continue }
      let next = chords
        .at(i + 1, default: (notes: ()))
        .notes
        .at(voice, default: none)
      let (from, to, at) = (
        x(chord.start),
        x(chord.start + chord.beats),
        y(note.midi),
      )
      let end = if next == none { to } else { to - slant }
      top += ((from, at), (end, at))
      bottom += ((from, at + thick), (end, at + thick))
      if next == none or next.hand != note.hand {
        if next != none {
          top.push((to, y(next.midi)))
          bottom.push((to, y(next.midi) + thick))
        }
        place(polygon(
          fill: if note.hand == "left" { left } else { right },
          ..top,
          ..bottom.rev(),
        ))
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
