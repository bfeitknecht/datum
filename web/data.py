#!/usr/bin/env python3
"""Turn the Typst book export into the JSON the site embeds.

`book/export.typ` prints its JSON inside an HTML paragraph (Typst's html output), so this
script extracts it, validates it, and writes `web/data.json` next to the site sources.
The site then embeds it verbatim `<script type="application/json" id="datum-data">`.
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

import typst

ROOT = Path(__file__).resolve().parent.parent


def main() -> int:
    out = ROOT / "web" / "data.json"
    tmp = ROOT / "build" / "web" / "export.html"
    tmp.parent.mkdir(parents=True, exist_ok=True)
    typst.compile(
        str(ROOT / "book" / "export.typ"),
        output=str(tmp),
        format="html",
        root=str(ROOT),
        package_path=str(ROOT / ".cache" / "packages"),
        font_paths=[str(ROOT / "assets" / "fonts")],
        ignore_system_fonts=True,
    )
    html = tmp.read_text()
    m = re.search(r"<body><p>(.*)</p></body>", html, re.S)
    if not m:
        raise SystemExit("could not find the JSON payload in the export")
    data = json.loads(m.group(1))
    weeks = data["weeks"]
    assert len(weeks) == 52, f"expected 52 weeks, got {len(weeks)}"
    assert [w["n"] for w in weeks] == list(range(1, 53)), "weeks are not numbered 1..52"
    for w in weeks:
        assert w["chords"], f"week {w['n']} has no chords"
        assert w["title"], f"week {w['n']} has no title"
    out.write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")))
    print(f"  web/data.json: {len(weeks)} weeks, {out.stat().st_size // 1024} KB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
