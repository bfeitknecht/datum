// The book: four issues of 32 pages. The page numbers start again in each issue, because each one is a booklet.

#import "theme.typ": *
#import "week.typ": circle-of-fifths, dates, spread, width

#let issues = toml("issues.toml").issue
#let weeks = json("/build/weeks.json").map(w => (
  w + (issue: calc.quo(w.n - 1, 13) + 1)
))
#let site = "datum.0xbf.ch"

#set document(
  title: "Datum 2027: a jazz piano practice book",
  author: "Basil Feitknecht",
)
#set page(width: page-width, height: page-height, margin: 0pt, fill: paper)
#set text(font: sans, size: 8.6pt, fill: ink, lang: "en")
#set par(leading: 0.55em, spacing: 0.9em)

#let cover(number, issue, own) = page(fill: rgb(issue.ink), {
  // All 13 weeks of the issue, one line for each.
  let row = 9.2mm
  place(top, dy: 66mm, stack(
    spacing: 1.2mm,
    ..own.map(week => box(width: 100%, height: row, voices(
      week.chords,
      page-width,
      row,
    ))),
  ))
  place(top + left, dx: margin, dy: margin, fill-width("DATUM", width, 60mm))
  place(top + left, dx: margin, dy: 45mm, box(width: width, {
    wide(17pt, upper(issue.name))
    h(1fr)
    wide(17pt, "2027")
    linebreak()
    narrow(11pt, issue.deck)
    h(1fr)
    narrow(11pt)[Weeks #own.first().n–#own.last().n]
  }))
  place(bottom + right, dx: 4mm, dy: 14mm, box(
    fill: ink,
    width: 62mm,
    height: 74mm,
    clip: true,
    place(
      center + horizon,
      dy: -5mm,
      wide(200pt, str(number), fill: rgb(issue.ink)),
    ),
  ))
})

#let section-line(name) = block(
  below: 3mm,
  width: 100%,
  stroke: (top: heavy + ink),
  inset: (top: 1.4mm),
  label(name),
)

#let rules-page(issue) = page(margin: margin, {
  fill-width("FOUR RULES", width, 20mm)
  v(5mm)
  for (i, (head, body)) in issue.rules.enumerate() {
    block(
      width: 100%,
      stroke: (top: heavy + ink),
      inset: (top: 3mm, bottom: 5mm),
      grid(
        columns: (18mm, 1fr),
        wide(34pt, str(i + 1), fill: ink),
        {
          wide(11pt, upper(head))
          v(-1mm)
          text(size: 9.4pt, body)
        },
      ),
    )
  }
  v(1fr)
  block(fill: rgb(issue.ink), width: 100%, inset: 5mm, {
    label[The goal]
    v(-1mm)
    text(weight: 600, size: 10.4pt, issue.goal)
  })
  v(1fr)
  section-line[One week, 20 minutes a day]
  grid(
    columns: (1fr,) * 4,
    column-gutter: 4mm,
    ..(
      ("5 min", "The shapes, left page. Slow, no pedal."),
      ("5 min", "The practice list, one line each day."),
      ("5 min", "One new key. Tick it off."),
      ("5 min", "Improvise, or play a tune from the list."),
    ).map(((time, what)) => {
      narrow(12pt, time)
      linebreak()
      text(size: 7.8pt, what)
    })
  )
})

#let contents-page(issue, own) = page(margin: margin, {
  fill-width("13 WEEKS", width, 20mm)
  v(5mm)
  set text(size: 8.4pt)
  block(height: 1fr, table(
    columns: (13mm, 1fr, auto, auto),
    rows: (1fr,) * 13,
    align: (left + horizon, left + horizon, left + horizon, right + horizon),
    inset: (x: 0pt, y: 0pt),
    stroke: (x, y) => (top: (if y == 0 { heavy } else { hair }) + ink),
    ..own
      .map(week => (
        box(fill: rgb(issue.ink), width: 10mm, height: 7mm, align(
          center + horizon,
          wide(11pt, pad2(week.n)),
        )),
        narrow(13pt, week.title),
        pad(right: 5mm, label(week.key)),
        label(dates(week).replace(regex(" 20\d\d$"), "")),
      ))
      .flatten(),
  ))
})

