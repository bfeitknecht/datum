"""Read book/weeks.toml, check the music, and write build/weeks.json and one score per week.

The checks: each note belongs to its chord symbol and has the right letter, the chord has its essential notes,
the numeral agrees with the root and the key, the bars are full, and a hand can reach the notes.
"""

import base64
import json
import os
import re
import subprocess
import sys
import tomllib
import zlib
from datetime import date, timedelta
from itertools import pairwise
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BUILD = ROOT / "build"
FIRST_MONDAY = date(2027, 1, 4)
POLYPHONY = "https://polyphony.0xbf.ch/"

LETTERS = "CDEFGAB"
NATURAL = dict(zip(LETTERS, (0, 2, 4, 5, 7, 9, 11), strict=True))
SIGNS = {"b": -1, "#": 1, "": 0}
ROMAN = {"i": 0, "ii": 2, "iii": 4, "iv": 5, "v": 7, "vi": 9, "vii": 11}
# A degree is a distance in half steps and a distance in letters.
DEGREES = {
    "1": (0, 0), "b9": (1, 1), "9": (2, 1), "#9": (3, 1), "b3": (3, 2), "3": (4, 2), "11": (5, 3), "#11": (6, 3),
    "b5": (6, 4), "5": (7, 4), "#5": (8, 4), "b13": (8, 5), "13": (9, 5), "bb7": (9, 6), "b7": (10, 6), "7": (11, 6),
}  # fmt: skip
# Symbol: the notes that must sound, and the notes that may sound.
QUALITIES = {
    "": ("1 3 5", ""),
    "m": ("1 b3 5", ""),
    "6": ("3 5 13", "1"),
    "m6": ("b3 5 13", "1"),
    "6/9": ("3 13 9", "1 5"),
    "m6/9": ("b3 13 9", "1 5"),
    "maj7": ("3 7", "1 5"),
    "maj9": ("3 7 9", "1 5 13"),
    "maj9#11": ("3 7 9 #11", "1 5"),
    "maj7#5": ("7 3 #5", "1"),
    "m7": ("b3 b7", "1 5"),
    "m9": ("b3 b7 9", "1 5"),
    "m11": ("b3 b7 11", "1 5 9"),
    "m13": ("", "1 9 b3 11 5 13 b7"),
    "m(maj7)": ("b3 7", "1 5"),
    "m(maj9)": ("b3 7 9", "1 5"),
    "m7b5": ("b3 b5 b7", "1"),
    "dim7": ("b3 b5 bb7", "1"),
    "7": ("3 b7", "1 5"),
    "9": ("3 b7 9", "1 5"),
    "13": ("3 b7 13", "1 5 9"),
    "13#11": ("3 b7 #11 13", "1 9"),
    "13b9": ("3 b7 b9 13", "1 5"),
    "7b9": ("3 b7 b9", "1 5"),
    "7#9": ("3 b7 #9", "1 5"),
    "7b9b13": ("3 b7 b9 b13", "1"),
    "7alt": ("3 b7 #9 b13", "1 b9 #11"),
    "9sus": ("11 b7 9", "1 5"),
}
TOP_SPAN = {"left": 16, "right": 14}


def pitch(name: str) -> int:
    """The MIDI number of a note such as `Bb3`."""
    match = re.fullmatch(r"([A-G])([b#]?)(\d)", name)
    if not match:
        raise ValueError(f"{name!r} is not a note")
    letter, sign, octave = match.groups()
    return NATURAL[letter] + SIGNS[sign] + 12 * (int(octave) + 1)


def pitch_class(name: str) -> int:
    return (NATURAL[name[0]] + SIGNS[name[1:]]) % 12


def pretty(text: str) -> str:
    """Accidentals as signs. The letter b is a flat after a note name, before a number, and before a numeral."""
    text = re.sub(r"(?<=[A-G])b|b(?=\d)", "♭", text)
    return text.replace("#", "♯")


