// The book: four issues of 32 pages. The page numbers start again in each issue, because each one is a booklet.

#import "theme.typ": *
#import "week.typ": circle-of-fifths, spread

#let site = "datum.0xbf.ch"
// The week whose voices are on the cover of each issue
#let on-cover = (7, 21, 34, 49)

#set document(
  title: "Datum 2027, a year of jazz piano",
  author: "Basil Feitknecht",
)
#set page(width: page-width, height: page-height, margin: 0pt, fill: paper)
#set text(font: serif, size: 10.2pt, fill: ink, lang: "en")
#set par(leading: 0.55em, spacing: 0.75em)
// The signs are narrow and touch the next number.
#show regex("[♭♯]"): it => it + h(0.05em)

#let title(body) = block(below: 9mm, display(33pt, body))

/// One picture goes around the booklet. The back cover has the first half, the front cover has the second half.
#let cover-picture(number, front) = {
  let week = weeks.at(on-cover.at(number - 1) - 1)
  let colours = palettes.at(number - 1)
  place(rect(width: 100%, height: 100%, fill: colours.ground))
  if front { numeral(number, page-width, page-height * 0.86, colours.shape) }
  place(
    dy: 84mm,
    dx: if front { -page-width } else { 0mm },
    voices(
      week.chords,
      2 * page-width,
      page-height - 84mm - margin,
      limit: 12mm,
    ),
  )
}

#let cover(number, issue, own) = page({
  place(top, block(width: 100%, height: page-height, clip: true, cover-picture(
    number,
    true,
  )))
  place(dx: margin - 1mm, dy: margin, display(127pt)[Datum])
  place(dx: margin, dy: 51mm, box(width: width, columns-4(
    grid.cell(colspan: 3, display(24pt, emph(issue.name))),
    [Jazz piano 2027 \ Weeks #own.first().n to #own.last().n],
  )))
})

#let back-cover(number) = page({
  place(top, block(width: 100%, height: page-height, clip: true, cover-picture(
    number,
    false,
  )))
  place(dx: margin, dy: margin, box(width: width, columns-4(
    grid.cell(colspan: 3, display(24pt, if number < 4 [
      Next, \ _#issues.at(number).name _
    ] else [
      The end. \ _Now play for someone._
    ])),
    site,
  )))
})

#let rules-page(issue) = page(margin: margin, {
  title(issue.deck)
  grid(
    columns: (1fr, 1fr),
    column-gutter: gutter,
    row-gutter: 8mm,
    ..issue.rules.map(((name, body)) => {
      text(size: 14pt, emph(name))
      v(-1mm)
      body
    }),
  )
  v(1fr)
  {
    set par(leading: 0.4em)
    text(size: 17pt, tracking: -0.01em, issue.goal)
  }
  v(1fr)
  text(size: 14pt)[_Twenty minutes a day_]
  v(0mm)
  columns-4(
    [Play the shapes. Slowly, no pedal.],
    [Do one exercise.],
    [Move the week to a new key. Fill its circle.],
    [Improvise, or play one of the tunes.],
  )
  v(1fr)
  text(size: 14pt)[_How to read a poster_]
  v(0mm)
  let bar(colour) = box(
    width: 100%,
    height: 8mm,
    fill: palettes.first().shape,
    place(horizon, rect(width: 100%, height: 3mm, fill: colour)),
  )
  columns-4(
    [#bar(ink) Left hand.],
    [#bar(paper) Right hand.],
    grid.cell(
      colspan: 2,
      [Time goes right and pitch goes up. A thick line is a finger that stays, a thin line is a jump.],
    ),
  )
})

#let contents-page(own) = page(grid(
  columns: 100%,
  rows: (1fr,) * 13,
  ..own.map(week => block(
    width: 100%,
    height: 100%,
    fill: week.palette.ground,
    clip: true,
    {
      let number = text(
        size: 64pt,
        weight: 700,
        tracking: -0.06em,
        top-edge: "cap-height",
        bottom-edge: "baseline",
        fill: week.palette.shape,
        str(week.n),
      )
      place(horizon, dx: margin - 1mm, number)
      place(horizon, dx: margin, box(width: width, grid(
        columns: (column + gutter, 1fr, column),
        align: horizon,
        [], display(20pt, week.title), small(emph[#dates(week) \ #week.key]),
      )))
    },
  )),
))

#let tunes-page(issue, own) = page(margin: margin, {
  title[Tunes]
  [Fill a circle when you can play the tune from memory, in time, for another person. Three in a quarter are enough.]
  v(6mm)
  let names = own
    .map(w => w.tunes)
    .flatten()
    // The name without the place in the tune
    .map(t => t
      .split(
        regex(", (the|bars|in [A-G]|in three|as a |with|every|solo|on [A-G])"),
      )
      .first())
    .filter(t => not t.starts-with(regex("Any|All of them")))
    .dedup()
  let line(name) = grid(
    columns: (6mm, 1fr),
    circle(radius: 1.5mm, stroke: 0.5pt + ink), name,
  )
  let half = calc.ceil(names.len() / 2)
  grid(
    columns: (1fr, 1fr),
    column-gutter: gutter,
    ..names.chunks(half).map(part => stack(spacing: 3.6mm, ..part.map(line))),
  )
  v(1fr)
  text(size: 14pt)[_Your own_]
  for _ in range(4) {
    block(height: 9mm, width: 100%, spacing: 0pt, stroke: (bottom: 0.5pt + ink))
  }
})

#let days-page(issue, own) = page(margin: margin, {
  title[Days]
  block(height: 1fr, width: 100%, grid(
    columns: (column + gutter,) + (1fr,) * 7,
    rows: (7mm,) + (1fr,) * 13,
    align: (x, y) => horizon,
    [],
    ..("M", "T", "W", "T", "F", "S", "S").map(emph),
    ..own
      .map(week => (
        [*#week.n* #h(1.5mm) #small(emph(dates(week)))],
        ..week.days.map(day => circle(
          radius: 4.4mm,
          stroke: 0.5pt + ink,
          inset: 0pt,
          align(center + horizon, small(
            read-date(day).display(
              "[day padding:none]",
            ),
          )),
        )),
      ))
      .flatten(),
  ))
})

#for (i, issue) in issues.enumerate() {
  let own = weeks.filter(w => w.issue == i + 1)
  cover(i + 1, issue, own)
  rules-page(issue)
  contents-page(own)
  for week in own { spread(week) }
  tunes-page(issue, own)
  days-page(issue, own)
  back-cover(i + 1)
}

// A text that is too long makes a new page, and then all booklets are wrong.
#context assert.eq(
  counter(page).final().first(),
  128,
  message: "the book must have 128 pages",
)
