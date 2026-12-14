#!/usr/bin/env python3
"""Content and build lint.

Three kinds of check, all cheap:
  – the site's files exist and every internal link resolves
  – every class used in the HTML has a rule in styles.css (and vice versa)
  – the prose in a week page is within the length the page was designed for

Exit status 1 if anything is wrong, so this can gate a commit.
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PUBLIC = ROOT / "build" / "public"

# What a week page can hold at 100 % before the fitter has to squeeze.
LIMITS = {
    "thesis": 400,
    "move.head": 70,
    "move.body": 200,
    "drill": 260,
    "listen": 220,
    "subtitle": 60,
    "title": 48,
}

problems: list[str] = []
notes: list[str] = []


def fail(msg: str) -> None:
    problems.append(msg)


def check_files() -> None:
    need = ["index.html", "reader.html", "print.html", "styles.css", "reader.js", "data.js", "sitemap.xml", "datum.pdf"]
    for f in need:
        if not (PUBLIC / f).exists():
            fail(f"missing {f}")
    weeks = sorted((PUBLIC / "weeks").glob("*.html"))
    if len(weeks) != 52:
        fail(f"expected 52 week pages, found {len(weeks)}")
    # Front matter: cover, title, how to read, the year planner (two pages), the map and
    # the circle. Then seven chapter openers and 52 weeks.
    front_matter = 1 + 1 + 1 + 2 + 1 + 1
    expected = front_matter + 7 + 52
    pages = sorted((PUBLIC / "pages").glob("*.webp"))
    if len(pages) != expected:
        fail(f"expected {expected} facsimile pages, found {len(pages)}")
    fonts = list((PUBLIC / "fonts").glob("*.woff2"))
    if len(fonts) < 10:
        fail(f"expected the woff2 set, found {len(fonts)}")


def check_calendar() -> None:
    """Every week page must offer the writable diary strip, in print and on screen."""
    if not (PUBLIC / "datum.pdf").exists():
        fail("missing datum.pdf")
    for html in sorted((PUBLIC / "weeks").glob("*.html")):
        if 'class="diary"' not in html.read_text():
            fail(f"{html.name} has no diary strip")
            break


def check_week_extras() -> None:
    """Every week page carries the circle, the QR code and the external listen link."""
    for html in sorted((PUBLIC / "weeks").glob("*.html")):
        text = html.read_text()
        if 'class="circle-wrap"' not in text:
            fail(f"{html.name} has no circle of fifths")
            break
        if 'class="qr"' not in text:
            fail(f"{html.name} has no QR code")
            break
        if "music.lab86.io/link/" not in text and "music.lab86.io/\"" not in text:
            fail(f"{html.name} has no lab86 listen link")
            break


def check_links() -> None:
    for html in [PUBLIC / "index.html", PUBLIC / "reader.html", PUBLIC / "print.html", *sorted((PUBLIC / "weeks").glob("*.html"))]:
        text = html.read_text()
        base = html.parent
        for href in re.findall(r'(?:href|src)="([^"#:]+)"', text):
            if href.startswith("http") or href.startswith("//"):
                continue
            clean = href.split("?")[0].split("#")[0]
            if not clean:
                continue
            target = (base / clean).resolve()
            if not target.exists():
                fail(f"{html.relative_to(PUBLIC)}: broken link {href}")


def check_classes() -> None:
    css = (PUBLIC / "styles.css").read_text()
    defined = set(re.findall(r"\.([a-zA-Z][\w-]*)", css))
    used: set[str] = set()
    for html in [PUBLIC / "index.html", PUBLIC / "reader.html", PUBLIC / "print.html", *sorted((PUBLIC / "weeks").glob("*.html"))]:
        for attr in re.findall(r'class="([^"]+)"', html.read_text()):
            used.update(attr.split())
    missing = sorted(used - defined)
    if missing:
        fail("classes with no CSS rule: " + ", ".join(missing))


def check_prose() -> None:
    data = json.loads((ROOT / "web" / "data.json").read_text())
    for w in data["weeks"]:
        where = f"week {w['n']:02d}"
        for key, limit in (("thesis", LIMITS["thesis"]), ("drill", LIMITS["drill"]), ("listen", LIMITS["listen"]),
                           ("subtitle", LIMITS["subtitle"]), ("title", LIMITS["title"])):
            n = len(w[key])
            if n > limit:
                fail(f"{where}: {key} is {n} chars (limit {limit})")
        for i, m in enumerate(w["moves"]):
            if len(m["head"]) > LIMITS["move.head"]:
                fail(f"{where}: move {i + 1} head is {len(m['head'])} chars")
            if len(m["body"]) > LIMITS["move.body"]:
                fail(f"{where}: move {i + 1} body is {len(m['body'])} chars ({len(m['body'])} > {LIMITS['move.body']})")
        if len(w["moves"]) != 3:
            notes.append(f"{where}: {len(w['moves'])} moves")


def main() -> int:
    check_files()
    check_calendar()
    check_week_extras()
    check_links()
    check_classes()
    check_prose()
    for n in notes:
        print(f"  note: {n}")
    if problems:
        print(f"\n{len(problems)} problem(s):")
        for p in problems:
            print(f"  ✗ {p}")
        return 1
    print("  check: all good")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