def degree_of(note: str, root: str, allowed: list[str], loose: bool) -> str | None:
    steps = (pitch_class(note.rstrip("0123456789")) - pitch_class(root)) % 12
    letters = (LETTERS.index(note[0]) - LETTERS.index(root[0])) % 7
    for degree in allowed:
        # Players read the sharp ninth as a minor third. A diminished seventh chord has no fixed spelling.
        near = loose or (degree == "#9" and letters == 2)
        if DEGREES[degree][0] == steps and (near or DEGREES[degree][1] == letters):
            return degree
    return None


def check_chord(symbol: str, notes: list[str]) -> list[str]:
    match = re.fullmatch(r"([A-G][b#]?)(.*?)(?:/([A-G][b#]?))?", symbol)
    if not match or match[2] not in QUALITIES:
        return ["unknown chord symbol"]
    root, quality, bass = match.groups()
    need, may = (part.split() for part in QUALITIES[quality])
    upper = notes
    problems = []
    if bass:
        if pitch_class(notes[0][:-1]) != pitch_class(bass):
            problems.append(f"the lowest note is not {bass}")
        upper = notes[1:]
    found = [degree_of(note, root, need + may, quality == "dim7") for note in upper]
    problems += [
        f"{note} is not in the chord, or has the wrong letter" for note, d in zip(upper, found, strict=True) if not d
    ]
    if bass:
        found.append(degree_of(bass, root, need, True))
    problems += [f"the {d} is missing" for d in need if d not in found]
    return problems


def check_numeral(numeral: str, symbol: str, key: str) -> list[str]:
    match = re.fullmatch(r"([♭♯]?)([ivIV]+)(.*?)(?:/([♭♯]?)([ivIV]+))?", numeral)
    chord = re.fullmatch(r"([A-G][b#]?)(.*?)(?:/[A-G][b#]?)?", symbol)
    if not match or not chord or match[2].lower() not in ROMAN:
        return ["not a numeral"]
    sign, roman, rest, target_sign, target = match.groups()
    signs = {"♭": -1, "♯": 1, "": 0, None: 0}
    root = pitch_class(key.split()[0]) + ROMAN[roman.lower()] + signs[sign]
    if target:
        root += ROMAN[target.lower()] + signs[target_sign]
    problems = []
    if root % 12 != pitch_class(chord[1]):
        problems.append("the numeral has a different root")
    quality = chord[2]
    minor = bool(re.match(r"m(?!aj)|dim", quality))
    if minor != roman.islower():
        problems.append("upper and lower case are wrong")
    if quality == "m7b5":
        quality = "ø7"
    elif quality == "dim7":
        quality = "°7"
    elif minor:
        quality = quality[1:]
    if pretty(quality) != pretty(rest):
        problems.append(f"the numeral says {rest!r}, the symbol says {quality!r}")
    return problems


