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
    return f"{start}–{last.day} {last:%b %Y}"


# ---------------------------------------------------------------- pictures, the same as in book/theme.typ


def voices(week: dict) -> str:
    """The voices of a progression. Time goes right, pitch goes up. Each voice is an animal, white in the right hand."""
    chords = week["chords"]
    total = sum(c["beats"] for c in chords)
    midi = [n["midi"] for c in chords for n in c["notes"]]
    width, step, thick = 240, 6, 5
    height = (max(midi) - min(midi) + 1) * step
    slant = min(width / total * 0.7, 8)
    animals = []
    for voice in range(max(len(c["notes"]) for c in chords)):
        line: list[tuple[float, float]] = []
        shapes = []
        own = [c["notes"][voice] if voice < len(c["notes"]) else None for c in chords]
        for i, (chord, note) in enumerate(zip(chords, own, strict=True)):
            if not note:
                continue
            following = own[i + 1] if i + 1 < len(own) else None
            left, right = (width * b / total for b in (chord["start"], chord["start"] + chord["beats"]))
            y = (max(midi) - note["midi"]) * step
            line += [(left if i else -4, y), (right - slant if following else right, y)]
            if following and following["hand"] == note["hand"]:
                continue
            if following:
                line.append((right, (max(midi) - following["midi"]) * step))
            points = " ".join(f"{px:.1f},{py:.1f}" for px, py in [*line, *((x, y + thick) for x, y in reversed(line))])
            shapes.append(f'<polygon class="hand--{note["hand"]}" points="{points}"/>')
            line = []
        head = ""
        last = own[-1]
        if last:
            asleep = len({n["midi"] if n else None for n in own}) == 1
            top = ((max(midi) - last["midi"]) * step + thick / 2) / height * 100
            size = thick * 1.6 / height * 100
            head = (
                f'<i class="head hand--{last["hand"]}{" head--asleep" if asleep else ""}" '
                f'style="top:{top:.2f}%;height:{size:.2f}%"><b class="eye"></b></i>'
            )
        moves = [int(bool(a and b and a["midi"] != b["midi"])) for a, b in zip([None, *own], own, strict=False)]
        animals.append(
            f'<div class="voice" style="--voice:{voice}" data-moves="{"".join(map(str, moves))}">'
            f'<svg viewBox="0 0 {width} {height}" preserveAspectRatio="none">{"".join(shapes)}</svg>{head}</div>'
        )
    return f'<div class="voices" aria-hidden="true">{"".join(animals)}</div>'


def mathml(week: dict) -> str:
    """The voicing matrix and the travel of the hands, as in the book."""
    chords = week["chords"]
    low = min(c["notes"][0]["midi"] for c in chords)
    rows = "".join(
        "<mtr>"
        + "".join(
            f"<mtd><mn>{c['notes'][voice]['midi'] - low}</mn></mtd>"
            if voice < len(c["notes"])
            else "<mtd><mo>·</mo></mtd>"
            for c in chords
        )
        + "</mtr>"
        for voice in reversed(range(max(len(c["notes"]) for c in chords)))
    )
    column = "<msub><mi>v</mi><mi>i</mi></msub>"
    following = "<msub><mi>v</mi><mrow><mi>i</mi><mo>+</mo><mn>1</mn></mrow></msub>"
    norm = f"<msub><mrow><mo>‖</mo>{following}<mo>−</mo>{column}<mo>‖</mo></mrow><mn>1</mn></msub>"
    start = "<mrow><mi>i</mi><mo>=</mo><mn>1</mn></mrow>"
    return f"""<div class="scroll"><math display="block"><mi>V</mi><mo>=</mo>
<mrow><mo>(</mo><mtable>{rows}</mtable><mo>)</mo></mrow></math></div>
<p>Each column <math>{column}</math> is a chord, in half steps above the lowest note.
In {week["bars"]} bars the hands travel</p>
<div class="qed"><math display="block"><munderover><mo>∑</mo>{start}<mn>{len(chords) - 1}</mn></munderover>
{norm}<mo>=</mo><mn>{week["travel"]}</mn><mtext>&nbsp;half steps.</mtext></math><span>∎</span></div>"""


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
                f'<li class="shape" id="shape-{len(cards)}"><b>{esc(chord["symbol"])}</b>'
                f"{keyboard_svg(chord, low, high)}</li>"
            )
        chord["shape"] = list(cards).index(identity)
    return f'<ol class="shapes">{"".join(cards.values())}</ol>'


# ---------------------------------------------------------------- pages


def shell(title: str, body: str, *, path: str, here: str, issue: int, description: str, music: str = "") -> str:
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
<link rel="preload" href="{here}fonts/STIXTwoText-Regular.woff2" as="font" type="font/woff2" crossorigin>
<link rel="preload" href="{here}fonts/CommitMono-400-Regular.woff2" as="font" type="font/woff2" crossorigin>
<link rel="stylesheet" href="{here}styles.css?v={V}">
</head>
<body style="--accent: {ISSUES[issue - 1]["ink"]}">
<a class="skip" href="#main">Skip to content</a>
{body}
{music}<script src="{here}datum.js?v={V}" defer></script>
</body>
</html>
"""


def index() -> str:
    sections = []
    for number, issue in enumerate(ISSUES, 1):
        own = [w for w in WEEKS if issue_of(w) == number]
        cards = "".join(
            f'<a class="card" href="weeks/{w["n"]}.html" data-monday="{w["days"][0]}">'
            f'<span class="card__stage">{voices(w)}</span>'
            f'<span class="card__title"><span class="soft">§{w["n"]}</span> {esc(w["title"])}</span>'
            f'<span class="mono">{esc(w["key"])}</span></a>'
            for w in own
        )
        sections.append(f"""<section style="--accent: {issue["ink"]}" id="issue-{number}">
