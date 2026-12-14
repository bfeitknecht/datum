#!/usr/bin/env python3
"""Generate the static site from `web/data.json` + the facsimile pages.

Typst writes the book; the web edition is compiled from the same JSON export, so there is
one source of truth and no second typesetting engine to keep in sync. The output is plain
HTML with no runtime framework: `styles.css` holds the design, `reader.js` the flip book.

    tools/build.py web   # book → pages → site
    python3 tools/site.py

Pages produced:
    index.html            the cover, the chapters, the 52 cards
    weeks/1.html … 52.html one page per week, in full
    reader.html           the facsimile flip book
    print.html            how to print the PDF
    sitemap.xml
"""
from __future__ import annotations

import hashlib
import json
import shutil
from datetime import date, timedelta
from html import escape
from pathlib import Path

import segno

ROOT = Path(__file__).resolve().parent.parent
WEB = ROOT / "web"
PUBLIC = ROOT / "build" / "public"

DATA = json.loads((WEB / "data.json").read_text())
WEEKS: list[dict] = DATA["weeks"]
CHAPTERS: list[dict] = DATA["chapters"]
PAGES: list[dict] = json.loads((WEB / "pages.json").read_text()) if (WEB / "pages.json").exists() else []

ORIGIN = "https://datum.example.org"
LISTEN_URL = "https://music.lab86.io/"

HUE = ("fluoro", "cobalt", "sun", "mint", "pink")


def asset_version() -> str:
    """A short stamp of everything the browser must not keep from an older build.

    Page images keep their names (`page-033.webp`) between builds, so a browser that has
    one cached will not fetch the new one without help. Every asset URL the site emits is
    suffixed with this stamp, which changes whenever the pages, styles, scripts or data do.
    """
    h = hashlib.sha1()
    paths = [
        WEB / "styles.css",
        WEB / "reader.js",
        WEB / "data.js",
        WEB / "pages.json",
        ROOT / "build" / "datum.pdf",
    ]
    for p in paths:
        if p.exists():
            h.update(p.read_bytes())
    return h.hexdigest()[:10]


V = asset_version()


def pad2(n: int) -> str:
    return f"{n:02d}"


def esc(s: object) -> str:
    return escape(str(s), quote=True)


def hue(chapter: int) -> str:
    return HUE[(chapter - 1) % len(HUE)]


# ---------------------------------------------------------------- pagination
def page_numbers() -> tuple[dict[int, int], dict[int, int]]:
    """Where each week and chapter starts in the print PDF (1-based).

    Seven front-matter pages (cover, title, how to read, two planner pages, the map, the
    circle), then for every chapter an opener and its weeks.
    """
    page, last = 7, 0
    week_at: dict[int, int] = {}
    chapter_at: dict[int, int] = {}
    for w in WEEKS:
        if w["chapter"] != last:
            page += 1
            chapter_at[w["chapter"]] = page
            last = w["chapter"]
        page += 1
        week_at[w["n"]] = page
    return week_at, chapter_at


WEEK_PAGE, CHAPTER_PAGE = page_numbers()



# ---------------------------------------------------------------- notes strip
# The book prints a staff strip under each progression: the chord roots, in order, on a
# treble and a bass staff with real clefs (Bravura). The screen edition draws the same
# strip as an SVG with the same font, so the two editions match note for note.

LETTER_INDEX = {"C": 0, "D": 1, "E": 2, "F": 3, "G": 4, "A": 5, "B": 6}
LETTER_PC = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
FLAT_KEYS = {"F", "Bb", "Eb", "Ab", "Db", "Gb"}
SHARP_SPELL = {0: ("C", 0), 1: ("C", 1), 2: ("D", 0), 3: ("D", 1), 4: ("E", 0), 5: ("F", 0),
               6: ("F", 1), 7: ("G", 0), 8: ("G", 1), 9: ("A", 0), 10: ("A", 1), 11: ("B", 0)}
FLAT_SPELL = {0: ("C", 0), 1: ("D", -1), 2: ("D", 0), 3: ("E", -1), 4: ("E", 0), 5: ("F", 0),
              6: ("G", -1), 7: ("G", 0), 8: ("A", -1), 9: ("A", 0), 10: ("B", -1), 11: ("B", 0)}