def read_week(week: dict, number: int) -> tuple[dict, list[str]]:
    problems = []
    meter = week.get("meter", 4)
    chords: list[dict] = []
    position = 0
    for line in week.pop("chords").strip().splitlines():
        cells = [cell.strip() for cell in line.split("|")]
        symbol, numeral, beats = cells[0], cells[1], int(cells[2])
        numeral = re.sub(r"b(?=\d)", "♭", numeral)
        rest = cells[3:]
        # The last cell is a key if it has no octave number.
        key = rest.pop() if rest and not re.search(r"\d", rest[-1]) else week["key"]
        hands = {"left": rest[0].split(), "right": rest[1].split() if len(rest) > 1 else []}
        notes = hands["left"] + hands["right"]
        where = f"week {number}, chord {len(chords) + 1} ({symbol})"
        found = check_chord(symbol, notes) + check_numeral(numeral, symbol, key)
        if [pitch(n) for n in notes] != sorted({pitch(n) for n in notes}):
            found.append("the notes do not go up")
        for hand, played in hands.items():
            if played and pitch(played[-1]) - pitch(played[0]) > TOP_SPAN[hand]:
                found.append(f"the {hand} hand is too wide")
        problems += [f"{where}: {problem}" for problem in found]
        # The lowest root, for the player, if the hands do not play it
        bass = pitch_class(re.findall(r"(?:^|/)([A-G][b#]?)", symbol)[-1]) + 36
        chords.append(
            {
                "symbol": pretty(symbol),
                "numeral": pretty(numeral),
                "key": pretty(key),
                "start": position,
                "beats": beats,
                "bass": None if pitch(notes[0]) % 12 == bass % 12 else bass,
                "notes": [
                    {"name": n, "midi": pitch(n), "hand": hand} for hand, played in hands.items() for n in played
                ],
            }
        )
        position += beats
    for before, after in pairwise(chords):
        # How far the hands travel, in half steps, voice by voice from the bottom
        pairs = zip(before["notes"], after["notes"], strict=False)
        after["travel"] = sum(abs(a["midi"] - b["midi"]) for a, b in pairs)
    if position % meter:
        problems.append(f"week {number}: the last bar is not full")

    prose = [week["title"], week["idea"], week["feel"], *week["moves"], *week["practice"], *week["tunes"]]
    problems += [f"week {number}: no colons in the text, {text!r}" for text in prose if ":" in text]

    monday = FIRST_MONDAY + timedelta(weeks=number - 1)
    tracks = [dict(zip(("artist", "title"), line.split(": ", 1), strict=True)) for line in week["listen"]]
    playlist = {"name": f"Datum {number}, {week['title']}", "tracks": tracks}
    return week | {
        "n": number,
        "key": pretty(week["key"]) + ("" if "minor" in week["key"] else " major"),
        "meter": meter,
        "chords": chords,
        "bars": position // meter,
        "travel": sum(c.get("travel", 0) for c in chords),
        "days": [(monday + timedelta(days=day)).isoformat() for day in range(7)],
        "listen": tracks,
        "link": share_link(playlist),
    }, problems


def share_link(playlist: dict) -> str:
    """The polyphony format, polyphony/docs/share-links.md: raw DEFLATE of JSON, as base64url in the fragment."""
    data = json.dumps(playlist, separators=(",", ":"), ensure_ascii=False).encode()
    deflate = zlib.compressobj(9, zlib.DEFLATED, -15)
    payload = base64.urlsafe_b64encode(deflate.compress(data) + deflate.flush()).decode().rstrip("=")
    return f"{POLYPHONY}#v1.{payload}"


# ---------------------------------------------------------------- scores

DURATIONS = {4: {4: "1", 3: "2.", 2: "2", 1: "4"}, 3: {3: "2."}, 2: {2: "2.", 1: "4."}}
TIME = {4: "4/4", 3: "3/4", 2: "6/8"}


def lily_note(name: str) -> str:
    octave = int(name[-1]) - 3
    sign = {"b": "f", "#": "s", "": ""}[name[1:-1]]
    return name[0].lower() + sign + ("'" * octave if octave > 0 else "," * -octave)


def spaced(text: str) -> str:
    """A thin space after each accidental. The signs are narrow and touch the next number."""
    return re.sub(r"([♭♯])(?=.)", "\\1\u2009", text)


