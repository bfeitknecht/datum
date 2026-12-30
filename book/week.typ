// One week: a spread. The left page is for the eyes and the hands, the right page is for the head.

#import "@preview/tiaoma:0.3.0": qrcode
#import "theme.typ": *

#let circle-of-fifths = (
  "C",
  "F",
  "B♭",
  "E♭",
  "A♭",
  "D♭",
  "G♭",
  "B",
  "E",
  "A",
  "D",
  "G",
)

#let dates(week) = {
  let (first, last) = (
    read-date(week.days.first()),
    read-date(week.days.last()),
  )
  let from = first.display(if first.month() == last.month() {
    "[day padding:none]"
  } else {
    "[day padding:none] [month repr:short]"
  })
  from + "–" + last.display("[day padding:none] [month repr:short] [year]")
}

/// Each different voicing of the week, in order.
#let voicings(week) = {
  let seen = ()
  let out = ()
  for chord in week.chords {
    let key = chord.symbol + chord.notes.map(n => n.name).join()
    if key not in seen {
      seen.push(key)
      out.push(chord)
    }
  }
  out
}

#let keyboards(week, accent) = {
  let black = (1, 3, 6, 8, 10)
  let shapes = voicings(week)
  let midi = shapes.map(c => c.notes.map(n => n.midi)).flatten()
  // From C or F to B or E, so all keyboards of a week are the same.
  let low = calc.min(..midi)
  while calc.rem(low, 12) not in (0, 5) { low -= 1 }
  let high = calc.max(..midi)
  while calc.rem(high, 12) not in (4, 11) { high += 1 }
  let columns = if shapes.len() <= 3 {
    3
  } else if shapes.len() <= 8 {
    4
  } else if shapes.len() <= 10 {
    5
  } else {
    6
  }
  let gap = 2.6mm
  let w = (width - (columns - 1) * gap) / columns
  let h = calc.min(w * 0.4, 13mm)
  grid(
    columns: (w,) * columns,
    column-gutter: gap,
    row-gutter: 2.6mm,
    ..shapes.map(c => stack(
      spacing: 1.1mm,
      text(size: 9pt, weight: 600, c.symbol),
      keyboard(c.notes, low, high, w, h, accent),
      mono(
        size: if columns == 6 { 4.6pt } else { 5.6pt },
        c
          .notes
          .map(n => n
            .name
            .replace("b", "♭")
            .replace("#", "♯")
            .trim(regex("\d")))
          .join(" "),
      ),
    ))
  )
}


