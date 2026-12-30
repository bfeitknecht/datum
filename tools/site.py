"""Write the static web edition into build/public/. tools/build.py calls this script.

index.html              the four issues, the 52 weeks and how to print
weeks/1.html … 52.html  one page for each week, with a player
sitemap.xml
"""

import hashlib
import json
import shutil
import tomllib
from datetime import date
from html import escape
from itertools import pairwise
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WEB = ROOT / "web"
BUILD = ROOT / "build"
PUBLIC = BUILD / "public"
ORIGIN = "https://datum.0xbf.ch"
SOURCE = "https://github.com/bfeitknecht/datum"

WEEKS: list[dict] = json.loads((BUILD / "weeks.json").read_text())
ISSUES: list[dict] = tomllib.loads((ROOT / "book" / "issues.toml").read_text())["issue"]
BLACK = {1, 3, 6, 8, 10}


def version() -> str:
    """A stamp for the asset URLs, so that a browser does not mix two builds."""
    digest = hashlib.sha256()
    for path in (WEB / "styles.css", WEB / "datum.js", BUILD / "datum.pdf"):
        digest.update(path.read_bytes())
    return digest.hexdigest()[:10]


V = version()


def esc(text: object) -> str:
    return escape(str(text), quote=True)


def issue_of(week: dict) -> int:
    return (week["n"] - 1) // 13 + 1


def dates(week: dict) -> str:
    first, last = (date.fromisoformat(week["days"][i]) for i in (0, -1))
    start = f"{first.day}" if first.month == last.month else f"{first.day} {first:%b}"
    return f"{start}–{last.day} {last:%b}"


# ---------------------------------------------------------------- pictures, the same as in book/theme.typ


def voices(week: dict, width: int, height: int, fit: str = "xMidYMid") -> str:
    """The voices of a progression. Time goes right, pitch goes up. A voice moves at 45 degrees when there is room."""
    chords = week["chords"]
    total = sum(c["beats"] for c in chords)
    midi = [n["midi"] for c in chords for n in c["notes"]]
    # The two closest voices decide how thick the lines can be.
    near = min(1.9, *(b["midi"] - a["midi"] for c in chords for a, b in pairwise(c["notes"])))
    thick = min(height / (max(midi) - min(midi) + near) * near * 0.68, width * 0.06)
    step = (height - thick) / (max(midi) - min(midi))

    def y(note: dict) -> float:
        return (max(midi) - note["midi"]) * step + thick / 2

    lines = []
    for voice in range(max(len(c["notes"]) for c in chords)):
        own = [c["notes"][voice] if voice < len(c["notes"]) else None for c in chords]
        points: list[tuple[float, float]] = []
        for chord, note, following in zip(chords, own, [*own[1:], None], strict=True):
            if not note:
                continue
            left, right = (width * b / total for b in (chord["start"], chord["start"] + chord["beats"]))
            points.append((left, y(note)))
            if following:
                rise = abs(following["midi"] - note["midi"]) * step
                points.append((right - min(rise, (right - left) * 0.7), y(note)))
            if following and following["hand"] == note["hand"]:
                continue
            points.append((right, y(following or note)))
            path = " ".join(f"{px:.1f},{py:.1f}" for px, py in points)
            # A line of the ground colour keeps two close voices apart.
            gap = thick + min(step * near * 0.24, width * 0.014)
            lines.append(f'<polyline class="gap" stroke-width="{gap:.1f}" points="{path}"/>')
            lines.append(f'<polyline class="{note["hand"]}" stroke-width="{thick:.1f}" points="{path}"/>')
            points = []
    return f'<svg class="voices" viewBox="0 0 {width} {height}" preserveAspectRatio="{fit}" aria-hidden="true">{"".join(lines)}</svg>'


def keyboard_svg(chord: dict, low: int, high: int) -> str:
    hit = {n["midi"]: n["hand"] for n in chord["notes"]}
    whites = [m for m in range(low, high + 1) if m % 12 not in BLACK]
    parts = []

    def key(midi: int, x: float, w: float, h: float, colour: str) -> None:
        state = hit.get(midi, colour)
        parts.append(f'<rect class="key key--{state}" x="{x:.1f}" y="0.5" width="{w}" height="{h}"/>')

    for i, midi in enumerate(whites):
        key(midi, i * 10 + 0.5, 10, 46, "white")
    for midi in range(low, high + 1):
        if midi % 12 in BLACK:
            key(midi, sum(m < midi for m in whites) * 10 - 2.8, 6.6, 28, "black")
    names = " ".join(n["name"].rstrip("0123456789").replace("b", "♭").replace("#", "♯") for n in chord["notes"])
    return (
        f'<svg class="keyboard" viewBox="0 0 {len(whites) * 10 + 1} 47" role="img" '
        f'aria-label="{esc(chord["symbol"])}, {names}">{"".join(parts)}</svg><small>{names}</small>'
    )


