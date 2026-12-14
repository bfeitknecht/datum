// datum/harmony.typ — the musical model and the diagrams.
//
// A chord is plain data:
//
//   (root: "Bb", qual: "maj7", beats: 8)
//
// Everything the book prints about a chord — symbol, scale, pitch class — is derived from it.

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

