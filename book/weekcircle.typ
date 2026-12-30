// datum/weekcircle.typ — the week's progression on the circle of fifths.
//
// The circle is the map the book already uses: twelve keys, one step clockwise is a fifth
// up. A week's chord roots are plotted on it and the progression is drawn through them
// in order: each move is an arc inside the ring, clockwise for a fifth up, anticlockwise
// for a fourth up. What the prose says, the circle shows: a ii–V–I falls two steps
// anticlockwise; a Coltrane cycle jumps in thirds; the blues barely moves.

#import "theme.typ": *
#import "harmony.typ": *

// Twelve keys in circle order: C, G, D, A, E, B, G♭, D♭, A♭, E♭, B♭, F.
#let circle-names = (
  "C",
  "G",
  "D",
  "A",
  "E",
  "B",
  "G♭",
  "D♭",
  "A♭",
  "E♭",
  "B♭",
  "F",
)

// Position of a pitch class on the circle: C is 0, each fifth is one step clockwise.
#let circle-pos(pc) = calc.rem(pc * 7, 12)

// Signed distance in circle steps, -6..5 (+1 = one fifth up, clockwise).
#let circle-step(a, b) = calc.rem(b - a + 6, 12) - 6

// The ordinary musical name of the interval from one root to the next.
#let interval-name(pc1, pc2) = (
  "the same root",
  "up a semitone",
  "up a whole tone",
  "up a minor third",
  "up a major third",
  "up a fourth",
  "a tritone",
  "up a fifth",
  "down a major third",
  "down a minor third",
  "down a whole tone",
  "down a semitone",
).at(calc.rem(pc2 - pc1, 12))

// The distinct root motions in a progression, most common first.
#let distinct-steps(chords) = {
  let pcs = chords.map(c => pc-of(c))
  let counts = (:)
  let order = ()
  for i in range(0, pcs.len() - 1) {
    let d = circle-step(circle-pos(pcs.at(i)), circle-pos(pcs.at(i + 1)))
    if d == 0 { continue }
    if d not in order { order.push(d) }
    counts.insert(str(d), counts.at(str(d), default: 0) + 1)
  }
  let rows = order.map(d => {
    let i = range(0, pcs.len() - 1).find(j => (
      circle-step(circle-pos(pcs.at(j)), circle-pos(pcs.at(j + 1))) == d
    ))
    (d: d, n: counts.at(str(d)), i: i, from: pcs.at(i), to: pcs.at(i + 1))
  })
  // most frequent first, then in order of first appearance
  rows.sorted(key: r => (-r.n, r.i))
}

#let motion-summary(chords) = {
  let rows = distinct-steps(chords)
  if rows.len() == 0 { return [One root on the page: no motion.] }
  let clause(r) = {
    let times = if r.n == 1 {
      ""
    } else if r.n == 2 {
      " ×2"
    } else {
      " ×" + str(r.n)
    }
    interval-name(r.from, r.to) + times
  }
  let top = rows.slice(0, calc.min(4, rows.len()))
  let body = top
    .map(clause)
    .fold("", (acc, c) => if acc == "" { c } else { acc + "; " + c })
  let rest = rows.len() - top.len()
  if rest > 0 {
    (
      body
        + "; and "
        + (if rest == 1 { "one" } else { str(rest) })
        + " other step"
        + (if rest == 1 { "" } else { "s" })
    )
  } else {
    body
  }
}

// ---------------------------------------------------------------------------
// The drawing and its reading. `size` is the side of the square the circle occupies; the
// column to its right says how many chords and roots the week has, and which steps it
// takes round the circle.