def shapes(week: dict) -> str:
    """One card for each different voicing. The player marks the card that sounds."""
    midi = [n["midi"] for c in week["chords"] for n in c["notes"]]
    low, high = min(midi), max(midi)
    while low % 12 not in (0, 5):
        low -= 1
    while high % 12 not in (4, 11):
        high += 1
    cards: dict[tuple, str] = {}
    for chord in week["chords"]:
        identity = (chord["symbol"], *(n["midi"] for n in chord["notes"]))
        if identity not in cards:
            cards[identity] = (
                f'<li id="shape-{len(cards)}"><b>{esc(chord["symbol"])}</b>{keyboard_svg(chord, low, high)}</li>'
            )
        chord["shape"] = list(cards).index(identity)
    return f'<ol class="shapes">{"".join(cards.values())}</ol>'


# ---------------------------------------------------------------- pages


def colours(issue: dict) -> str:
    return f'style="--ground: {issue["ground"]}; --right: {issue["right"]}"'


def shell(title: str, body: str, *, path: str, here: str, issue: int, description: str) -> str:
    return f"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{esc(title)}</title>
<meta name="description" content="{esc(description)}">
<meta name="theme-color" content="{ISSUES[issue - 1]["ground"]}">
<meta property="og:title" content="{esc(title)}">
<meta property="og:description" content="{esc(description)}">
<meta property="og:type" content="website">
<meta property="og:url" content="{ORIGIN}/{path}">
<meta property="og:image" content="{ORIGIN}/cover-{issue}.png">
<link rel="canonical" href="{ORIGIN}/{path}">
<link rel="icon" href="{here}icon.svg" type="image/svg+xml">
<link rel="preload" href="{here}fonts/InstrumentSans-Regular.woff2" as="font" type="font/woff2" crossorigin>
<link rel="preload" href="{here}fonts/InstrumentSans-SemiBold.woff2" as="font" type="font/woff2" crossorigin>
<link rel="stylesheet" href="{here}styles.css?v={V}">
</head>
<body {colours(ISSUES[issue - 1])}>
<a class="skip" href="#main">Skip to content</a>
{body}
<script src="{here}datum.js?v={V}" defer></script>
</body>
</html>
"""


def index() -> str:
    sections = []
    for number, issue in enumerate(ISSUES, 1):
        own = [w for w in WEEKS if issue_of(w) == number]
        cards = "".join(
            f'<a class="card" href="weeks/{w["n"]}.html" data-monday="{w["days"][0]}">'
            f"<b>{w['n']}<br>{esc(w['title'])}</b>{voices(w, 300, 230)}</a>"
            for w in own
        )
        sections.append(f"""<section {colours(issue)} id="issue-{number}">
<header class="issue"><h2>{number}<br>{esc(issue["name"])}</h2>
<p>{esc(issue["goal"])}</p>
<a href="datum-{number}.pdf?v={V}">Booklet {number}, PDF</a></header>
<div class="wall">{cards}</div>
</section>""")
    covers = "".join(
        f'<a href="datum-{n}.pdf?v={V}"><img src="cover-{n}.png?v={V}" width="641" height="909" loading="lazy" '
        f'alt="Booklet {n}, {esc(issue["name"])}"></a>'
        for n, issue in enumerate(ISSUES, 1)
    )
    body = f"""<main id="main">
