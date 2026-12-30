// datum/notestrip.typ — the staff strips under the progression.
//
// Bravura (SIL OFL, vendored in assets/fonts) supplies the clefs, noteheads and
// accidentals; the staff lines, ledger lines and spacing are derived from the chord list,
// so a strip cannot disagree with the progression above it.
//
// Bravura is an engraved music font: its em is two staff spaces tall and its glyphs are
// positioned relative to the origin, which Typst places at the *bottom* of a text line
// box (the same height as any font's ascent; Bravura's is 2.012 em, though the notehead
// only occupies the middle of that box). So every glyph here is placed by its own bbox:
// origin offset = ascent, and the notehead is centred on the origin.
//
// For the notehead (glyph E0A4, 1000-unit em, bbox y −125..+125): a notehead sits on its
// staff position when its *box top* is at `y + 0.251 * size` below the position, i.e.
// place it at dy = y - 2.012 * size, with the box height being `size * 2.012`.

#import "theme.typ": *
#import "harmony.typ": *

#let music-font = "Bravura"

// SMuFL codepoints.
#let g-clef = "\u{E050}"
#let f-clef = "\u{E062}"
#let note-black = "\u{E0A4}"
#let sharp = "\u{E262}"
#let flat = "\u{E260}"
#let natural = "\u{E261}"

// Where Typst puts the origin of a Bravura glyph inside its line box: measured against a
// rendered PDF, the origin sits 0.474 em below the box top (for this font Typst's line
// box is only ~0.475 em tall, with the origin at its foot; the glyphs overflow it, which
// is fine under `place`). Both the notehead (centred on the origin) and the clef (origin
// on its own line) confirmed the same ratio.
#let origin-ratio = 0.474
#let origin-dy(y, size) = y - origin-ratio * size

#let letter-index = (C: 0, D: 1, E: 2, F: 3, G: 4, A: 5, B: 6)

// Diatonic steps above the bottom staff line: treble bottom line is E4, bass is G2.
#let staff-pos(letter, oct, clef: "treble") = {
  let (bl, bo) = if clef == "treble" { ("E", 4) } else { ("G", 2) }
  (letter-index.at(letter) + 7 * oct) - (letter-index.at(bl) + 7 * bo)
}

// Spell a pitch class on the sharp or flat side.
//   pc: 0–11, octave: the octave the pitch sounds in (middle C = C4)
#let spell(pc, octave: 4, flats: false) = {
  let p = calc.rem(pc, 12)
  let table = if flats {
    (
      (0, "C", 0),
      (1, "D", -1),
      (2, "D", 0),
      (3, "E", -1),
      (4, "E", 0),
      (5, "F", 0),
      (6, "G", -1),
      (7, "G", 0),
      (8, "A", -1),
      (9, "A", 0),
      (10, "B", -1),
      (11, "B", 0),
    )
  } else {
    (
      (0, "C", 0),
      (1, "C", 1),
      (2, "D", 0),
      (3, "D", 1),
      (4, "E", 0),
      (5, "F", 0),
      (6, "F", 1),
      (7, "G", 0),
      (8, "G", 1),
      (9, "A", 0),
      (10, "A", 1),
      (11, "B", 0),
    )
  }
  let (_, letter, acc) = table.at(p)
  if acc > 0 and letter == "B" {
    (letter, octave + 1, acc)
  } else {
    (letter, octave, acc)
  }
}

// The keys that are written on the flat side.
#let key-flats(key) = {
  let k = key.split(" ").at(0).replace("♭", "b").replace("♯", "#")
  k in ("F", "Bb", "Eb", "Ab", "Db", "Gb")
}

