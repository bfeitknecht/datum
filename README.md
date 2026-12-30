# datum

A year of jazz piano for 2027. Fifty-two weeks, one progression a week, written out for the hands: score, keyboards,
voice leading, practice, tunes and records. For a player who knows the theory and wants it in the fingers.

Each week is a poster. The number of the week is a big shape, and the voices of the hands go across it. Time goes right
and pitch goes up. Black is the left hand, white is the right hand. A voice is thick where it stays and thin where it
jumps. The typeface is STIX Two.

| Issue         | Weeks    | What you learn                                             |
| ------------- | -------- | ---------------------------------------------------------- |
| 1. No Root    | 1 to 13  | Rootless voicings for the left hand, the jazz blues        |
| 2. Two Hands  | 14 to 26 | Open voicings, locked hands, rhythm changes, Blue Bossa    |
| 3. Colour     | 27 to 39 | Altered and symmetrical sounds, modal tunes, Giant Steps   |
| 4. Repertoire | 40 to 52 | Tunes to play for people, from All Blues to a Silent Night |

The web edition is for <https://datum.0xbf.ch>. It is built with [thyme](https://github.com/bfeitknecht/thyme). It plays each progression. The arrow keys change the week, the space bar plays.

## Print

Each issue is a booklet of 32 A5 pages on 8 sheets of A4: `build/datum-1.pdf` to `build/datum-4.pdf`.

1. Print on both sides. Choose "flip on the short edge" and a scale of 100 %.
2. Fold the stack in the middle.
3. Staple it twice on the fold.

`build/datum.pdf` has all 128 pages in reading order, for a screen.

## Use

The tools come from the Nix flake (`direnv allow` once, or `nix develop`).

```nu
just            # list the commands
just serve      # the web edition with live reload on http://127.0.0.1:8080
just build      # the PDFs and the web edition in build/
just check      # everything CI runs
just generate   # download the pinned fonts again
```

## Layout

```text
book/weeks.toml       the 52 weeks: chords, voicings, text, tunes, records
book/issues.toml      the colours of the posters, and the four issues: name, rules, goal
book/theme.typ        the shapes of the book and the web edition: poster, voices, keyboard
book/*.typ            the pages; booklet.typ puts them on A4 sheets
tools/music.py        checks the music, writes the scores (LilyPond) and the record links
tools/build.py        runs all of this
web/site.typ          the web edition, with thyme
web/                  its styles and the player
```

## Edit a week

A line of `chords` is `symbol | numeral | beats | left hand | right hand | local key`. The build stops if:

- a note is not in the chord, has the wrong letter, or an essential note is missing
- the numeral does not agree with the root and the key
- the last bar is not full, or a hand cannot reach the notes
- a page is too full

The records of a week open in [polyphony](https://polyphony.0xbf.ch), which finds them on your music service.

## Deploy

A tag `v*` publishes the image `ghcr.io/bfeitknecht/datum`. It serves the web edition on port 8080:

```sh
kn service create datum --image ghcr.io/bfeitknecht/datum:<tag> --port 8080 -n whimsy
```

## License

[MIT](LICENSE) for the code. The fonts have the SIL Open Font License, see `assets/fonts/OFL-*.txt`.