<header class="hero"><h1>Datum</h1>
<div class="hero__text"><p>Jazz piano 2027</p>
<p>One progression a week, written out for the hands.</p>
<p><a id="now" href="weeks/1.html">Open week 1</a><br><a href="#print">Print the booklets</a></p></div>
{voices(WEEKS[11], 1600, 620, "xMinYMid slice")}</header>
{"".join(sections)}
<section class="print" id="print">
<h2>Print</h2>
<div class="covers">{covers}</div>
<div class="steps">
<p>Take one issue. It has 13 weeks on 8 sheets of A4.</p>
<p>Print on both sides at 100 %. Flip on the short edge.</p>
<p>Fold the stack in the middle. Staple it twice on the fold.</p>
<p>For a screen, take <a href="datum.pdf?v={V}">all 128 pages in one PDF</a>. The <a href="{SOURCE}">source</a> is open.</p>
</div>
</section>
</main>"""
    return shell(
        "Datum 2027, a year of jazz piano",
        body,
        path="",
        here="",
        issue=1,
        description="A year of jazz piano. One progression a week, written out for the hands.",
    )


def week_page(week: dict) -> str:
    n = week["n"]
    issue = issue_of(week)
    low, high = week["tempo"]
    cards = shapes(week)

    def lines(items: list[str]) -> str:
        return "".join(f"<p>{esc(item)}</p>" for item in items)

    around = "".join(
        f'<a href="{m}.html" id="{name}" {colours(ISSUES[issue_of(WEEKS[m - 1]) - 1])}><small>{label}</small>'
        f"<b>{m}<br>{esc(WEEKS[m - 1]['title'])}</b></a>"
        for m, name, label in ((n - 1, "previous", "Previous"), (n + 1, "next", "Next"))
        if 1 <= m <= len(WEEKS)
    )
    listen = "".join(f"<p><b>{esc(t['artist'])}</b><br>{esc(t['title'])}</p>" for t in week["listen"])
    data = [
        {"start": c["start"], "beats": c["beats"], "shape": c["shape"], "bass": c["bass"]}
        | {"notes": [m["midi"] for m in c["notes"]]}
        for c in week["chords"]
    ]
    payload = json.dumps({"meter": week["meter"], "chords": data}, separators=(",", ":"))
    body = f"""<main id="main" class="spread">
<div class="poster">
<header><h1>{n}<br>{esc(week["title"])}</h1>
<p><a href="../index.html">Datum</a><br>{dates(week)}<br>{esc(week["key"])}<br>{week["bars"]} bars</p></header>
<div class="stage">{voices(week, 600, 480, "none")}<i class="playhead" hidden></i></div>
<form class="player" id="player" hidden>
<button type="button" id="play">Play</button>
<label>Tempo <input type="range" id="tempo" min="{low}" max="{high}" value="{low}" step="2"><output for="tempo">{low}</output></label>
<label><input type="checkbox" id="bass" checked> Bass</label>
<label><input type="checkbox" id="click"> Click</label>
</form>
</div>
<article class="lesson">
<p class="idea">{esc(week["idea"])}</p>
<div class="score"><img src="../scores/{n:02d}.svg?v={V}" alt="Score of {esc(" ".join(c["symbol"] for c in week["chords"]))}"></div>
{cards}
<section><h2>Voices</h2><div>{lines(week["moves"])}</div></section>
<section><h2>Practice</h2><div>{lines(week["practice"])}<p>{esc(week["feel"])}, {low} to {high} beats per minute.</p></div></section>
<section><h2>Tunes</h2><div>{lines(week["tunes"])}</div></section>
<section><h2>Listen</h2><div>{listen}<p><a href="{esc(week["link"])}">Open in polyphony</a></p></div></section>
<nav class="around" aria-label="Weeks">{around}</nav>
</article>
</main>
<script type="application/json" id="music">{payload}</script>"""
    return shell(
        f"{n} {week['title']}, Datum 2027",
        body,
        path=f"weeks/{n}.html",
        here="../",
        issue=issue,
        description=week["idea"],
    )


def main() -> None:
    for name in ("weeks", "scores", "fonts"):
        (PUBLIC / name).mkdir(parents=True, exist_ok=True)
    (PUBLIC / "index.html").write_text(index())
    for week in WEEKS:
        (PUBLIC / "weeks" / f"{week['n']}.html").write_text(week_page(week))
    urls = ["", *(f"weeks/{w['n']}.html" for w in WEEKS)]
    entries = "".join(f"<url><loc>{ORIGIN}/{url}</loc></url>" for url in urls)
    (PUBLIC / "sitemap.xml").write_text(
        f'<?xml version="1.0" encoding="utf-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">{entries}</urlset>'
    )
    for path in (*WEB.iterdir(), *BUILD.glob("*.pdf")):
        shutil.copy(path, PUBLIC)
    for number, path in enumerate(sorted(BUILD.glob("cover-*.png")), 1):
        shutil.copy(path, PUBLIC / f"cover-{number}.png")
    for path in (BUILD / "scores").glob("*.svg"):
        shutil.copy(path, PUBLIC / "scores")
    for path in (ROOT / "assets" / "fonts").glob("*.woff2"):
        shutil.copy(path, PUBLIC / "fonts")


if __name__ == "__main__":
    main()