// ---------------------------------------------------------------------------
// One staff, one voice.
//
//   notes: ((letter: "C", oct: 4, acc: 0), ...)   or ((pos: 4, acc: 0), ...)
//   ss:    one staff space (the gap between two lines)
#let staff(
  notes,
  clef: "treble",
  ink: ink,
  ss: 1.42mm,
  width: 100%,
  clef-gap: 11mm,
  trailing: 4mm,
) = {
  let ps = notes.map(n => if type(n) == dictionary and "letter" in n {
    staff-pos(n.letter, n.oct, clef: clef)
  } else if type(n) == dictionary {
    n.pos
  } else {
    n
  })
  let accs = notes.map(n => if type(n) == dictionary and "acc" in n {
    n.acc
  } else {
    0
  })
  let lo-p = calc.min(..(ps + (0,)))
  let hi-p = calc.max(..(ps + (8,)))
  // Vertical extent, in staff steps beyond the staff itself. The clef overhangs the staff
  // in both directions: treble 4.39 ss up and 2.63 ss down from the G line; bass 1.05 ss
  // up and 2.54 ss down from the F line.
  let (clef-up, clef-down) = if clef == "treble" {
    (2.39, 4.63)
  } else {
    (-3.0, 4.54)
  }
  let above = calc.max(0.0, hi-p - 8, clef-up * 2) * 0.5 * ss + 0.45 * ss
  let below = calc.max(0.0, -lo-p, clef-down * 2) * 0.5 * ss + 0.45 * ss
  let staff-h = 4 * ss
  let total-h = staff-h + above + below
  let y-bottom = above + staff-h // y of the bottom line, from the top of the box
  let size = 4 * ss // em: 4 staff spaces to the em

  let n = ps.len()
  let x0 = clef-gap
  let x1 = width - trailing

  block(width: width, height: total-h, {
    // The five lines.
    for i in range(0, 5) {
      let y = y-bottom - i * ss
      place(left + top, dx: 0pt, dy: y - 0.16pt, box(
        width: 100%,
        height: 0.32pt,
        fill: ink-soft.transparentize(55%),
      ))
    }

    // Clef, its origin on its own line.
    let clef-line = if clef == "treble" { 2 } else { 6 }
    let cy = y-bottom - clef-line * ss
    place(left + top, dx: 0.7mm, dy: origin-dy(cy, size), text(
      font: music-font,
      size: size,
      fill: ink,
      if clef == "treble" { g-clef } else { f-clef },
    ))

    for (i, p) in ps.enumerate() {
      let frac = if n <= 1 { 0.0 } else { i / (n - 1) }
      let x = x0 + (x1 - x0) * frac
      let y = y-bottom - p * 0.5 * ss // one diatonic step is half a space

      // Ledger lines: one for each staff line the note sits beyond.
      if p < 0 {
        let k = calc.quo(-p + 1, 2)
        for j in range(1, k + 1) {
          let ly = y-bottom + j * ss
          place(left + top, dx: x - 1.9 * ss, dy: ly - 0.16pt, box(
            width: 3.8 * ss,
            height: 0.32pt,
            fill: ink-soft.transparentize(35%),
          ))
        }
      }
      if p > 8 {
        let k = calc.quo(p - 8 + 1, 2)
        for j in range(1, k + 1) {
          let ly = y-bottom - (4 + j) * ss
          place(left + top, dx: x - 1.9 * ss, dy: ly - 0.16pt, box(
            width: 3.8 * ss,
            height: 0.32pt,
            fill: ink-soft.transparentize(35%),
          ))
        }
      }

      // Notehead: 1.18 ss wide, centred on its line or space.
      place(left + top, dx: x - 0.59 * ss, dy: origin-dy(y, size), text(
        font: music-font,
        size: size,
        fill: ink,
        note-black,
      ))

      // Accidental, tucked to the left of the notehead.
      let acc = accs.at(i)
      if acc != 0 {
        let char = if acc > 0 { sharp } else { flat }
        place(
          left + top,
          dx: x - 0.59 * ss - 1.15 * ss,
          dy: origin-dy(y, size),
          text(font: music-font, size: size, fill: ink, char),
        )
      }
    }
  })
}

// ---------------------------------------------------------------------------
// From a week to note strips.
//
// The strip is a real musical statement of the week: two staves, bass and treble, each
// carrying the root of every chord in the progression at its written pitch. (The choice
// of register is fixed: roots in octave 3 for the bass, the same roots an octave up for
// the treble, so the same pitch class is told twice at the octave — the reading a player
// needs when learning a form.) Chord rows longer than eight are cut to eight evenly
// spaced positions, which is the most that stays legible across 132 mm.

#let root-at(c, octave, flats: false) = {
  let pc = pc-of(c)
  let (letter, oct, acc) = spell(pc, octave: octave, flats: flats)
  (letter: letter, oct: oct, acc: acc)
}

#let strip-notes(chords, octave: 4, flats: false, limit: 10) = {
  let cs = if chords.len() > limit {
    // keep the first, last and evenly spaced interior chords
    range(0, limit).map(i => chords.at(calc.quo(
      i * (chords.len() - 1),
      limit - 1,
    )))
  } else {
    chords
  }
  cs.map(c => root-at(c, octave, flats: flats))
}

// Two staves for a week's progression, treble over bass.
#let week-staffs(w, ink: ink, flats: none, ss: 1.34mm) = {
  let fl = if flats == none { key-flats(w.key) } else { flats }
  let treble = strip-notes(w.chords, octave: 4, flats: fl)
  let bass = strip-notes(w.chords, octave: 3, flats: fl)
  {
    staff(treble, clef: "treble", ink: ink, ss: ss)
    v(1.0mm)
    staff(bass, clef: "bass", ink: ink, ss: ss)
  }
}