def lily_staff(week: dict, hand: str, *, symbols: bool, numerals: bool) -> str:
    meter = week["meter"]
    per_line = 8 if len(week["chords"]) <= week["bars"] / 2 and week["bars"] >= 8 else 4
    if week["bars"] in (5, 6):
        per_line = 3
    out = []
    for chord in week["chords"]:
        notes = " ".join(lily_note(n["name"]) for n in chord["notes"] if n["hand"] == hand)
        marks = ""
        if symbols:
            marks += rf'^\markup \symbol "{spaced(chord["symbol"])}"'
        if numerals:
            marks += rf'_\markup \numeral "{spaced(chord["numeral"])}"'
        at, left = chord["start"], chord["beats"]
        while left:
            take = min(left, meter - at % meter)
            left -= take
            at += take
            body = f"<{notes}>" if notes else "s"
            out.append(f"{body}{DURATIONS[meter][take]}{marks}{'~' if left and notes else ''}")
            marks = ""
            if at % meter == 0:
                out.append(r"\break" if at // meter % per_line == 0 else r"\noBreak")
    return " ".join(out)


def lily_score(week: dict) -> str:
    time = rf"\numericTimeSignature \time {TIME[week['meter']]} \accidentalStyle modern"
    two_hands = any(n["hand"] == "right" for c in week["chords"] for n in c["notes"])
    left = lily_staff(week, "left", symbols=not two_hands, numerals=True)
    if two_hands:
        right = lily_staff(week, "right", symbols=True, numerals=False)
        music = rf"""\new PianoStaff <<
  \new Staff {{ {time} {right} \bar "|." }}
  \new Staff {{ \clef bass {time} {left} \bar "|." }}
>>"""
    else:
        music = rf'\new Staff {{ \clef bass {time} {left} \bar "|." }}'
    return rf"""\version "2.24.0"
\language "english"
#(define-markup-command (symbol layout props text) (string?)
  (interpret-markup layout props
    #{{ \markup \override #'(font-name . "STIX Two Text,STIX Two Math Semi-Bold") \abs-fontsize #10 #text #}}))
#(define-markup-command (numeral layout props text) (string?)
  (interpret-markup layout props
    #{{ \markup \override #'(font-name . "CommitMono,STIX Two Text") \abs-fontsize #5.6 #text #}}))
#(set-global-staff-size 14)
\paper {{
  page-breaking = #ly:one-page-breaking
  paper-width = 130\mm
  left-margin = {4 if two_hands else 1}\mm right-margin = 1\mm top-margin = 0.5\mm bottom-margin = 0.5\mm
  indent = 0 ragged-last = ##f ragged-right = ##f
  print-page-number = ##f tagline = ##f
  system-system-spacing.basic-distance = #11
  system-system-spacing.padding = #1.5
}}
\score {{
  {music}
  \layout {{
    \context {{ \Score \omit BarNumber \override SpacingSpanner.uniform-stretching = ##t }}
    \context {{ \Staff \override TextScript.outside-staff-priority = #100
      \override TextScript.outside-staff-padding = #0.7 \override TextScript.staff-padding = #2.2 }}
  }}
}}
"""


def engrave(weeks: list[dict]) -> None:
    folder = BUILD / "scores"
    folder.mkdir()
    # LilyPond sees the fonts of the repository only.
    fontconfig = folder / "fonts.conf"
    fontconfig.write_text(
        f"<fontconfig><dir>{ROOT / 'assets' / 'fonts'}</dir><cachedir>{folder / 'fontcache'}</cachedir></fontconfig>"
    )
    for week in weeks:
        (folder / f"{week['n']:02d}.ly").write_text(lily_score(week))
    result = subprocess.run(
        ["lilypond", "-dbackend=cairo", "--svg", "--loglevel=WARNING", *sorted(p.name for p in folder.glob("*.ly"))],
        cwd=folder,
        env=os.environ | {"FONTCONFIG_FILE": str(fontconfig)},
        capture_output=True,
        text=True,
        check=False,
    )
    if result.returncode or "warning" in result.stderr:
        sys.exit(f"music: lilypond failed\n{result.stderr}")


def main() -> None:
    source = tomllib.loads((ROOT / "book" / "weeks.toml").read_text())["week"]
    weeks, problems = [], []
    for number, record in enumerate(source, 1):
        week, found = read_week(record, number)
        weeks.append(week)
        problems += found
    if len(weeks) != 52:
        problems.append(f"{len(weeks)} weeks, not 52")
    if problems:
        sys.exit("music: " + "\nmusic: ".join(problems))
    (BUILD / "weeks.json").write_text(json.dumps(weeks, ensure_ascii=False))
    engrave(weeks)


if __name__ == "__main__":
    main()
