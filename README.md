# datum

**Chords of 2027** — a weekly almanac of jazz harmony. Fifty-two progressions, one per
week, each on a single A4 page: form, voice leading, analysis, one thing to practise and
one thing to hear.

Two editions, one source:

- **print** — `build/datum.pdf`, 63 pages, A4 portrait, five spot inks, set in Fraunces,
  Inter and JetBrains Mono
- **screen** — `build/public/`, a static site: the same book as text, plus a facsimile
  reader that flips through the printed pages

```
book/            the print edition, in Typst
  theme.typ        paper, ink, type, grid
  harmony.typ      pitch classes, chord qualities, the pitch-field diagram
  week.typ         one week → one page (with a fitter so a long week still fits)
  weeks.typ        weeks 1–36      weeks-b.typ  weeks 37–52
  chapters.typ     the seven chapters
  pages.typ        cover, title, how to read, map, chapter openers
  main.typ         the driver
  export.typ       the book as JSON, for the site
web/             the screen edition
  data.py          Typst export → data.json (one source of truth)
  pages.json       the facsimile list (written by the build)
  styles.css       the print design, translated
  reader.js        the flip book: keys, scrubber, filmstrip, deep links
tools/           the build
  build.py         all / book / pages / web / preview
  site.py          HTML, one page per week
  check.py         links, classes, prose length
  make-data-js.py  data.json → data.js
```

## Build

```sh
tools/bootstrap.sh             # once: the Typst bindings, the packages, the fonts
.venv/bin/python tools/build.py        # book + pages + site, into build/
.venv/bin/python tools/build.py web    # just the site (after content changes)
.venv/bin/python tools/check.py        # lint: links, CSS classes, prose length
```

`build/public/` is the deployable site; `build/datum.pdf` is the printable one. Serve it
with anything, e.g. `python3 -m http.server -d build/public 8000`.

## How the week page holds its shape

Every week is one page, and the page is not allowed to break. `week-page` measures the
stack of rows below the head and, if it would not fit, rebuilds it with tighter leading,
gap and type down to a factor of 0.72 — then places it in a block exactly the height of
the text area. No clipping, no orphaned `LISTEN` block on page *n+1*.

## Editing content

Weeks are records in `book/weeks.typ` / `book/weeks-b.typ`:
`n, chapter, title, subtitle, thesis, key, mode, meter, tempo, form, chords, numerals,
moves, drill, listen`. Chords are `(root: "D", qual: "m7", beats: 4)` — and a single-chord
list needs the inner comma: `chords: ((root: "D", qual: "m7", beats: 48),)`.

After changing a week, rebuild: the PDF, the facsimiles and the site all come from the
same records.
