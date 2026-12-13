#set page(width: 210mm, height: 297mm, margin: 15mm)
#place(left + top, dx: -15mm, dy: -15mm, box(width: 210mm, height: 60mm, {
  for i in range(5) {
    place(left + top, dx: i * 42mm, dy: 0mm, box(width: 42mm, height: 60mm, fill: rgb("#1B39D6")))
    place(left + top, dx: i * 42mm, dy: 0mm, box(width: 0.5mm, height: 60mm, fill: white))
  }
}))
