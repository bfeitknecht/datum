// datum/harmony.typ — the musical model and the diagrams.
//
// A chord is plain data:
//
//   (root: "Bb", qual: "maj7", beats: 8)
//
// Everything the book prints about a chord — symbol, tones on the pitch field, guide
// tones, function in the key — is derived from it.

#import "theme.typ": *

// ---------------------------------------------------------------------------
// Pitch

#let names-sharp = ("C", "C♯", "D", "E♭", "E", "F", "F♯", "G", "A♭", "A", "B♭", "B")
#let note-name = pc => names-sharp.at(calc.rem(pc, 12))

#let pretty = s => s.replace("b", "♭").replace("#", "♯")

#let letter-to-pc = (C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11)
#let acc-to-pc = ("": 0, b: -1, "#": 1)

// "Bb3" | "F#4" | "Eb5" -> MIDI
#let midi(s) = {
  let m = s.match(regex("^([A-G])([b#]?)(-?[0-9]+)$"))
  if m == none { panic("bad note: " + s) }
  let letter = m.captures.at(0)
  let acc = m.captures.at(1)
  let oct = int(m.captures.at(2))
  (oct + 1) * 12 + letter-to-pc.at(letter) + acc-to-pc.at(if acc == none { "" } else { acc })
}

// ---------------------------------------------------------------------------
// Qualities: semitone offsets from the root + the printed symbol + the parent scale.
#let qualities = (
  "maj7": (ivals: (0, 4, 7, 11), sym: "∆7", scale: "Ionian"),
  "maj7s11": (ivals: (0, 4, 7, 11, 6), sym: "∆7♯11", scale: "Lydian"),
  "maj9": (ivals: (0, 4, 7, 11, 2), sym: "∆9", scale: "Ionian"),
  "maj6": (ivals: (0, 4, 7, 9), sym: "6", scale: "Ionian"),
  "sixnine": (ivals: (0, 4, 7, 9, 2), sym: "6/9", scale: "Ionian"),
  "m7": (ivals: (0, 3, 7, 10), sym: "−7", scale: "Dorian"),
  "m9": (ivals: (0, 3, 7, 10, 2), sym: "−9", scale: "Dorian"),
  "m11": (ivals: (0, 3, 7, 10, 2, 5), sym: "−11", scale: "Dorian"),
  "m6": (ivals: (0, 3, 7, 9), sym: "−6", scale: "Melodic minor"),
  "m7b5": (ivals: (0, 3, 6, 10), sym: "ø7", scale: "Locrian"),
  "dim7": (ivals: (0, 3, 6, 9), sym: "°7", scale: "Diminished"),
  "7": (ivals: (0, 4, 7, 10), sym: "7", scale: "Mixolydian"),
  "7b9": (ivals: (0, 4, 7, 10, 1), sym: "7♭9", scale: "HM ♭9"),
  "7b13": (ivals: (0, 4, 7, 10, 8), sym: "7♭13", scale: "HM ♭13"),
  "7alt": (ivals: (0, 4, 10, 1, 3, 6), sym: "7alt", scale: "Mel. minor"),
  "7sus": (ivals: (0, 5, 7, 10), sym: "7sus", scale: "Mixolydian"),
  "7s5": (ivals: (0, 4, 8, 10), sym: "7♯5", scale: "Whole tone"),
  "add9": (ivals: (0, 4, 7, 14), sym: "add9", scale: "Ionian"),
)

#let chord-dict(root, qual, beats: 4) = (root: root, qual: qual, beats: beats)

#let chord-sym(c) = pretty(c.root) + qualities.at(c.qual).sym

#let chord-notes(c, oct: 3) = {
  let base = midi(c.root + str(oct))
  qualities.at(c.qual).ivals.map(i => calc.rem(base + i, 12))
}

#let scale-of(c) = qualities.at(c.qual).scale

// ---------------------------------------------------------------------------
// Diatonic scales, for the "source scale" strip under a progression.

#let scales = (
  Ionian:           (0, 2, 4, 5, 7, 9, 11),
  Dorian:           (0, 2, 3, 5, 7, 9, 10),
  Phrygian:         (0, 1, 3, 5, 7, 8, 10),
  Lydian:           (0, 2, 4, 6, 7, 9, 11),
  Mixolydian:       (0, 2, 4, 5, 7, 9, 10),
  Aeolian:          (0, 2, 3, 5, 7, 8, 10),
  Locrian:          (0, 1, 3, 5, 6, 8, 10),
  "Melodic minor":  (0, 2, 3, 5, 7, 9, 11),
  "Harmonic minor": (0, 2, 3, 5, 7, 8, 11),
  "Whole tone":     (0, 2, 4, 6, 8, 10),
  Diminished:       (0, 2, 3, 5, 6, 8, 9, 11),
  "HM ♭9":          (0, 1, 4, 5, 7, 8, 11),
  "HM ♭13":         (0, 1, 4, 5, 7, 9, 8 + 3),
)

// ---------------------------------------------------------------------------
// root pitch class of a chord, from its name
#let pc-of(c) = {
  let root = c.root.replace("♭", "b").replace("♯", "#")
  let m = root.match(regex("^([A-G])([b#]?)$"))
  calc.rem(letter-to-pc.at(m.captures.at(0)) + acc-to-pc.at(if m.captures.at(1) == none { "" } else { m.captures.at(1) }), 12)
}

// The pitch field: a 12-rung chromatic ladder, one column per chord.
//
// Each tone is plotted at its pitch class, so the eye reads the actual voice leading:
// a tone that stays put is a horizontal line, a semitone is one rung, a third is three.

#let pitch-field(
  chords,
  ink: ink,
  row-height: 3.1mm,
  label-width: 11mm,
  mode: "all",
  dots: true,
) = {
  let rows = 12
  set text(font: mono, size: 6pt)
  let headers = chords.map(c => box(
    width: 100%,
    stroke: (bottom: hair),
    inset: (y: 1.1mm, x: 1.2mm),
    align(center, text(font: mono, size: 6.6pt, weight: 700, pretty(c.root) + qualities.at(c.qual).sym)),
  ))
  let body = range(0, rows).map(down => {
    let i = rows - 1 - down
    let p = calc.rem(i, 12)
    let is-black = p in (1, 3, 6, 8, 10)
    let cells = chords.map(c => {
      let tones = chord-notes(c)
      let has = p in tones
      box(
        width: 100%,
        height: row-height,
        stroke: (bottom: 0.25pt + rule-soft),
        fill: if p == 0 { overprint(ink, amount: 92%) } else if is-black { rgb("#EDE8DC") } else { none },
        align(center + horizon, if has and dots {
          circle(
            radius: if p == pc-of(c) { 1.3mm } else { 1mm },
            fill: if p == pc-of(c) { ink } else { ink.transparentize(25%) },
          )
        }),
      )
    })
    (
      box(
        width: 100%,
        height: row-height,
        stroke: (bottom: 0.25pt + rule-soft),
        align(right + horizon, pad(right: 1.2mm, text(
          size: 5.4pt,
          fill: if is-black { ink-faint } else { ink-soft },
          note-name(p),
        ))),
      ),
      ..cells,
    )
  })
  grid(
    columns: (label-width,) + (1fr,) * chords.len(),
    row-gutter: 0pt,
    column-gutter: 0pt,
    box(),
    ..headers,
    ..body.map(r => r).flatten(),
  )
}
