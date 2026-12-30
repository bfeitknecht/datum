"""Find the first record of each week on music.lab86.io and write book/listen-links.typ.

Run it with `just generate --links`. It reads build/data.json, asks the search API of
music.lab86.io for "title artist" and keeps the best match. The QR code of a week points
to that page. The book build itself stays offline. A week without a match keeps its link.
"""

import json
import re
import time
import unicodedata
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "book" / "listen-links.typ"
SEARCH = "https://music.lab86.io/api/convert/search?q="


def norm(s: str) -> str:
    s = unicodedata.normalize("NFKD", s)
    s = s.replace("’", "'").replace("‘", "'").replace("–", "-").replace("—", "-")
    return re.sub(r"[^a-z0-9]+", " ", s.lower()).strip()


def week_listen() -> list[tuple[int, str, str]]:
    out = []
    for week in json.loads((ROOT / "build" / "data.json").read_text())["weeks"]:
        m = re.match(r'^(.+?),\s*"([^"]+)"', week["listen"])
        if not m:
            continue
        artist = m.group(1)
        title = m.group(2)
        artist = re.split(r"\s+and\s+|\s+with\s+", artist)[0].strip()
        out.append((week["n"], artist, title))
    return out


def search(q: str) -> list[dict]:
    url = SEARCH + urllib.parse.quote(q)
    req = urllib.request.Request(url, headers={"User-Agent": "datum-build/1.0", "Accept": "application/json"})
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.loads(r.read().decode()).get("results", [])


def pick(artist: str, title: str, results: list[dict]) -> dict | None:
    at, tt = norm(artist), norm(title)
    best, score = None, -1
    for r in results:
        rt, ra = norm(r.get("title", "")), norm(r.get("artist", ""))
        rt_base = re.sub(r"\s*-\s*(\d{4}\s+)?(remaster(ed)?|mono|live).*$", "", rt)
        s = 0
        if rt == tt or rt_base == tt or rt.startswith(tt + " "):
            s += 100
        elif tt in rt:
            s += 60
        if ra == at:
            s += 50
        elif at in ra or ra in at:
            s += 30
        if tt in rt and at in ra:
            s += 10
        if s > score:
            best, score = r, s
    return best if score >= 60 else None


def link_page(spotify_url: str) -> str:
    """music.lab86.io link page for a Spotify track URL, or the URL itself if unmatchable."""
    m = re.match(r"https://open\.spotify\.com/track/([A-Za-z0-9]+)", spotify_url or "")
    if m:
        return f"https://music.lab86.io/link/spotify/track/{m.group(1)}"
    return spotify_url


def main() -> int:
    links = dict(re.findall(r'"(\d+)":\s*"([^"]+)"', OUT.read_text()))
    for n, artist, title in week_listen():
        key = str(n)
        q = f"{title} {artist}"
        try:
            results = search(q)
        except (OSError, ValueError) as e:
            print(f"  week {n:02d}: search failed ({e})")
            continue
        hit = pick(artist, title, results)
        if not hit:
            print(f"  week {n:02d}: no match for {title!r} by {artist!r}")
            continue
        links[key] = link_page(hit["url"])
        print(f"  week {n:02d}: {hit['title']} — {hit['artist']}  {links[key]}")
        time.sleep(0.3)

    lines = [
        "// One music.lab86.io page per week, for the first record of its listen line.",
        "// Written by `just generate --links`. Do not edit.",
        "#let listen-links = (",
    ]
    for n in sorted(links, key=int):
        lines.append(f'  "{n}": "{links[n]}",')
    lines.append(")")
    OUT.write_text("\n".join(lines) + "\n")
    print(f"  wrote {len(links)} link(s) → {OUT.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
