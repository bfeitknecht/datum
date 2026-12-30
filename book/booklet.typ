// One issue for the printer: two A5 pages on each side of an A4 sheet, in the order for folding.
//
// Input `issue`: 1 to 4.

#let issue = int(sys.inputs.issue)
#let pages = 32
#let first = (issue - 1) * pages

#set document(title: "Datum 2027, issue " + str(issue) + ", booklet")
#set page(paper: "a4", flipped: true, margin: 0pt)

// An A4 sheet is 297 mm wide, and two A5 pages are 296 mm.
#for side in range(calc.quo(pages, 2)) {
  let (low, high) = (side + 1, pages - side)
  let (left, right) = if calc.even(side) { (high, low) } else { (low, high) }
  page(align(center + horizon, stack(
    dir: ltr,
    ..(left, right).map(n => image(
      "/build/datum.pdf",
      page: first + n,
      height: 210mm,
    )),
  )))
}
