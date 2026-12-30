// The book: four issues of 32 pages. The page numbers start again in each issue, because each one is a booklet.

#import "theme.typ": *
#import "week.typ": circle-of-fifths, dates, spread, tick

#let issues = toml("issues.toml").issue
#let weeks = json("/build/weeks.json").map(w => (
  w + (issue: calc.quo(w.n - 1, 13) + 1)
))
#let site = "datum.0xbf.ch"
// The week whose voices are on the cover of each issue
#let on-cover = (7, 21, 34, 49)

#set document(
  title: "Datum 2027, a year of jazz piano",
  author: "Basil Feitknecht",
)
#set page(width: page-width, height: page-height, margin: 0pt, fill: paper)
#set text(font: serif, size: 10pt, fill: ink, lang: "en")
#set par(leading: 0.6em, spacing: 0.9em)
// The signs are narrow and touch the next number.
#show regex("[♭♯]"): it => it + h(0.07em)
#show math.equation: set text(font: "STIX Two Math")
#show raw: set text(font: "CommitMono", size: 1.25em)

#let title(body) = block(below: 7mm, text(size: 27pt, body))

#let cover(number, issue, own) = page(fill: rgb(issue.ink), {
  let ground = rgb(issue.ink)
  place(field(page-width, page-height, number * 13))
  let week = weeks.at(on-cover.at(number - 1) - 1)
  place(dy: 92mm, voices(week.chords, page-width, 88mm, ground, limit: 5.4mm))
  place(dx: margin, dy: 14mm, box(width: 100mm, window(
    "issue " + str(number) + " of 4",
    fill: ground,
    {
      text(size: 58pt, top-edge: "ascender")[Datum]
      v(-3mm)
      text(size: 15pt, emph(issue.name))
      v(1mm)
      mono(size: 7.4pt)[#lower(issue.deck)]
      h(1fr)
      mono(size: 7.4pt)[weeks #own.first().n to #own.last().n, 2027]
    },
  )))
})

#let rules-page(issue) = page(margin: margin, {
  title[Axioms]
  set text(size: 10.6pt)
  for (i, (name, body)) in issue.rules.enumerate() {
    block(below: 5mm)[#head[Axiom #(i + 1) #text(weight: 400)[(#name)]] #emph(
        body,
      )]
  }
  v(1fr)
  block[#head[Theorem] #issue.goal \ #emph[Proof.] Left to the reader, 20 minutes a day.]
  v(1fr)
  window("practise --daily", fill: paper, {
    grid(
      columns: (14mm, 1fr),
      row-gutter: 2.4mm,
      ..(
        ("5 min", "play the shapes on the left page, slowly, without pedal"),
        ("5 min", "do one exercise"),
        ("5 min", "move the week to a new key and tick it"),
        ("5 min", "improvise, or play one of the corollaries"),
      )
        .flatten()
        .map(t => mono(size: 7pt, t)),
    )
  })
  v(1fr)
  head[Notation]
  set text(size: 9.6pt)
  v(1mm)
  let accent = rgb(issue.ink)
  let sign(body) = box(width: 14mm, height: 3.4mm, align(left + horizon, body))
  let key(mark) = box(
    width: 3mm,
    height: 3mm,
    fill: accent,
    stroke: 0.4pt + ink,
    align(center + horizon, mark),
  )
  grid(
    columns: (14mm, 1fr),
    row-gutter: 2.2mm,
    align: horizon,
    sign(mono(size: 7pt)[Δ5]),
    [The hands travel five half steps to this chord. Small numbers are easy to play.],

    sign(box(width: 11mm, height: 1.6mm, fill: ink)),
    [A voice of the left hand. White ones are for the right hand.],

    sign(mono(size: 7pt, weight: 700)[z z]),
    [This voice never moves, so it sleeps. Keep the finger down.],

    sign({
      key(none)
      h(1mm)
      key(circle(radius: 0.8mm, fill: ink))
    }),
    [Keys for the left hand and for the right hand.],
  )
})

#let contents-page(issue, own) = page(margin: margin, {
  title[Contents]
  let accent = rgb(issue.ink)
  block(height: 1fr, table(
    columns: (9mm, 1fr, 30mm, auto),
    rows: (1fr,) * 13,
    align: horizon,
    inset: 0pt,
    stroke: none,
    ..own
      .map(week => (
        text(fill: soft)[§#week.n],
        text(size: 12pt, week.title),
        box(fill: accent, inset: (y: 1mm), voices(
          week.chords,
          26mm,
          6mm,
          accent,
          eyes: false,
        )),
        align(right, mono[#week.key \ #text(
            fill: soft,
            dates(week).replace(regex(" 20\d\d$"), ""),
          )]),
      ))
      .flatten(),
  ))
})

#let tunes-page(issue, own) = page(margin: margin, {
  title[Corollaries]
  emph[Tick a tune when you can play it from memory, in time, for another person. Three tunes in a quarter are enough.]
  v(3mm)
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
  let line(name) = block(above: 0pt, below: 3.4mm)[#mono(size: 8pt, tick) #h(
      1mm,
    ) #name]
  let half = calc.ceil(names.len() / 2)
  grid(
    columns: (1fr, 1fr),
    column-gutter: 6mm,
    ..names.chunks(half).map(part => part.map(line).join()),
  )
  v(1fr)
  window("tunes.txt", for _ in range(5) {
    block(height: 8mm, width: 100%, spacing: 0pt, stroke: (
      bottom: (paint: soft, thickness: hair, dash: "dotted"),
    ))
  })
})

#let keys-page(issue, own) = page(margin: margin, {
  title[The group $ZZ slash 12 ZZ$]
  emph[Twelve keys, and each one is a fifth from the next. The week starts on the filled square. Add one key each day.]
  v(3mm)
  block(height: 1fr, table(
    columns: (9mm,) + (1fr,) * 12,
    rows: (7mm,) + (1fr,) * 13,
    align: center + horizon,
    inset: 0pt,
    stroke: (x, y) => if x > 0 and y > 0 { hair + ink },
    [],
    ..circle-of-fifths.map(k => mono(size: 7.4pt, k)),
    ..own
      .map(week => {
        let home = week.key.split(" ").first()
        (
          align(left, text(fill: soft)[§#week.n]),
          ..circle-of-fifths.map(k => if k == home {
            table.cell(fill: rgb(issue.ink), mono(weight: 700)[0])
          } else {
            []
          }),
        )
      })
      .flatten(),
  ))
})

#let back-cover(number, issue) = page(fill: rgb(issue.ink), {
  let ground = rgb(issue.ink)
  place(field(page-width, page-height, number * 13 + 5))
  // One voice of the issue has gone to sleep.
  let note = (midi: 60, hand: "left")
  place(dy: 120mm, voices(
    ((start: 0, beats: 1, notes: (note,)),),
    92mm,
    6mm,
    ground,
    limit: 5.4mm,
  ))
  place(bottom, dx: margin, dy: -14mm, box(width: 74mm, window(
    site,
    fill: ground,
    mono(size: 7.4pt, {
      if (
        number < 4
      ) [next, issue #(number + 1), #lower(issues.at(number).name)] else [the end, now play for someone]
      linebreak()
      [\$ exit]
    }),
  )))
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
