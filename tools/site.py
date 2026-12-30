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
    for path in (WEB / "styles.css", WEB / "player.js", BUILD / "datum.pdf"):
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
    return f"{start}–{last.day} {last:%b %Y}"


# ---------------------------------------------------------------- pictures, the same as in book/theme.typ


def voices_svg(week: dict) -> str:
    """The voices of a progression: time goes right, pitch goes up. White is the right hand."""
    chords = week["chords"]
    total = sum(c["beats"] for c in chords)
    midi = [n["midi"] for c in chords for n in c["notes"]]
    width, step, thick = 240, 6, 5
    height = (max(midi) - min(midi) + 1) * step
    slant = min(width / total * 0.7, 8)
    shapes = []
    for voice in range(max(len(c["notes"]) for c in chords)):
        line: list[tuple[float, float]] = []
        for i, chord in enumerate(chords):
            if voice >= len(chord["notes"]):
                continue
            note = chord["notes"][voice]
            following = chords[i + 1]["notes"][voice : voice + 1] if i + 1 < len(chords) else []
            left, right = (width * b / total for b in (chord["start"], chord["start"] + chord["beats"]))
            y = (max(midi) - note["midi"]) * step
            line += [(left, y), (right - slant if following else right, y)]
            if following and following[0]["hand"] == note["hand"]:
                continue
            if following:
                line.append((right, (max(midi) - following[0]["midi"]) * step))
            outline = [*line, *((px, py + thick) for px, py in reversed(line))]
            points = " ".join(f"{px:.1f},{py:.1f}" for px, py in outline)
            colour = ' class="voice--right"' if note["hand"] == "right" else ""
            shapes.append(f'<polygon{colour} points="{points}"/>')
            line = []
    return (
        f'<svg class="voices" viewBox="0 0 {width} {height}" preserveAspectRatio="none" '
        f'aria-hidden="true">{"".join(shapes)}</svg>'
    )


def keyboard_svg(chord: dict, low: int, high: int) -> str:
    hit = {n["midi"]: n["hand"] for n in chord["notes"]}
    whites = [m for m in range(low, high + 1) if m % 12 not in BLACK]
    parts = []

    def key(midi: int, x: float, w: float, h: float, colour: str) -> None:
        state = "hit" if midi in hit else colour
        parts.append(f'<rect class="key key--{state}" x="{x:.1f}" y="0.5" width="{w}" height="{h}"/>')
        if hit.get(midi) == "right":
            parts.append(f'<circle cx="{x + w / 2:.1f}" cy="{h - w * 0.55:.1f}" r="{w * 0.3:.1f}"/>')

    for i, midi in enumerate(whites):
        key(midi, i * 10 + 0.5, 10, 46, "white")
    for midi in range(low, high + 1):
        if midi % 12 in BLACK:
            key(midi, sum(m < midi for m in whites) * 10 - 2.8, 6.6, 28, "black")
    names = " ".join(n["name"].rstrip("0123456789").replace("b", "♭").replace("#", "♯") for n in chord["notes"])
    return (
        f'<svg class="keyboard" viewBox="0 0 {len(whites) * 10 + 1} 47" role="img" '
        f'aria-label="{esc(chord["symbol"])}: {names}">{"".join(parts)}</svg><span class="mono">{names}</span>'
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
                f'<li class="shape" id="shape-{len(cards)}"><b class="shape__name">{esc(chord["symbol"])}</b>'
                f"{keyboard_svg(chord, low, high)}</li>"
            )
        chord["shape"] = list(cards).index(identity)
    return f'<ol class="shapes">{"".join(cards.values())}</ol>'


# ---------------------------------------------------------------- pages


def shell(title: str, body: str, *, path: str, here: str, issue: int, description: str, script: str = "") -> str:
    return f"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{esc(title)}</title>
<meta name="description" content="{esc(description)}">
<meta property="og:title" content="{esc(title)}">
<meta property="og:description" content="{esc(description)}">
<meta property="og:type" content="website">
<meta property="og:url" content="{ORIGIN}/{path}">
<meta property="og:image" content="{ORIGIN}/cover-{issue}.png">
<link rel="canonical" href="{ORIGIN}/{path}">
<link rel="icon" href="{here}icon.svg" type="image/svg+xml">
<link rel="preload" href="{here}fonts/archivo-expanded-900.woff2" as="font" type="font/woff2" crossorigin>
<link rel="stylesheet" href="{here}styles.css?v={V}">
</head>
<body style="--accent: {ISSUES[issue - 1]["ink"]}">
<a class="skip" href="#main">Skip to content</a>
{body}
<footer class="foot">
<span>Datum 2027</span>
<a href="{here}datum.pdf?v={V}">PDF</a>
<a href="{here}index.html#print">Print</a>
<a href="{SOURCE}">Source</a>
</footer>
{script}
</body>
</html>
"""


def index() -> str:
    sections = []
    for number, issue in enumerate(ISSUES, 1):
        own = [w for w in WEEKS if issue_of(w) == number]
        cards = "".join(
            f'<a class="card" href="weeks/{w["n"]}.html" data-monday="{w["days"][0]}">{voices_svg(w)}'
            f'<span class="card__n">{w["n"]:02d}</span><b class="card__title">{esc(w["title"])}</b>'
            f'<span class="mono">{esc(w["key"])}</span></a>'
            for w in own
        )
        sections.append(f"""<section class="issue" style="--accent: {issue["ink"]}" id="issue-{number}">
