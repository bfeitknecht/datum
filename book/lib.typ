// datum/lib.typ — shared building blocks for the printed pages.
//
// The book is a sequence of A4 portrait pages: a cover, an apparatus (front matter,
// how to read the weeks, the map), 52 week spreads, and the back matter. Every page
// is built from the pieces below so the grid, the inks and the rules stay consistent.

#import "theme.typ": *

// ---------------------------------------------------------------------------
// Text styles

#let label(body, ink: ink-soft) = text(
  font: mono,
  size: size-micro,
  weight: 500,
  tracking: 0.12em,
  fill: ink,
  upper(body),
)

#let display(body, size: size-display, weight: 900, tight: -0.02em) = text(
  font: serif,
  size: size,
  weight: weight,
  tracking: tight,
  fill: ink,
  body,
)

#let body-text(body) = text(font: sans, size: size-body, weight: 400, body)

#let deck(body) = text(font: sans, size: 11.5pt, weight: 400, fill: ink-soft, body)

// ---------------------------------------------------------------------------
// Grid pieces

// A hairline rule that spans the text block.
#let rule-line(width: 100%, stroke: hair, color: rule, above: 0pt, below: 0pt) = v(
  above,
) + line(length: width, stroke: (paint: color, thickness: stroke)) + v(below)

// Register / crop marks at the corners of the trimmed page, outside the text block.
#let register-marks(color: rule-soft) = {
  set page(margin: 0pt)
  place(top + left, dx: 7mm, dy: 7mm, line(stroke: (paint: color, thickness: hair)))
  // A cross in the outer corners: a print-production tell.
  for (pos, dx, dy) in (
    (top + left, 7mm, 7mm),
    (top + right, -7mm, 7mm),
    (bottom + left, 7mm, -7mm),
    (bottom + right, -7mm, -7mm),
  ) {
    place(pos, dx: dx, dy: dy, {
      let s = 2.2mm
      line(length: s, stroke: (paint: color, thickness: hair), start: (0.5 * s, 0.5 * s), end: (1.5 * s, 0.5 * s))
      line(length: s, stroke: (paint: color, thickness: hair), start: (0.5 * s, 0.5 * s), end: (0.5 * s, 1.5 * s))
    })
  }
}

// Page furniture: running head, folio, chapter ink swatch.
#let furniture(
  running: none,
  folio: none,
  swatch: none,
  ink: rule,
) = place(top + left, dx: 0pt, dy: -8mm, width: 100%, {
  set text(font: mono, size: size-micro, weight: 500, tracking: 0.1em, fill: ink-soft)
  upper(running)
  h(1fr)
  if swatch != none {
    place(top + right, dx: 0pt, dy: 0pt, box(width: 3mm, height: 1.2mm, fill: swatch))
  }
})
#let folio-mark(n, ink: ink-soft) = place(
  bottom + right,
  dx: 0pt,
  dy: 6mm,
  text(font: mono, size: size-micro, weight: 500, tracking: 0.08em, fill: ink, upper(str(n))),
)

// ---------------------------------------------------------------------------
// Cover: the "chaos into order" idea, printed.

#let chaos-into-order(width: 1fr, height: 60mm, ink: fluoro, seed: 7) = {
  // Left: a dense knot of overlapping translucent marks. Right: one clean grid.
  // Chance (the seed) on one side, intention on the other.
  box(width: width, height: height, {
    let rand = state("rng", seed)
    // deterministic pseudo-random scatter
    let pts = range(0, 90).map(i => {
      let a = calc.sin(i * 12.9898 + seed * 78.233) * 43758.5453
      let b = calc.sin(i * 39.346 + seed * 11.135) * 24634.6345
      let x = calc.rem(a, 1)
      let y = calc.rem(b, 1)
      ((x + 1) / 2, (y + 1) / 2, 0.4 + calc.rem(a * b, 1))
    })
    for (i, p) in pts.enumerate() {
      let (x, y, s) = p
      place(
        left + top,
        dx: x * 40%,
        dy: y * 100%,
        box(
          width: (1.5 + s * 4) * 1mm,
          height: (1.5 + s * 4) * 1mm,
          radius: if calc.rem(i, 3) == 0 { 50% } else { 0pt },
          fill: overprint(if calc.rem(i, 7) == 0 { cobalt } else { ink }, amount: 55%),
        ),
      )
      // thin lines spidering out
      if calc.rem(i, 5) == 0 {
        place(
          left + top,
          dx: x * 40%,
          dy: y * 100%,
          line(length: 12mm, angle: (y - 0.5) * 300deg, stroke: (paint: overprint(ink, amount: 45%), thickness: 0.5pt)),
        )
      }
    }
    // a thin ruled frame around the chaos
    place(rect(width: 40%, height: 100%, stroke: (paint: ink-faint, thickness: hair)))
    // right: order
    place(
      left + top,
      dx: 48%,
      dy: 0pt,
      box(width: 52%, height: 100%, {
        let cols = 12
        let rows = 9
        let g = grid(
          columns: (1fr,) * cols,
          rows: (1fr,) * rows,
          column-gutter: 0.6mm,
          row-gutter: 0.6mm,
          ..range(0, cols * rows).map(i => {
            let on = calc.rem(i * 7 + seed, 5) < 2
            box(
              width: 100%,
              height: 100%,
              fill: if on { ink } else { none },
              stroke: if on { none } else { (paint: rule-soft, thickness: 0.3pt) },
            )
          }),
        )
        g
        place(bottom + right, dy: 0pt, text(font: mono, size: size-micro, fill: ink-soft, [52 WEEKS · ONE ORDER]))
      }),
    )
  })
}