<header class="issue__head"><h2><span class="soft">{number}</span> {esc(issue["name"])}</h2>
<p><b>Theorem.</b> <em>{esc(issue["goal"])}</em></p>
<p class="mono"><a href="datum-{number}.pdf?v={V}">datum-{number}.pdf</a></p></header>
<div class="cards">{cards}</div>
</section>""")
    covers = "".join(
        f'<a href="datum-{n}.pdf?v={V}"><img src="cover-{n}.png?v={V}" width="641" height="909" loading="lazy" '
        f'alt="Booklet {n}, {esc(issue["name"])}"></a>'
        for n, issue in enumerate(ISSUES, 1)
    )
    body = f"""<main id="main">
<header class="hero" data-field="7"><canvas class="field" aria-hidden="true"></canvas>
<div class="window"><span class="window__name">datum 2027</span>
<h1>Datum</h1>
<p>A year of jazz piano. One progression a week, written out for the hands, with a proof, three exercises and
something to listen to.</p>
<p class="mono"><a id="now" href="weeks/1.html">open week 1</a> <a href="#print">print</a></p></div>
<div class="hero__voices">{voices(WEEKS[41])}</div></header>
{"".join(sections)}
<section class="print" id="print">
<h2>Print</h2>
<div class="covers">{covers}</div>
<p><b>Algorithm</b> (Booklet).</p>
<ol class="exercises">
<li>Take one issue. It has 13 weeks on 8 sheets of A4.</li>
<li>Print on both sides at 100 %, and flip on the short edge.</li>
<li>Fold the stack in the middle and staple it twice on the fold.</li>
</ol>
<p>For a screen, there is <a href="datum.pdf?v={V}">one file with all 128 pages</a>.</p>
</section>
</main>
<footer class="status"><span>datum</span><span class="status__keys"><a href="{SOURCE}">source</a></span></footer>"""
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
    windows = "".join(
        f'<a href="{m}.html" title="{esc(WEEKS[m - 1]["title"])}"{" aria-current=page" if m == n else ""}>{m}</a>'
        for m in range(13 * issue - 12, 13 * issue + 1)
    )
    ends = "".join(
        f'<a href="{m}.html" id="{name}" aria-label="Week {m}, {esc(WEEKS[m - 1]["title"])}">{key}</a>'
        for m, name, key in ((n - 1, "previous", "h ←"), (n + 1, "next", "→ l"))
        if 1 <= m <= len(WEEKS)
    )
    proof = " ".join(f"({'i' * i}) {esc(move)}" for i, move in enumerate(week["moves"], 1))
    exercises = "".join(f'<li data-n="{n}.{i}">{esc(item)}</li>' for i, item in enumerate(week["practice"], 1))
    tunes = "".join(f"<li>{esc(tune)}</li>" for tune in week["tunes"])
    listen = "".join(
        f"<li>[{i}] {esc(t['artist'])}, <em>{esc(t['title'])}</em></li>" for i, t in enumerate(week["listen"], 1)
    )
    data = [
        {"start": c["start"], "beats": c["beats"], "shape": c["shape"], "bass": c["bass"]}
        | {"notes": [m["midi"] for m in c["notes"]]}
        for c in week["chords"]
    ]
    total = sum(c["beats"] for c in week["chords"])
    travel = "".join(
        f'<span style="left:calc((100% - var(--head)) * {c["start"] / total:.4f})">Δ{c["travel"]}</span>'
        for c in week["chords"][1:]
    )
    body = f"""<main id="main">
<header class="top"><p class="mono"><a href="../index.html">datum</a><span>{dates(week)}</span>
<span>{esc(week["key"])}, {week["bars"]} bars</span></p>
<h1><span class="soft">§{n}</span> {esc(week["title"])}</h1></header>
<div class="stage" data-field="{n}"><canvas class="field" aria-hidden="true"></canvas>{voices(week)}
<i class="stage__now" hidden></i></div>
<div class="travel mono" aria-hidden="true">{travel}</div>
<form class="player mono" id="player" hidden>
<button type="button" id="play">play</button>
<label>♩ <input type="range" id="tempo" min="{low}" max="{high}" value="{low}" step="2"><output for="tempo">{low}</output></label>
<label><input type="checkbox" id="bass" checked><span>bass</span></label>
<label><input type="checkbox" id="click"><span>click</span></label>
</form>
<div class="scroll score"><img src="../scores/{n:02d}.svg?v={V}" alt="Score of {esc(" ".join(c["symbol"] for c in week["chords"]))}"></div>
{cards}
<div class="text">
<p class="proposition"><b>Proposition {n}.</b> <em>{esc(week["idea"])}</em></p>
<p><em>Proof.</em> {proof}</p>
{mathml(week)}
<h2>Exercises.</h2><ol class="exercises">{exercises}</ol>
<p class="mono soft">{esc(week["feel"].lower())}, ♩ {low} → {high}</p>
<div class="pair"><section><h2>Corollaries.</h2><ul>{tunes}</ul></section>
<section><h2>References.</h2><ul>{listen}</ul>
<p class="mono"><a href="{esc(week["link"])}">open in polyphony</a></p></section></div>
</div>
</main>
<nav class="status" aria-label="Weeks"><span class="status__weeks">{windows}</span>
<span class="status__keys">{ends}</span></nav>"""
    payload = json.dumps({"meter": week["meter"], "chords": data}, separators=(",", ":"))
    return shell(
        f"§{n} {week['title']}, Datum 2027",
        body,
        path=f"weeks/{n}.html",
        here="../",
        issue=issue,
        description=week["idea"],
        music=f'<script type="application/json" id="music">{payload}</script>\n',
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
