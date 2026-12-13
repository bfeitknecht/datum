#set page(width: 210mm, height: 297mm, margin: 15mm)
#place(left + top, dx: -15mm, dy: -15mm, box(width: 210mm, height: 20mm, fill: black))
#place(left + top, dx: -15mm, dy: 0mm, box(width: 100%, height: 5mm, fill: red))
#place(left + top, dx: -15mm, dy: 0mm, grid(columns: (1fr,) * 5, rows: (10mm,), ..range(5).map(i => box(width: 100%, height: 100%, fill: rgb("#1B39D6")))))
