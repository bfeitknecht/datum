# datum

GitHub is `origin`. Push there. The knot is a mirror. Run `just release` only on request.

## Boundaries

- `book/` is the only source. The PDF, the page images and the web edition come from it. Never edit `build/`.
- A week is one record and one page. `just test` checks the page count and the text lengths.
- The calendar is 2027: week 1 starts on Monday 4 January.
- A missing font or any other Typst warning is an error.
- `just generate` writes `assets/fonts/` and `book/listen-links.typ`. Do not edit them by hand.

## Finish

- Run `just fmt`, then `just check`. CI runs the same checks.
- Look at the changed pages: `just serve`.
