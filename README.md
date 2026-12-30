# datum

A weekly almanac of jazz harmony for 2027. Fifty-two progressions, one for each week, one A4 page each: form, voice
leading, analysis, one thing to practise, one thing to hear, and seven ruled days to write in.

One source, two editions:

- **Print**: `build/datum.pdf`, 66 pages, A4 portrait.
- **Screen**: `build/public/`, a static site with the same text and a reader for the print pages.

## Use

The tools come from the Nix flake (`direnv allow` once, or `nix develop`).

```nu
just                    # list the commands
just serve              # the web edition with live reload on http://127.0.0.1:8080
just build              # the PDF and the web edition in build/
just check              # everything CI runs
just generate --links   # find the records again after a change to the listen lines
just generate --fonts   # download the pinned fonts
```

## Layout

```text
book/                 the book, in Typst
  weeks.typ           weeks 1 to 36
  weeks-b.typ         weeks 37 to 52
  chapters.typ        the seven chapters
  week.typ            one week to one page
  pages.typ           cover, front matter, year planner, chapter openers
  notestrip.typ       the staves with the chord roots
  weekcircle.typ      the circle of fifths of a week
  harmony.typ         chord symbols and pitch classes
  theme.typ           paper, inks, type, grid
  main.typ            the whole book
  export.typ          the book as data, for the web edition
web/                  styles and the reader script
tools/                build.py, site.py, check.py, links.py, fonts.py
assets/fonts/         the fonts and their licenses
```

## Edit a week

A week is a record in `book/weeks.typ` or `book/weeks-b.typ`. A chord is `(root: "D", qual: "m7", beats: 4)`.
`beats` is 4 by default. The names of the qualities are in `book/harmony.typ`. A list with one chord needs a comma at
its end: `chords: ((root: "D", qual: "m7", beats: 48),)`.

A week must stay on one page. `fit-page` in `book/week.typ` makes a full week tighter. It gives the free space of a
short week to the diary strip first and then to the gaps. `just test` fails if a text is too long or the page count
changes.

## License

[MIT](LICENSE) for the code. The fonts have the SIL Open Font License, see `assets/fonts/OFL-*.txt`.
