"""Download the pinned fonts into assets/fonts. Run it with `just generate`.

Instrument Sans is the only typeface. It has no flat and no sharp, so STIX Two Math supplies these two signs.
Typst and LilyPond read the .ttf files, the web edition reads the .woff2 files. Each font has its license (SIL OFL)
next to it. woff2_compress comes from flake.nix.
"""

import io
import subprocess
import urllib.request
from pathlib import Path
from typing import Any

from fontTools.subset import Options, Subsetter
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

OUT = Path(__file__).resolve().parent.parent / "assets" / "fonts"

INSTRUMENT = (
    "https://raw.githubusercontent.com/google/fonts/830874326c27dfb33a81dc98b5476bd05a961fe6/ofl/instrumentsans"
)
STIX = "https://raw.githubusercontent.com/stipub/stixfonts/v2.13b171"
LATIN = [*range(0x20, 0x7F), *range(0xA0, 0x180), *map(ord, "–—‘’“”•…−×→←")]
SIGNS = [*map(ord, "♭♯")]


def get(url: str) -> bytes:
    request = urllib.request.Request(url, headers={"User-Agent": "font-build/1"})
    with urllib.request.urlopen(request, timeout=120) as response:
        return response.read()


def save(font: TTFont, characters: list[int], family: str, style: str, weight: int) -> None:
    """Keep only these characters, set the names, and write the .ttf and the .woff2."""
    subsetter = Subsetter(Options(layout_features=["*"]))
    subsetter.populate(unicodes=characters)
    subsetter.subset(font)
    full = f"{family} {style}"
    names = {1: full, 2: "Regular", 3: f"{full} cut", 4: full, 6: full.replace(" ", ""), 16: family, 17: style}
    font["name"].names = []
    for name_id, text in names.items():
        font["name"].setName(text, name_id, 3, 1, 0x409)
    metrics: Any = font["OS/2"]
    metrics.usWeightClass = weight
    file = OUT / f"{family.replace(' ', '')}-{style}.ttf"
    font.save(file)
    subprocess.run(["woff2_compress", file], check=True, capture_output=True)


def main() -> None:
    blob = get(f"{INSTRUMENT}/InstrumentSans%5Bwdth,wght%5D.ttf")
    # Typst does not read variable fonts.
    for weight, style in ((400, "Regular"), (600, "SemiBold")):
        font = instantiateVariableFont(TTFont(io.BytesIO(blob)), {"wght": weight, "wdth": 100})
        save(font, LATIN, "Instrument Sans", style, weight)
    save(
        TTFont(io.BytesIO(get(f"{STIX}/fonts/static_ttf/STIXTwoMath-Regular.ttf"))),
        SIGNS,
        "Datum Signs",
        "Regular",
        400,
    )
    (OUT / "OFL-InstrumentSans.txt").write_bytes(get(f"{INSTRUMENT}/OFL.txt"))
    (OUT / "OFL-STIXTwo.txt").write_bytes(get(f"{STIX}/OFL.txt"))
    print(f"fonts: wrote {len(list(OUT.iterdir()))} files in assets/fonts")


if __name__ == "__main__":
    main()