#let left-page(week, accent) = page({
  grid(
    rows: (9mm, auto, 1fr, 4.6mm, auto, auto, 6mm),
    block(width: 100%, height: 100%, inset: (x: margin, bottom: 1mm), align(
      bottom,
      {
        mono(dates(week))
        h(1fr)
        mono[#week.key, #week.bars bars]
      },
    )),
    block(width: 100%, inset: (x: margin, top: 2mm, bottom: 4.5mm), {
      let title = [#text(fill: soft)[§#week.n]#h(3mm)#week.title]
      context {
        let natural = measure(text(size: 27pt, title)).width
        text(size: calc.min(27pt, 27pt * (width / natural)), title)
      }
    }),
    // The voices
    block(width: 100%, height: 100%, fill: accent, layout(size => {
      assert(
        size.height > 16mm,
        message: "week " + str(week.n) + ": the left page is full",
      )
      place(field(size.width, size.height, week.n))
      place(dy: 5mm, voices(
        week.chords,
        size.width,
        size.height - 10mm,
        accent,
      ))
    })),
    // How far the hands travel to each chord
    block(width: 100%, height: 100%, {
      let total = week.chords.map(c => c.beats).sum()
      for chord in week.chords.slice(1) {
        place(
          horizon,
          dx: (page-width - 13mm) * chord.start / total - 1mm,
          mono(size: 5pt)[Δ#chord.travel],
        )
      }
    }),
    block(width: 100%, inset: (x: margin - 1mm, top: 3mm, bottom: 3mm), image(
      "/build/scores/"
        + (if week.n < 10 { "0" } else { "" })
        + str(week.n)
        + ".svg",
      width: width + 2mm,
      alt: "Score of " + week.chords.map(c => c.symbol).join(" "),
    )),
    block(width: 100%, inset: (x: margin, bottom: 5mm), keyboards(
      week,
      accent,
    )),
    // The weeks of the issue, like the windows of a terminal multiplexer
    status(
      range(13 * week.issue - 12, 13 * week.issue + 1)
        .map(n => if n == week.n {
          box(fill: accent, inset: (x: 1mm), outset: (y: 1mm), text(
            fill: ink,
            weight: 700,
            str(n),
          ))
        } else {
          str(n)
        })
        .join(h(2mm)),
      [p.#(2 * week.n - 26 * week.issue + 28)],
    ),
  )
})

#let tick = [[#h(0.6em)]]

#let right-page(week, accent) = page({
  let (from, to) = week.tempo
  let text-part = {
    set text(size: 10.4pt)
    set par(leading: 0.62em, spacing: 0.9em)
    text(size: 13pt)[#head[Proposition #week.n] #emph(week.idea)]
    v(1fr)
    {
      emph[Proof.]
      for (i, move) in week.moves.enumerate() [ (#numbering("i", i + 1)) #move]
      v(1fr)
      // The matrix has one column for each chord and one row for each voice, the highest on top.
      let low = calc.min(..week.chords.map(c => c.notes.first().midi))
      let most = calc.max(..week.chords.map(c => c.notes.len()))
      let rows = range(most)
        .rev()
        .map(voice => week.chords.map(c => {
          let note = c.notes.at(voice, default: none)
          if note == none { $dot$ } else { $#(note.midi - low)$ }
        }))
      let many = week.chords.len()
      let size = if many > 16 { 6.6pt } else if many > 10 { 8pt } else { 10pt }
      let gap = if many > 16 { 0.55em } else { 0.8em }
      align(center, text(size: size, $
        V = mat(..#rows, column-gap: gap, row-gap: #0.45em)
      $))
      v(1fr)
      [Each column $v_i$ is a chord, in half steps above the lowest note. In #week.bars bars the hands travel]
      v(-1mm)
      grid(
        columns: (1fr, auto, 1fr),
        align: (left, center, right + horizon),
        [],
        $
          sum_(i=1)^(#(many - 1)) norm(v_(i+1) - v_i)_1 = #week.travel "half steps."
        $,
        $qed$,
      )
    }
    v(1fr)
    head[Exercises]
    v(1mm)
    grid(
      columns: (9mm, 1fr),
      row-gutter: 2.4mm,
      ..week
        .practice
        .enumerate()
        .map(((i, item)) => ([#week.n.#(i + 1)], item))
        .flatten(),
    )
    v(1fr)
    set text(size: 9.6pt)
    grid(
      columns: (1fr, 1.1fr, 23mm),
      column-gutter: 5mm,
      {
        head[Corollaries]
        for tune in week.tunes {
          par(hanging-indent: 3mm, spacing: 0.75em, tune)
        }
      },
      {
        head[References]
        for (i, track) in week.listen.enumerate() {
          par(
            hanging-indent: 5mm,
            spacing: 0.75em,
          )[[#(i + 1)] #track.artist, #emph(track.title)]
        }
      },
      link(week.link, qrcode(week.link, width: 23mm)),
    )
    v(1fr)
  }
  grid(
    rows: (1fr, auto, 6mm),
    block(width: 100%, height: 100%, inset: (x: margin, top: 13mm), layout(
      size => {
        // Without the free space, the text must fit. It cannot flow to a new page.
        let least = measure(block(width: size.width, text-part)).height
        assert(
          least + 4mm < size.height,
          message: "week " + str(week.n) + ": the right page is full",
        )
        text-part
      },
    )),
    // The log
    block(width: 100%, inset: (x: margin, bottom: 7mm), window([week #week.n], {
      set par(leading: 0.9em)
      let row(items) = grid(columns: (1fr,) * items.len(), ..items.map(
          item => mono[#tick #item],
        ))
      row(week.days.map(d => lower(
        read-date(d).display("[weekday repr:short] [day padding:none]"),
      )))
      v(-0.5mm)
      row(circle-of-fifths)
      v(-0.5mm)
      mono[#lower(week.feel)]
      h(3mm)
      box(width: 1fr, height: 2mm, {
        place(horizon, std.line(length: 100%, stroke: hair + ink))
        for i in range(0, 11) {
          place(horizon, dx: i * 10%, dy: 0mm, std.line(
            length: 1.6mm,
            angle: 90deg,
            stroke: hair + ink,
          ))
        }
      })
      h(3mm)
      mono[♩ #from → #to]
    })),
    status([datum], [p.#(2 * week.n - 26 * week.issue + 29)]),
  )
})

#let spread(week, accent) = {
  left-page(week, accent)
  right-page(week, accent)
}
