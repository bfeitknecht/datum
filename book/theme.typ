// datum/theme.typ — design tokens.
//
// One palette, one type system, shared by the printed pages (Typst) and the web build
// (CSS variables are generated from these values, see build.py).
//
// Direction: riso overprint on warm stock, with the Swiss grid keeping it honest.
//   – spot inks printed as translucent shapes, multiplied where they overlap
//   – editorial type: a high-contrast serif for headlines, a grotesk for text,
//     a mono for chord symbols and tables
//   – the grid is visible: hairline rules, register marks, folio numbers

#let paper = rgb("#F2EEE5")
#let ink = rgb("#16130F")
#let ink-soft = rgb("#4A453D")
#let ink-faint = rgb("#8C8578")
#let rule = rgb("#16130F")
#let rule-soft = rgb("#C9C2B3")

// Spot inks (riso-inspired). Names are printing names, not musical ones.
#let fluoro = rgb("#FF4B1F")   // fluoro orange
#let cobalt = rgb("#1B39D6")   // cobalt blue
#let sun = rgb("#F2C230")      // sunflower
#let mint = rgb("#5CC8A0")     // mint
#let pink = rgb("#F27DA8")     // fluorescent pink

// Per-chapter inks cycle through these.
#let inks = (fluoro, cobalt, sun, mint, pink)

// Type
#let serif = "Fraunces"
#let sans = "Inter"
#let mono = "JetBrains Mono"

// Page geometry: A4 portrait with an asymmetric grid.
// Text block starts at a fixed baseline grid; the left column is a narrow rail
// for week numbers, chord symbols and margin notes.
#let page-width = 210mm
#let page-height = 297mm
#let margin-top = 17mm
#let margin-bottom = 15mm
#let margin-left = 15mm
#let margin-right = 15mm
#let rail-width = 34mm          // left rail (week number, key, meter)
#let gutter = 6mm

// Type scale (pt). Editorial, with a wide jump between display and body.
#let size-display = 52pt
#let size-h1 = 30pt
#let size-h2 = 13pt
#let size-h3 = 10.5pt
#let size-body = 9.6pt
#let size-small = 8pt
#let size-micro = 6.6pt

// Where to find the records: a link-matching service, printed as a slug.
#let listen-url = "https://music.lab86.io/"
#let listen-host = "music.lab86.io"

// Rules
#let hair = 0.4pt
#let heavy = 1.6pt

// Translucent spot shape: overprint made visible.
#let overprint(ink, amount: 22%) = ink.transparentize(amount)

// Uppercase without `upper()` (content-safe; used for labels and running heads).
#let caps(body) = upper(body)

// Two-digit number without `str.pad-start`.
#let pad2(n) = if n < 10 { "0" + str(n) } else { str(n) }