#let tunes-page(issue, own) = page(margin: margin, {
  fill-width("REPERTOIRE", width, 20mm)
  v(4mm)
  text(
    size: 9.4pt,
    weight: 600,
  )[Tick a tune when you can play it from memory, in time, for another person. Three tunes in a quarter are a success.]
  v(3mm)
  let names = own
    .map(w => w.tunes)
    .flatten()
    // The name without the place in the tune
    .map(t => t
      .split(
        regex(
          ", (the|bars|in [A-G]|in three|as a |every|in week|solo|on [A-G])",
        ),
      )
      .first())
    .filter(t => not t.starts-with(regex("Any|All of them")))
    .dedup()
  let line(name) = block(
    width: 100%,
    above: 0pt,
    below: 0pt,
    stroke: (top: hair + ink),
    inset: (y: 1.9mm),
    {
      box(width: 3mm, height: 3mm, stroke: 1pt + ink, baseline: 15%)
      h(2mm)
      text(weight: 600, size: 8.2pt, name)
    },
  )
  let half = calc.ceil(names.len() / 2)
  grid(
    columns: (1fr, 1fr),
    column-gutter: 6mm,
    ..names.chunks(half).map(part => part.map(line).join()),
  )
  v(1fr)
  section-line[My own tunes]
  for _ in range(5) {
    block(height: 8mm, width: 100%, spacing: 0pt, stroke: (bottom: hair + ink))
  }
})

#let keys-page(issue, own) = page(margin: margin, {
  fill-width("12 KEYS", width, 20mm)
  v(4mm)
  text(
    size: 9.4pt,
    weight: 600,
  )[One new key each day, down the circle of fifths. The black square is the key of the week. Fill the others.]
  v(3mm)
  block(height: 1fr, table(
    columns: (12mm,) + (1fr,) * 12,
    rows: (7mm,) + (1fr,) * 13,
    align: center + horizon,
    inset: 0pt,
    stroke: hair + ink,
    [],
    ..circle-of-fifths.map(k => narrow(10pt, k)),
    ..own
      .map(week => {
        let home = week.key.split(" ").first()
        let names = (
          (home,)
            + (("G♭", "F♯"), ("D♭", "C♯"), ("A♭", "G♯"))
              .filter(p => home in p)
              .flatten()
        )
        (
          table.cell(fill: rgb(issue.ink), wide(9pt, pad2(week.n))),
          ..circle-of-fifths.map(k => if k in names {
            table.cell(fill: ink, [])
          } else {
            []
          }),
        )
      })
      .flatten(),
  ))
})

#let back-cover(number, issue) = page(fill: ink, {
  set text(fill: paper)
  place(top + left, dx: margin, dy: margin, box(width: width, {
    label(if number
      < 4 [Next: issue #(number + 1), #issues.at(number).name] else [The end. Play for someone.])
  }))
  place(horizon + left, dx: -6mm, wide(330pt, str(number), fill: rgb(
    issue.ink,
  )))
  place(bottom + left, dx: margin, dy: -margin, box(width: width, {
    fill-width("DATUM", 60mm, 20mm, fill: paper)
    h(1fr)
    link("https://" + site, label(size: 7pt, site))
  }))
})

#for (i, issue) in issues.enumerate() {
  let own = weeks.filter(w => w.issue == i + 1)
  cover(i + 1, issue, own)
  rules-page(issue)
  contents-page(issue, own)
  for week in own { spread(week, rgb(issue.ink)) }
  tunes-page(issue, own)
  keys-page(issue, own)
  back-cover(i + 1, issue)
}

// A text that is too long makes a new page, and then all booklets are wrong.
#context assert.eq(
  counter(page).final().first(),
  128,
  message: "the book must have 128 pages",
)