GLYPH_CLEF_TREBLE = "&#xE050;"
GLYPH_CLEF_BASS = "&#xE062;"
GLYPH_NOTE = "&#xE0A4;"
GLYPH_SHARP = "&#xE262;"
GLYPH_FLAT = "&#xE260;"


def _root_pc(chord: dict) -> int:
    root = str(chord["root"]).replace("♭", "b").replace("♯", "#")
    pc = LETTER_PC[root[0]]
    if root.endswith("b"):
        pc -= 1
    elif root.endswith("#"):
        pc += 1
    return pc % 12


def _spell(pc: int, octave: int, flats: bool) -> tuple[str, int, int]:
    letter, acc = (FLAT_SPELL if flats else SHARP_SPELL)[pc % 12]
    if acc > 0 and letter == "B":
        return letter, octave + 1, acc
    return letter, octave, acc


def _staff_pos(letter: str, octave: int, clef: str) -> int:
    b_letter, b_oct = ("E", 4) if clef == "treble" else ("G", 2)
    return (LETTER_INDEX[letter] + 7 * octave) - (LETTER_INDEX[b_letter] + 7 * b_oct)


def _staff_svg(notes: list[tuple[str, int, int]], clef: str, *, ss: float = 6.0, width: float = 640.0) -> str:
    """One staff: five lines, a Bravura clef, noteheads at their staff positions."""
    ps = [_staff_pos(l, o, clef) for l, o, _ in notes]
    clef_up, clef_down = (2.39, 4.63) if clef == "treble" else (-3.0, 4.54)
    above = max(0.0, (max(ps + [8]) - 8) * 0.5, clef_up) * ss + 0.8 * ss
    below = max(0.0, -(min(ps + [0])) * 0.5, clef_down) * ss + 0.8 * ss
    staff_h = 4 * ss
    total_h = staff_h + above + below
    y_bottom = above + staff_h
    size = 4 * ss
    x0, x1 = 11.0 * ss, width - 4.0 * ss
    n = len(ps)
    parts = [f'<svg class="staff" viewBox="0 0 {width:.1f} {total_h:.1f}" role="img" aria-label="{clef} staff: the chord roots">']
    for i in range(5):
        y = y_bottom - i * ss
        parts.append(f'<line x1="0" y1="{y:.2f}" x2="{width:.1f}" y2="{y:.2f}" stroke="currentColor" stroke-opacity="0.45" stroke-width="0.7"/>')
    clef_line = 2 if clef == "treble" else 6
    cy = y_bottom - clef_line * ss
    parts.append(f'<text x="{0.7 * ss:.2f}" y="{cy:.2f}" class="staff__glyph" font-size="{size:.2f}">{GLYPH_CLEF_TREBLE if clef == "treble" else GLYPH_CLEF_BASS}</text>')
    for i, (letter, octave, acc) in enumerate(notes):
        frac = 0.0 if n <= 1 else i / (n - 1)
        x = x0 + (x1 - x0) * frac
        p = ps[i]
        y = y_bottom - p * 0.5 * ss
        if p < 0:
            for j in range(1, (-p + 1) // 2 + 1):
                ly = y_bottom + j * ss
                parts.append(f'<line x1="{x - 1.9 * ss:.2f}" y1="{ly:.2f}" x2="{x + 1.9 * ss:.2f}" y2="{ly:.2f}" stroke="currentColor" stroke-opacity="0.6" stroke-width="0.7"/>')
        if p > 8:
            for j in range(1, (p - 8 + 1) // 2 + 1):
                ly = y_bottom - (4 + j) * ss
                parts.append(f'<line x1="{x - 1.9 * ss:.2f}" y1="{ly:.2f}" x2="{x + 1.9 * ss:.2f}" y2="{ly:.2f}" stroke="currentColor" stroke-opacity="0.6" stroke-width="0.7"/>')
        parts.append(f'<text x="{x:.2f}" y="{y:.2f}" class="staff__glyph" font-size="{size:.2f}" text-anchor="middle" dominant-baseline="central">{GLYPH_NOTE}</text>')
        if acc:
            parts.append(f'<text x="{x - 2.6 * ss:.2f}" y="{y:.2f}" class="staff__glyph" font-size="{size:.2f}" text-anchor="middle" dominant-baseline="central">{GLYPH_SHARP if acc > 0 else GLYPH_FLAT}</text>')
    parts.append("</svg>")
    return "".join(parts)


def notes_strip(w: dict) -> str:
    flats = str(w["key"]).split(" ")[0].replace("♭", "b") in FLAT_KEYS
    chords = w["chords"]
    if len(chords) > 10:
        chords = [chords[round(i * (len(chords) - 1) / 9)] for i in range(10)]
    treble = [_spell(_root_pc(c), 4, flats) for c in chords]
    bass = [_spell(_root_pc(c), 3, flats) for c in chords]
    names = " ".join(str(c["sym"]) for c in chords)
    return (
        f'<section class="notes" aria-label="The chord roots on the staff">'
        f'<span class="label">Notes</span>'
        f'<div class="notes__staves">{_staff_svg(treble, "treble")}{_staff_svg(bass, "bass")}</div>'
        f'<p class="notes__caption">{esc(names)}</p>'
        f"</section>"
    )


# ---------------------------------------------------------------- circle of fifths
# The book prints each week's progression on the circle of fifths; the screen draws the
# same thing inline: twelve keys round a ring, used roots filled, distinct root motions
# as arcs inside. The motion sentence comes from the same data, in the same words.

CIRCLE_NAMES = ("C", "G", "D", "A", "E", "B", "G♭", "D♭", "A♭", "E♭", "B♭", "F")
INTERVALS = ("the same root", "up a semitone", "up a whole tone", "up a minor third",
             "up a major third", "up a fourth", "a tritone", "up a fifth",
             "down a major third", "down a minor third", "down a whole tone", "down a semitone")
STEP_WORDS = ("no", "one", "two", "three", "four", "five", "six")


def _circle_pos(pc: int) -> int:
    return (pc * 7) % 12


def _circle_step(a: int, b: int) -> int:
    return (b - a + 6) % 12 - 6


def _distinct_steps(chords: list[dict]) -> list[tuple[int, int, int, int]]:
    """(step, count, from_pc, to_pc) most common first, then first-seen order."""
    pcs = [_root_pc(c) for c in chords]
    counts: dict[int, int] = {}
    order: list[int] = []
    first: dict[int, tuple[int, int]] = {}
    for i in range(len(pcs) - 1):
        d = _circle_step(_circle_pos(pcs[i]), _circle_pos(pcs[i + 1]))
        if d == 0:
            continue
        if d not in counts:
            counts[d] = 0
            order.append(d)
            first[d] = (pcs[i], pcs[i + 1])
        counts[d] += 1
    rows = [(d, counts[d], first[d][0], first[d][1]) for d in order]
    rows.sort(key=lambda r: (-r[1], order.index(r[0])))
    return rows


def _motion_summary(chords: list[dict]) -> str:
    rows = _distinct_steps(chords)
    if not rows:
        return "One root on the page: no motion."
    parts = []
    for d, n, a, b in rows[:4]:
        times = "" if n == 1 else (" ×2" if n == 2 else f" ×{n}")
        parts.append(INTERVALS[(b - a) % 12] + times)
    body = "; ".join(parts)
    rest = len(rows) - 4
    if rest > 0:
        body += f"; and {'one' if rest == 1 else rest} other step{'' if rest == 1 else 's'}"
    return body


def _pt(steps: float, rad: float, c: float) -> tuple[float, float]:
    import math
    a = math.radians(-90 + steps * 30)
    return c + rad * math.cos(a), c + rad * math.sin(a)


def circle_svg(chords: list[dict], *, size: float = 132.0) -> str:
    """The circle as an inline SVG in a `size`×`size` box (viewBox units)."""
    s = size
    r = s * 0.30
    c = s * 0.5
    label_r = s * 0.49
    idxs = [_circle_pos(_root_pc(ch)) for ch in chords]
    visits: dict[int, int] = {}
    for p in idxs:
        visits[p] = visits.get(p, 0) + 1
    parts = [f'<svg class="circle" viewBox="0 0 {s:.0f} {s:.0f}" role="img" aria-label="The week\'s chord roots on the circle of fifths">']
    parts.append(f'<circle cx="{c:.1f}" cy="{c:.1f}" r="{r:.1f}" fill="none" stroke="currentColor" stroke-opacity="0.35" stroke-width="1.1"/>')
    # lanes: distinct motions, four quarters round the ring (two for long steps)
    rows = _distinct_steps(chords)
    for k, (d, _n, _a, _b) in enumerate(rows[:4]):
        rad = r * (0.78 - 0.105 * k)
        n = abs(d)
        reps = (0, 6) if n >= 4 else (0, 3, 6, 9)
        for start in reps:
            a0 = start - (0.10 if d > 0 else -0.10)
            span = d - (0.20 if d > 0 else -0.20)
            segs = max(4, n * 5)
            pts = [_pt(a0 + span * j / segs, rad, c) for j in range(segs + 1)]
            path = "M " + " L ".join(f"{x:.2f} {y:.2f}" for x, y in pts)
            parts.append(f'<path d="{path}" fill="none" stroke="currentColor" stroke-width="1.1"/>')
            ex, ey = pts[-1]
            px, py = pts[-2]
            vx, vy = ex - px, ey - py
            ln = (vx * vx + vy * vy) ** 0.5
            if ln > 1e-6:
                ux, uy = vx / ln, vy / ln
                hl, hw = 0.82 * 4, 0.47 * 4
                parts.append(
                    f'<polygon points="{ex:.2f},{ey:.2f} {ex - ux * hl - uy * hw:.2f},{ey - uy * hl + ux * hw:.2f} '
                    f'{ex - ux * hl + uy * hw:.2f},{ey - uy * hl - ux * hw:.2f}" fill="currentColor"/>'
                )
    # roots and labels
    for i, name in enumerate(CIRCLE_NAMES):
        x, y = _pt(i, r, c)
        n = visits.get(i, 0)
        if n:
            rad = (0.95 + min(n, 4) * 0.14) * 4
            parts.append(f'<circle cx="{x:.2f}" cy="{y:.2f}" r="{rad:.2f}" fill="currentColor"/>')
        else:
            parts.append(f'<circle cx="{x:.2f}" cy="{y:.2f}" r="2.6" fill="none" stroke="currentColor" stroke-opacity="0.3" stroke-width="0.9"/>')
        if idxs and i == idxs[0]:
            parts.append(f'<circle cx="{x:.2f}" cy="{y:.2f}" r="8.4" fill="none" stroke="currentColor" stroke-width="1.1"/>')
        lx, ly = _pt(i, label_r, c)
        weight = "700" if n else "400"
        op = "1" if n else "0.45"
        parts.append(
            f'<text x="{lx:.2f}" y="{ly:.2f}" class="circle__key" font-size="10.4" font-weight="{weight}" '
            f'fill="currentColor" fill-opacity="{op}" text-anchor="middle" dominant-baseline="central">{esc(name)}</text>'
        )
    parts.append("</svg>")
    return "".join(parts)


def week_circle(w: dict) -> str:
    chords = w["chords"]
    nroots = len({_circle_pos(_root_pc(c)) for c in chords})
    caption = f'{len(chords)} chords · {nroots} root{"" if nroots == 1 else "s"} on the circle'
    return (
        f'<section class="circle-wrap" aria-label="The progression on the circle of fifths">'
        f'<span class="label">The circle</span>'
        f'<div class="circle-wrap__body">{circle_svg(chords)}'
        f'<div class="circle-wrap__text"><p class="circle-wrap__count">{esc(caption)}</p>'
        f'<p class="circle-wrap__motion">Root motion: {esc(_motion_summary(chords))}</p>'
        f'<p class="circle-wrap__key">Clockwise: a fifth up · anticlockwise: a fifth down</p></div></div>'
        f"</section>"
    )


def qr_svg(url: str, *, px: int = 132) -> str:
    """A QR code as inline SVG (no network, no image file)."""
    q = segno.make(url, error="m")
    matrix = list(q.matrix)
    n = len(matrix)
    quiet = 2
    total = n + quiet * 2
    rects = []
    for y, row in enumerate(matrix):
        for x, v in enumerate(row):
            if v:
                rects.append(f"M{x + quiet} {y + quiet}h1v1h-1z")
    d = "".join(rects)
    return (
        f'<svg class="qr" viewBox="0 0 {total} {total}" width="{px}" height="{px}" role="img" '
        f'aria-label="QR code: this week\'s record on music.lab86.io" shape-rendering="crispEdges">'
        f'<rect width="{total}" height="{total}" fill="none"/>'
        f'<path d="{d}" fill="currentColor"/></svg>'
    )


# ---------------------------------------------------------------- fragments
def nav(here: str = "") -> str:
    """The site head. `here` is the relative prefix back to the root ("../" for weeks)."""
    links = (("Weeks", "#weeks"), ("Chapters", "#chapters"), ("Read", "reader.html"), ("Print", "print.html"))
    items = "".join(f'<a href="{here}{href}">{label}</a>' for label, href in links)
    return (
        '<header class="site-head"><div class="wrap site-head__inner">'
        f'<a class="wordmark" href="{here}index.html">Datum<span> 2027</span></a>'
        f'<nav class="site-nav" aria-label="Sections">{items}</nav>'
        "</div></header>"
    )


def foot(here: str = "") -> str:
    return (
        '<footer class="site-foot"><div class="wrap row between">'
        "<span>Datum · 2027 · Edition 01</span>"
        "<span>Set in Fraunces, Inter, JetBrains Mono &amp; Bravura</span>"
        f'<a href="{here}datum.pdf?v={V}">PDF · A4 portrait</a>'
        "</div></footer>"
    )


def shell(title: str, body: str, *, here: str = "", cls: str = "", chapter: int | None = None,
          description: str = "", script: bool = False, extra_head: str = "") -> str:
    attrs = f' class="{cls}"' if cls else ""
    if chapter:
        attrs = f' data-chapter="{chapter}"' + attrs
    scripts = (
        '<script src="{0}data.js?v={1}" defer></script><script src="{0}reader.js?v={1}" defer></script>'.format(here, V)
        if script else ""
    )
    return f"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{esc(title)}</title>
<meta name="description" content="{esc(description)}">
<meta name="author" content="Datum">
<meta property="og:title" content="{esc(title)}">
<meta property="og:description" content="{esc(description)}">
<meta property="og:type" content="website">
<link rel="stylesheet" href="{here}styles.css?v={V}">
<link rel="preload" href="{here}fonts/fraunces-400.woff2" as="font" type="font/woff2" crossorigin>
<link rel="preload" href="{here}fonts/inter-400.woff2" as="font" type="font/woff2" crossorigin>
{extra_head}</head>
<body{attrs}>
<a class="skip" href="#main">Skip to content</a>
{nav(here)}
<div id="main">
{body}
</div>
{foot(here)}
{scripts}
</body>
</html>
"""


def bars(chords: list[dict], per_row: int) -> str:
    """The progression as bars of four beats, chord widths proportional to duration."""
    rows: list[list[list[tuple[dict, int]]]] = []
    row: list[list[tuple[dict, int]]] = []
    bar: list[tuple[dict, int]] = []
    filled = 0
    for c in chords:
        left = int(c.get("beats", 4))
        while left > 0:
            take = min(left, 4 - filled)
            bar.append((c, take))
            filled += take
            left -= take
            if filled == 4:
                row.append(bar)
                bar, filled = [], 0
                if len(row) == per_row:
                    rows.append(row)
                    row = []
    if bar:
        row.append(bar)
    if row:
        rows.append(row)

    out = []
    for r in rows:
        cells = []
        for b in r:
            inner = "".join(
                f'<div class="bar__chord" style="flex:{beats}" title="{esc(c["sym"])} · {beats} beat{"" if beats == 1 else "s"}">'
                f'<span class="bar__sym">{esc(c["sym"])}</span>'
                + (f'<span class="bar__beats">×{beats}</span>' if len(b) > 1 else "")
                + "</div>"
                for c, beats in b
            )
            cells.append(f'<div class="bar">{inner}</div>')
        cells += ["<div></div>"] * (per_row - len(r))
        out.append(f'<div class="progression" style="--per-row:{per_row}">{"".join(cells)}</div>')
    return "".join(out)


def week_article(w: dict, *, here: str = "", show_open: bool = True) -> str:
    per_row = 5 if len(w["chords"]) > 12 else 4
    specs = (("Key", w["key"]), ("Mode", w["mode"]), ("Meter", w["meter"]), ("Tempo", w["tempo"]), ("Form", w["form"]))
    spec_html = "".join(f"<div><dt>{esc(k)}</dt><dd>{esc(v)}</dd></div>" for k, v in specs)
    moves = "".join(
        f'<div class="move"><div class="move__n">{pad2(i + 1)}</div>'
        f'<div><p class="move__head">{esc(m["head"])}</p><p class="move__body">{esc(m["body"])}</p></div></div>'
        for i, m in enumerate(w["moves"])
    )
    numerals = f'<p class="numerals">{esc(w["numerals"])}</p>' if w.get("numerals") else ""
    open_link = (
        f'<p class="faint"><a href="{here}reader.html?p={WEEK_PAGE[w["n"]]}">Open this page in the book →</a></p>'
        if show_open else ""
    )

    prev_w = WEEKS[w["n"] - 2] if w["n"] > 1 else None
    next_w = WEEKS[w["n"]] if w["n"] < len(WEEKS) else None
    pager = ['<nav class="pager" aria-label="Weeks">']
    pager.append(
        f'<a href="{here}weeks/{prev_w["n"]}.html"><span class="label">Previous</span><strong>Week {pad2(prev_w["n"])} · {esc(prev_w["title"])}</strong></a>'
        if prev_w else "<span></span>"
    )
    pager.append(
        f'<a href="{here}weeks/{next_w["n"]}.html"><span class="label">Next</span><strong>Week {pad2(next_w["n"])} · {esc(next_w["title"])}</strong></a>'
        if next_w else "<span></span>"
    )
    pager.append("</nav>")

    return f"""<article class="week" data-chapter="{w["chapter"]}">
  <header class="week-head">
    <div class="week-head__rail">
      <div class="week-head__num">{esc(w.get("weekLabel", "W" + pad2(w["n"])))}</div>
      <div class="week-head__dates">{esc(w["dates"])}</div>
    </div>
    <div>
      <p class="week-head__chapter">{esc(w["chapterName"])}</p>
      <h1>{esc(w["title"])}</h1>
      <p class="deck">{esc(w["subtitle"])}</p>
    </div>
  </header>
  {diary(w)}
  <dl class="spec-strip">{spec_html}</dl>
  {bars(w["chords"], per_row)}
  {numerals}
  {notes_strip(w)}
  {week_circle(w)}
  <section class="moves" aria-label="How it moves">{moves}</section>
  <aside class="drill"><span class="label">Practice</span><p>{esc(w["drill"])}</p></aside>
  <div class="listen-row">
    <p class="listen"><span class="label">Listen</span> {esc(w["listen"])}
      <a class="listen__find" href="{esc(w.get("listenLink", LISTEN_URL))}" rel="noopener">Hear this on music.lab86.io →</a></p>
    <figure class="listen-qr">{qr_svg(w.get("listenLink", LISTEN_URL))}<figcaption>Scan the record</figcaption></figure>
  </div>
  {open_link}
  {"".join(pager)}
</article>"""


# The book gives every week seven ruled days to write in; the screen edition has to offer
# the same thing, or the two editions stop being the same book.
DAY_NAMES = ("Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun")


def week_days(n: int) -> list[datetime.date]:
    return [date(2027, 1, 4) + timedelta(days=7 * (n - 1) + i) for i in range(7)]


def diary(w: dict) -> str:
    cells = "".join(
        f'<div class="diary__day"><span class="diary__name">{DAY_NAMES[i]}</span>'
        f'<span class="diary__date">{d.day}</span></div>'
        for i, d in enumerate(week_days(w["n"]))
    )
    return f'<section class="diary" aria-label="This week, to plan">{cells}</section>'


def week_card(w: dict, here: str = "") -> str:
    chords = " ".join(c["sym"] for c in w["chords"][:8])
    return (
        f'<a class="week-card" data-chapter="{w["chapter"]}" href="{here}weeks/{w["n"]}.html">'
        f'<span class="week-card__n">{esc(w.get("weekLabel", "W" + pad2(w["n"])))} · {esc(w["dates"])}</span>'
        f'<span class="week-card__title">{esc(w["title"])}</span>'
        f'<span class="week-card__key">{esc(w["key"])} · {esc(w["form"])}</span>'
        f'<span class="week-card__chords">{esc(chords)}</span>'
        "</a>"
    )


# ---------------------------------------------------------------- pages
def index() -> str:
    chapters_list = []
    for ch in CHAPTERS:
        ws = [w for w in WEEKS if w["chapter"] == ch["n"]]
        chapters_list.append(
            f'<div class="chapter-row" data-chapter="{ch["n"]}">'
            '<div><div class="chapter-row__ink"></div>'
            f'<div class="label">Chapter {pad2(ch["n"])}</div></div>'
            f'<div><div class="chapter-row__title">{esc(ch["name"])}</div>'
            f'<div class="chapter-row__sub">{esc(ch["subtitle"])} · {esc(ch["tag"])}</div></div>'
            f'<div class="chapter-row__weeks">Weeks {pad2(ws[0]["n"])}–{pad2(ws[-1]["n"])}</div></div>'
        )
    chapters = "".join(chapters_list)

    dots = []
    import math

    for i in range(70):
        a = abs((math.sin(i * 12.9898 + 31.0) * 43758.5453) % 1)
        b = abs((math.sin(i * 39.346 + 11.135) * 24634.6345) % 1)
        s = 0.9 + abs(((a * b * 7) % 1)) * 3.2
        dots.append(f'<i style="left:{a * 94:.2f}%;top:{b * 90:.2f}%;width:{s:.2f}%"></i>')
    lattice = "".join(f'<i class="{"on" if (i * 5 + 31) % 7 < 2 else ""}"></i>' for i in range(108))

    body = f"""<main class="wrap">
  <section class="hero">
    <p class="label hero__eyebrow">A weekly almanac of jazz harmony · 2027</p>
    <h1>Datum<em>2027</em></h1>
    <p class="deck hero__deck">Fifty-two progressions, one per week: from the first ii–V–I to
      the last symmetrical cycle. Every week is a single printed page: its form, its voice
      leading, its analysis, one thing to practise and one thing to hear. Seven ruled days
      on each page are yours to write in.</p>
    <hr class="rule rule--heavy hero__rule">
    <div class="ink-band"><span style="background:var(--fluoro)"></span><span style="background:var(--cobalt)"></span><span style="background:var(--sun)"></span><span style="background:var(--mint)"></span><span style="background:var(--pink)"></span></div>
    <div class="hero__meta">
      <span class="label">52 weeks · 7 chapters · 5 spot inks</span>
      <a class="btn" href="reader.html">Read the book</a>
      <a class="btn" href="datum.pdf?v={V}">Print it (A4)</a>
    </div>
  </section>

  <div class="chaos" aria-hidden="true">
    <div class="chaos__knot">{"".join(dots)}</div>
    <div class="chaos__lattice">{lattice}</div>
  </div>

  <section id="chapters" class="stack">
    <div class="row between"><h2>The chapters</h2><span class="label">Seven movements</span></div>
    <div class="chapters">{chapters}</div>
  </section>

  <section id="weeks" class="stack">
    <div class="row between"><h2>The fifty-two weeks</h2><span class="label">One page each</span></div>
    <div class="weeks">{"".join(week_card(w) for w in WEEKS)}</div>
  </section>
</main>"""
    return shell(
        "Datum · 2027",
        body,
        description="A weekly almanac of jazz harmony: 52 progressions, from the first ii–V–I to the last symmetrical cycle.",
    )


def week_page(w: dict) -> str:
    body = f'<main class="wrap">{week_article(w, here="../")}</main>'
    return shell(
        f'Week {pad2(w["n"])} · {w["title"]} — Datum',
        body,
        here="../",
        cls="week-page",
        chapter=w["chapter"],
        description=f'{w["subtitle"]} — {w["chapterName"]}',
    )


def reader() -> str:
    body = f"""<main class="wrap">
  <div class="reader" data-reader data-base="pages/" data-version="{V}">
    <div class="reader__bar">
      <button type="button" data-reader-prev aria-label="Previous page">←</button>
      <input class="reader__scrub" type="range" min="0" max="{max(0, len(PAGES) - 1)}" value="0" step="1" data-reader-scrub aria-label="Page">
      <span class="reader__page" data-reader-page aria-live="polite">1 / {len(PAGES)}</span>
      <button type="button" data-reader-next aria-label="Next page">→</button>
    </div>
    <div class="reader__stage" data-reader-stage tabindex="0" role="region" aria-label="Pages of the print edition"></div>
    <p class="reader__caption" data-reader-caption aria-live="polite"></p>
    <div class="reader__film" data-reader-film role="group" aria-label="All pages"></div>
  </div>
  <p class="faint" style="max-width:46rem;margin-top:1rem">The pages are the print edition, rendered
    from the same PDF that goes to the printer. <a href="datum.pdf?v={V}">The PDF</a> is 66 pages, A4 portrait.</p>
</main>"""
    return shell(
        "The book — Datum",
        body,
        description=f"The print edition, page by page: flip through all {len(PAGES)} pages.",
        script=True,
    )


def print_page() -> str:
    specs = (
        ("Format", "A4 portrait, 210 × 297 mm"),
        ("Pages", str(len(PAGES))),
        ("Paper", "Uncoated 120 gsm, warm white"),
        ("Inks", "Black + one spot ink per chapter"),
        ("Binding", "Saddle-stitch, or a bulldog clip"),
        ("Type", "Fraunces, Inter, JetBrains Mono, Bravura"),
    )
    spec_html = "".join(f"<div><span class=\"label\">{esc(k)}</span><p>{esc(v)}</p></div>" for k, v in specs)
    body = f"""<main class="wrap prose">
  <p class="label">The paper edition</p>
  <h1>Print it</h1>
  <p class="deck">Sixty-six pages, A4 portrait, five spot inks, fifteen millimetres of margin
    and a thirty-four millimetre rail. The PDF is the book; this page is only how to get it onto paper.</p>
  <div class="spec-strip">{spec_html}</div>
  <hr class="rule">
  <h2>Print without scaling</h2>
  <p>Print at 100 % on A4, never “fit to page”. The margins are set for binding: the outer
    margin is the binding edge on odd pages and the thumb edge on even ones. Printed in one
    pass the five spot inks come out grey. Print on coloured stock, or keep the greys as a
    proof.</p>
  <p class="row"><a class="btn" href="datum.pdf?v={V}">Download the PDF · A4</a>
     <a class="btn" href="reader.html">Or read it here</a></p>
</main>"""
    return shell("Print — Datum", body, description="The A4 PDF, and how to print and bind it.")


def sitemap() -> str:
    urls = [f"{ORIGIN}/", f"{ORIGIN}/reader.html", f"{ORIGIN}/print.html"]
    urls += [f"{ORIGIN}/weeks/{w['n']}.html" for w in WEEKS]
    entries = "".join(f"<url><loc>{u}</loc></url>" for u in urls)
    return f'<?xml version="1.0" encoding="utf-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">{entries}</urlset>'


# ---------------------------------------------------------------- main
def main() -> int:
    PUBLIC.mkdir(parents=True, exist_ok=True)
    for stale in ("weeks",):
        if (PUBLIC / stale).exists():
            shutil.rmtree(PUBLIC / stale)
    (PUBLIC / "weeks").mkdir(exist_ok=True)

    (PUBLIC / "index.html").write_text(index())
    for w in WEEKS:
        (PUBLIC / "weeks" / f"{w['n']}.html").write_text(week_page(w))
    (PUBLIC / "reader.html").write_text(reader())
    (PUBLIC / "print.html").write_text(print_page())
    (PUBLIC / "sitemap.xml").write_text(sitemap())

    shutil.copy2(WEB / "styles.css", PUBLIC / "styles.css")
    shutil.copy2(WEB / "reader.js", PUBLIC / "reader.js")
    if (WEB / "data.js").exists():
        shutil.copy2(WEB / "data.js", PUBLIC / "data.js")

    # Facsimiles
    src = ROOT / "build" / "web" / "pages"
    if src.exists():
        shutil.copytree(src, PUBLIC / "pages", dirs_exist_ok=True)

    # Fonts for the screen
    (PUBLIC / "fonts").mkdir(exist_ok=True)
    for f in (ROOT / "assets" / "fonts").glob("*.woff2"):
        shutil.copy2(f, PUBLIC / "fonts" / f.name)

    pdf = ROOT / "build" / "datum.pdf"
    if pdf.exists():
        shutil.copy2(pdf, PUBLIC / "datum.pdf")

    print(f"  site: {1 + len(WEEKS) + 2} pages, {len(PAGES)} facsimiles → {PUBLIC.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
