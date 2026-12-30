// The book: four issues of 32 pages. The page numbers start again in each issue, because each one is a booklet.

#import "theme.typ": *
#import "week.typ": circle-of-fifths, dates, spread

#let issues = toml("issues.toml").issue
#let weeks = json("/build/weeks.json").map(w => (
  w + (issue: calc.quo(w.n - 1, 13) + 1)
))
#let site = "datum.0xbf.ch"
// The week whose voices are on the cover of each issue
#let on-cover = (12, 25, 34, 47)

#set document(
  title: "Datum 2027, a year of jazz piano",
  author: "Basil Feitknecht",
)
#set page(width: page-width, height: page-height, margin: 0pt, fill: paper)
#set text(font: sans, size: 9.4pt, fill: ink, lang: "en")
#set par(leading: 0.55em, spacing: 0.75em)
// The signs are narrow and touch the next number.
#show regex("[♭♯]"): it => it + h(0.05em)

#let title(body) = block(below: 9mm, display(30pt, body))

/// One picture goes around the booklet. The back cover has the first half, the front cover has the second half.
#let cover-picture(number, issue, front) = place(
  dy: 78mm,
  // The middle of the picture is 10 mm to the left of the fold, so that no bend is on it.
  dx: if front { -page-width - 20mm } else { -20mm },
  voices(
    weeks.at(on-cover.at(number - 1) - 1).chords,
    2 * page-width + 20mm,
    page-height - 78mm - margin,
    issue,
    limit: 14mm,
  ),
)

#let cover(number, issue, own) = page(fill: rgb(issue.ground), {
  cover-picture(number, issue, true)
  place(dx: margin - 1.2mm, dy: margin, display(120pt)[Datum])
  place(dx: margin, dy: 48mm, box(width: width, columns-4(
    display(17pt)[#number],
    grid.cell(colspan: 2, display(17pt, issue.name)),
    [Jazz piano 2027 \ Weeks #own.first().n to #own.last().n],
  )))
})

#let back-cover(number, issue) = page(fill: rgb(issue.ground), {
  cover-picture(number, issue, false)
  place(dx: margin, dy: margin, box(width: width, columns-4(
    grid.cell(colspan: 3, if number < 4 [
      Next, issue #(number + 1) \ #issues.at(number).name
    ] else [
      The end. \ Now play for someone.
    ]),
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
      text(size: 12pt, weight: 600, name)
      v(-0.5mm)
      body
    }),
  )
  v(1fr)
  text(size: 14.5pt, tracking: -0.015em, issue.goal)
  v(1fr)
  bold[Twenty minutes a day]
  v(1mm)
  columns-4(
    [Play the shapes. Slowly, no pedal.],
    [Do one exercise.],
    [Move the week to a new key. Fill its circle.],
    [Improvise, or play one of the tunes.],
  )
  v(1fr)
  bold[How to read a poster]
  v(1mm)
  let bar(colour) = rect(width: 100%, height: 3mm, fill: colour)
  columns-4(
    [#bar(ink) Left hand.],
    [#bar(rgb(issue.right)) Right hand.],
    grid.cell(
      colspan: 2,
      [Time goes right and pitch goes up. A straight line is a finger that stays.],
    ),
  )
})

#let contents-page(issue, own) = page(
  fill: rgb(issue.ground),
  margin: margin,
  block(height: 100%, grid(
    columns: (column + gutter, 1fr, column),
    rows: (1fr,) * 13,
    ..own
      .map(week => (
        display(17pt)[#week.n],
        display(17pt, week.title),
        small[#dates(week) \ #week.key],
      ))
      .flatten(),
  )),
)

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
  bold[Your own]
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
    ..("M", "T", "W", "T", "F", "S", "S").map(bold),
    ..own
      .map(week => (
        [#bold[#week.n] #h(1.5mm) #small(dates(week))],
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
  contents-page(issue, own)
  for week in own { spread(week, issue) }
  tunes-page(issue, own)
  days-page(issue, own)
  back-cover(i + 1, issue)
}

// A text that is too long makes a new page, and then all booklets are wrong.
#context assert.eq(
  counter(page).final().first(),
  128,
  message: "the book must have 128 pages",
)
