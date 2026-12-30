# datum

GitHub is `origin`. Push there. The knot is a mirror. Run `just release` only on request.

## Boundaries

- `book/weeks.toml` is the only source of the music and its text. The scores, the PDFs and the web edition come from it.
- `tools/music.py` judges the chords. If it refuses a week, correct the week, not the check.
- The text has no colons. Titles, sentences and labels all follow this.
- It cannot judge prose. After a change to a chord, read `idea`, `moves` and `practice` of that week again.
- Each issue has 32 pages and each week has one spread, because the booklets need it.
- The calendar is 2027: week 1 starts on Monday 4 January.
- A Typst or LilyPond warning is an error.
- The colours are in `book/issues.toml`. Black and white voices must be clear on both colours of a pair.
- `book/theme.typ` draws the posters and the keyboards for the book and for `web/site.typ` (thyme). Do not draw them again
  in another language.
- The design is graphic design, a series of posters. One typeface, STIX Two, flat colour, four columns. The voices are
  thick where they stay and thin where they jump. No terminal look, no formal mathematics, no faces on the shapes.
- Never edit `build/`. `just generate` writes `assets/fonts/`.

## Finish

- Run `just fmt`, then `just check`. CI runs the same checks.
- Look at the changed pages: `just serve` and `build/datum.pdf`.
