#!/usr/bin/env python3
"""Vendor the typefaces into assets/fonts as .ttf (for Typst/PDF) and keep the .woff2 (for the web).

Sources: the @fontsource/<family> npm packages (OFL build of the Google Fonts library),
fetched from registry.npmjs.org. woff2 is decompressed to ttf with fonttools+brotli, so the
same outlines drive print (Typst) and screen (@font-face).

Usage: tools/fetch-fonts.py [--out assets/fonts]
"""
from __future__ import annotations

import io
import json
import os
import sys
import tarfile
import urllib.request

REG = "https://registry.npmjs.org"

# family -> (npm package, weights, subsets)
WANT = {
    "fraunces": ("fraunces", [300, 400, 500, 600, 700, 900], ["latin"]),
    "inter": ("inter", [400, 500, 600, 700], ["latin"]),
    "jetbrains-mono": ("jetbrains-mono", [400, 500, 700], ["latin"]),
}


def get(url: str) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": "datum-build/1"})
    with urllib.request.urlopen(req, timeout=120) as r:
        return r.read()


def npm_tarball(pkg: str) -> tuple[str, bytes]:
    meta = json.loads(get(f"{REG}/{pkg}"))
    version = meta["dist-tags"]["latest"]
    return version, get(meta["versions"][version]["dist"]["tarball"])


def main() -> None:
    out = sys.argv[2] if len(sys.argv) > 2 and sys.argv[1] == "--out" else "assets/fonts"
    os.makedirs(out, exist_ok=True)
    from fontTools.ttLib import TTFont

    for family, (pkg, weights, subsets) in WANT.items():
        version, blob = npm_tarball(f"@fontsource/{pkg}")
        print(f"{family} @fontsource/{pkg} {version}")
        with tarfile.open(fileobj=io.BytesIO(blob), mode="r:gz") as tar:
            names = tar.getnames()
            for w in weights:
                for sub in subsets:
                    stem = f"{pkg}-{sub}-{w}-normal"
                    woff = next((n for n in names if n.endswith(f"/files/{stem}.woff2")), None)
                    if not woff:
                        print(f"  ! missing {stem}")
                        continue
                    data = tar.extractfile(woff).read()  # type: ignore[union-attr]
                    with open(os.path.join(out, f"{family}-{w}.woff2"), "wb") as f:
                        f.write(data)
                    font = TTFont(io.BytesIO(data))
                    font.flavor = None
                    # Name the family explicitly so Typst, the browser and the CSS agree.
                    fam = {
                        "fraunces": "Fraunces",
                        "inter": "Inter",
                        "jetbrains-mono": "JetBrains Mono",
                    }[family]
                    for rec in font["name"].names:
                        if rec.nameID in (1, 3, 4, 6, 16):
                            rec.string = (
                                f"{fam} {w}" if rec.nameID == 4 and w != 400 else fam
                            )
                    font.save(os.path.join(out, f"{family}-{w}.ttf"))
                    print(f"  {stem}  {len(data)//1024} KB woff2")
    print(f"-> {out}")


if __name__ == "__main__":
    main()