#let week-circle(w, ink: ink, size: 25mm) = {
  let chords = w.chords
  let pcs = chords.map(c => pc-of(c))
  let idxs = pcs.map(p => circle-pos(p))
  // All geometry in millimetres, as plain numbers.
  let s = size / 1mm
  let r = s * 0.30
  let c = s * 0.5
  let label-r = s * 0.49
  let arc-r = r * 0.56

  // How often the progression visits each root.
  let visits = (:)
  for p in idxs { visits.insert(str(p), visits.at(str(p), default: 0) + 1) }
  let uniq = ()
  for p in idxs { if p not in uniq { uniq.push(p) } }

  // A point on the circle, in mm: step 0 is at the top (C), clockwise positive.
  let pt(steps, rad-m) = {
    let ang = (-90 + steps * 30) * 1deg
    (c + rad-m * calc.cos(ang), c + rad-m * calc.sin(ang))
  }

  block(width: 100%, grid(
    columns: (size, 1fr),
    column-gutter: 5mm,
    align: top,
    {
      block(width: size, height: size, {
        // The ring.
        place(left + top, dx: (c - r) * 1mm, dy: (c - r) * 1mm, box(
          width: 2 * r * 1mm,
          height: 2 * r * 1mm,
          stroke: (paint: rule-soft, thickness: 0.7pt),
          radius: 50%,
        ))

        // The distinct root motions, most common first, one lane each: shorter steps
        // ride nearer the ring, longer ones nearer the centre.
        // Each distinct root motion, most common first, drawn as four arcs at even
        // quarters of the circle (one lane per motion, shorter motions nearer the ring).
        // A key to the step sizes, independent of where a particular progression starts.
        let dset = ()
        for i in range(0, idxs.len() - 1) {
          let d = circle-step(idxs.at(i), idxs.at(i + 1))
          if d != 0 and d not in dset { dset.push(d) }
        }
        let counts = (:)
        for i in range(0, idxs.len() - 1) {
          let d = circle-step(idxs.at(i), idxs.at(i + 1))
          if d != 0 { counts.insert(str(d), counts.at(str(d), default: 0) + 1) }
        }
        let dsorted = dset
          .sorted(key: d => -counts.at(str(d), default: 0))
          .slice(0, calc.min(4, dset.len()))
        for (k, d) in dsorted.enumerate() {
          let rad = r * (0.78 - 0.105 * k)
          let n = calc.abs(d)
          let reps = if n >= 4 { (0, 6) } else { (0, 3, 6, 9) }
          for start in reps {
            // A full-length arc, clipped a little at both ends so it reads as a step.
            let a0 = start - (if d > 0 { 0.10 } else { -0.10 })
            let span = d - (if d > 0 { 0.20 } else { -0.20 })
            let segs = calc.max(4, n * 5)
            let pts = range(0, segs + 1).map(j => pt(a0 + span * j / segs, rad))
            let path = curve(
              stroke: (paint: ink, thickness: 0.6pt),
              curve.move((pts.at(0).at(0) * 1mm, pts.at(0).at(1) * 1mm)),
              ..pts
                .slice(1)
                .map(q => curve.line((q.at(0) * 1mm, q.at(1) * 1mm))),
            )
            place(left + top, dx: 0pt, dy: 0pt, path)
            let pe = pts.at(segs)
            let pp = pts.at(segs - 1)
            let vx = pe.at(0) - pp.at(0)
            let vy = pe.at(1) - pp.at(1)
            let len = calc.sqrt(vx * vx + vy * vy)
            if len > 0.0001 {
              let ux = vx / len
              let uy = vy / len
              let hlen = 0.82
              let hwing = 0.47
              place(left + top, dx: 0pt, dy: 0pt, polygon(
                fill: ink,
                (pe.at(0) * 1mm, pe.at(1) * 1mm),
                (
                  (pe.at(0) - ux * hlen - uy * hwing) * 1mm,
                  (pe.at(1) - uy * hlen + ux * hwing) * 1mm,
                ),
                (
                  (pe.at(0) - ux * hlen + uy * hwing) * 1mm,
                  (pe.at(1) - uy * hlen - ux * hwing) * 1mm,
                ),
              ))
            }
          }
        }

        // Twelve roots: the ones the week uses are filled and larger when visited more
        // than once; the rest stay as open marks. The opening root is ringed.
        for (i, name) in circle-names.enumerate() {
          let (dx, dy) = pt(i, r)
          let n = visits.at(str(i), default: 0)
          if n > 0 {
            let rad = 0.95 + calc.min(n, 4) * 0.14
            place(left + top, dx: (dx - rad) * 1mm, dy: (dy - rad) * 1mm, box(
              width: 2 * rad * 1mm,
              height: 2 * rad * 1mm,
              radius: 50%,
              fill: ink,
            ))
          } else {
            place(left + top, dx: (dx - 0.62) * 1mm, dy: (dy - 0.62) * 1mm, box(
              width: 1.24mm,
              height: 1.24mm,
              radius: 50%,
              stroke: (paint: rule-soft, thickness: 0.5pt),
            ))
          }
          if idxs.len() > 0 and i == idxs.at(0) {
            place(left + top, dx: (dx - 2.05) * 1mm, dy: (dy - 2.05) * 1mm, box(
              width: 4.1mm,
              height: 4.1mm,
              radius: 50%,
              stroke: (paint: ink, thickness: 0.7pt),
            ))
          }
          let (lx, ly) = pt(i, label-r)
          place(left + top, dx: (lx - 5) * 1mm, dy: (ly - 1.75) * 1mm, box(
            width: 10mm,
            height: 3.5mm,
            align(center + horizon, text(
              font: mono,
              size: 4.9pt,
              weight: if n > 0 { 700 } else { 400 },
              fill: if n > 0 { ink } else { ink-faint },
              name,
            )),
          ))
        }
      })
    },
    {
      let nr = uniq.len()
      text(
        font: mono,
        size: 5.8pt,
        weight: 500,
        tracking: 0.06em,
        fill: ink,
        str(chords.len())
          + " CHORDS · "
          + str(nr)
          + " ROOT"
          + (if nr == 1 { "" } else { "S" })
          + " ON THE CIRCLE",
      )
      v(1.8mm)
      linebreak()
      text(
        font: sans,
        size: 7.6pt,
        fill: ink-soft,
        [Root motion: ] + motion-summary(chords),
      )
      v(1.6mm)
      linebreak()
      text(
        font: mono,
        size: 5.0pt,
        weight: 500,
        tracking: 0.07em,
        fill: ink-faint,
        "CLOCKWISE: A FIFTH UP · ANTICLOCKWISE: A FIFTH DOWN",
      )
    },
  ))
}