<header class="issue__head"><span class="issue__n">{number}</span>
<div><h2>{esc(issue["name"])}</h2><p class="lead">{esc(issue["deck"])}. {esc(issue["goal"])}</p>
<a class="button" href="datum-{number}.pdf?v={V}">Print booklet {number}</a></div></header>
<div class="cards">{cards}</div>
</section>""")
    covers = "".join(
        f'<a href="datum-{n}.pdf?v={V}"><img src="cover-{n}.png?v={V}" width="641" height="909" loading="lazy" '
        f'alt="Booklet {n}: {esc(issue["name"])}"></a>'
        for n, issue in enumerate(ISSUES, 1)
    )
    body = f"""<main id="main">
<header class="hero"><h1>Datum</h1>
<div class="hero__row"><p class="lead">52 weeks of jazz piano for 2027. One progression a week, written out for the hands:
voicings, keyboards, practice, tunes and records. Four booklets to print, or play it here.</p>
<nav class="buttons" aria-label="Start"><a class="button button--ink" id="now" href="weeks/1.html">Start with week 1</a>
<a class="button" href="#print">Print it</a></nav></div></header>
{"".join(sections)}
<section class="print" id="print"><h2>Print it</h2>
<div class="covers">{covers}</div>
<ol class="steps">
<li>Choose a booklet. Each one has 8 sheets of A4 for 13 weeks.</li>
<li>Print on both sides, <b>flip on the short edge</b>, at 100 %.</li>
<li>Fold the stack in the middle. Staple it twice on the fold.</li>
</ol>
<p>For the screen or a tablet: <a href="datum.pdf?v={V}">all 128 pages as A5</a>.</p>
</section>
</main>"""
    script = f'<script src="player.js?v={V}" defer></script>'
    return shell(
        "Datum 2027: a year of jazz piano",
        body,
        path="",
        here="",
        issue=1,
        description="52 weeks of jazz piano for 2027: one progression a week, with voicings, practice, tunes and records.",
        script=script,
    )


def ordered(items: list[str]) -> str:
    return f'<ol class="points">{"".join(f"<li>{esc(item)}</li>" for item in items)}</ol>'


def week_page(week: dict) -> str:
    n = week["n"]
    low, high = week["tempo"]
    cards = shapes(week)
    links = [(n - 1, "←"), (n + 1, "→")]
    pager = "".join(
        f'<a href="{m}.html" aria-label="Week {m}: {esc(WEEKS[m - 1]["title"])}">{arrow}</a>'
        for m, arrow in links
        if 1 <= m <= len(WEEKS)
    )
    tunes = "".join(f"<li>{esc(tune)}</li>" for tune in week["tunes"])
    listen = "".join(f"<li>{esc(t['title'])}<br><span>{esc(t['artist'])}</span></li>" for t in week["listen"])
    data = [
        {
            "start": c["start"],
            "beats": c["beats"],
            "shape": c["shape"],
            "bass": c["bass"],
            "notes": [m["midi"] for m in c["notes"]],
        }
        for c in week["chords"]
    ]
    body = f"""<header class="bar"><a href="../index.html">Datum</a><span>Week {n:02d}</span>
<span class="bar__wide">{dates(week)}</span><span>{esc(week["key"])}</span><nav aria-label="Weeks">{pager}</nav></header>
<main id="main">
<h1 class="title">{esc(week["title"])}</h1>
<div class="stage">{voices_svg(week)}<i class="stage__now" hidden></i></div>
<form class="player" id="player" hidden>
<button class="button button--ink" type="button" id="play">Play</button>
<label>Tempo <input type="range" id="tempo" min="{low}" max="{high}" value="{low}" step="2"><output for="tempo">{low}</output></label>
<label><input type="checkbox" id="bass" checked> Bass</label>
<label><input type="checkbox" id="click"> Click</label>
</form>
<div class="score"><img src="../scores/{n:02d}.svg?v={V}" alt="Score: {esc(" ".join(c["symbol"] for c in week["chords"]))}"></div>
{cards}
<p class="legend mono"><i class="swatch"></i> Left hand <i class="swatch swatch--right"></i> Right hand</p>
<section class="idea"><p>{esc(week["idea"])}</p><span aria-hidden="true">{n:02d}</span></section>
<div class="columns">
<section><h2>How it moves</h2>{ordered(week["moves"])}</section>
<section><h2>Practise</h2><p class="mono">{esc(week["feel"])} · {low} to {high}</p>{ordered(week["practice"])}</section>
<section><h2>Play it in</h2><ul class="list">{tunes}</ul></section>
<section><h2>Listen</h2><ul class="list">{listen}</ul>
<a class="button" href="{esc(week["link"])}">Open in polyphony</a></section>
</div>
</main>"""
    payload = json.dumps({"meter": week["meter"], "chords": data}, separators=(",", ":"))
    script = (
        f'<script type="application/json" id="music">{payload}</script><script src="../player.js?v={V}" defer></script>'
    )
    return shell(
        f"Week {n:02d}: {week['title']} · Datum 2027",
        body,
        path=f"weeks/{n}.html",
        here="../",
        issue=issue_of(week),
        description=week["idea"],
        script=script,
    )


def main() -> None:
    (PUBLIC / "weeks").mkdir(parents=True)
    (PUBLIC / "scores").mkdir()
    (PUBLIC / "fonts").mkdir()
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
