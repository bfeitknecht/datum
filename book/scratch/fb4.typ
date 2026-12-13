#import "../theme.typ": *
#set page(width: page-width, height: page-height, margin: 0mm)
#place(left + top, dx: 0mm, dy: 0mm, box(width: page-width, height: 168mm, {
  grid(
    columns: (1fr,) * 5,
    rows: (1fr,) * 11,
    stroke: 0.3pt + paper,
    ..range(0, 55).map(i => box(width: 100%, height: 100%, fill: overprint(inks.at(calc.rem(i, 5)), amount: 34%))),
  )
}))
