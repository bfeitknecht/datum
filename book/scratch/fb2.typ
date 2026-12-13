#set page(width: 210mm, height: 297mm, margin: 15mm)
#let w = 210mm / 5
#place(left + top, dx: -15mm, dy: -15mm, box(width: 210mm, height: 60mm, {
  grid(columns: (w,) * 5, rows: (60mm,), ..range(5).map(i => box(width: 100%, height: 100%, fill: rgb("#1B39D6"))))
}))
