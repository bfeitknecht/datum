// The musical model. A chord is plain data: `(root: "Bb", qual: "maj7", beats: 8)`.

#let pretty(s) = s.replace("b", "♭").replace("#", "♯")

// The printed symbol of each chord quality.
#let qualities = (
  "maj7": "∆7",
  "maj7s11": "∆7♯11",
  "maj9": "∆9",
  "maj6": "6",
  "sixnine": "6/9",
  "m7": "−7",
  "m9": "−9",
  "m11": "−11",
  "m6": "−6",
  "m7b5": "ø7",
  "dim7": "°7",
  "7": "7",
  "7b9": "7♭9",
  "7b13": "7♭13",
  "7alt": "7alt",
  "7sus": "7sus",
  "7s5": "7♯5",
  "add9": "add9",
)

#let chord-sym(c) = pretty(c.root) + qualities.at(c.qual)

#let letter-to-pc = (C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11)
#let acc-to-pc = ("": 0, b: -1, "#": 1)

// The pitch class of the root of a chord.
#let pc-of(c) = {
  let root = c.root.replace("♭", "b").replace("♯", "#")
  let m = root.match(regex("^([A-G])([b#]?)$"))
  calc.rem(
    letter-to-pc.at(m.captures.at(0))
      + acc-to-pc.at(if m.captures.at(1) == none {
        ""
      } else {
        m.captures.at(1)
      }),
    12,
  )
}

