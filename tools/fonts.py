"""Download the pinned fonts into assets/fonts. Run it with `just generate`.

STIX Two is the only typeface, the same as in cv and glob. Typst and LilyPond read the .ttf files, the web edition reads
the .woff2 files. The license (SIL OFL) is next to them. woff2_compress comes from flake.nix.
"""

import subprocess
import urllib.request
from pathlib import Path

from fontTools.subset import Options, Subsetter
from fontTools.ttLib import TTFont

OUT = Path(__file__).resolve().parent.parent / "assets" / "fonts"
STIX = "https://raw.githubusercontent.com/stipub/stixfonts/v2.13b171"
WEB_CHARACTERS = [*range(0x20, 0x7F), *range(0xA0, 0x180), *map(ord, "–—‘’“”•…−×→←♭♯")]


def get(url: str) -> bytes:
    request = urllib.request.Request(url, headers={"User-Agent": "font-build/1"})
    with urllib.request.urlopen(request, timeout=120) as response:
        return response.read()


def web(file: Path) -> None:
    """Write the .woff2 with only the characters of the web edition."""
    font = TTFont(file)
    subsetter = Subsetter(Options(layout_features=["*"]))
    subsetter.populate(unicodes=WEB_CHARACTERS)
    subsetter.subset(font)
    small = file.with_name(f"{file.stem}-web.ttf")
    font.save(small)
    subprocess.run(["woff2_compress", small], check=True, capture_output=True)
    small.unlink()
    small.with_suffix(".woff2").rename(file.with_suffix(".woff2"))


def main() -> None:
    # The mathematics font has the flat and the sharp.
    for name in ("Text-Regular", "Text-Italic", "Text-Bold", "Math-Regular"):
        file = OUT / f"STIXTwo{name}.ttf"
        file.write_bytes(get(f"{STIX}/fonts/static_ttf/{file.name}"))
        web(file)
    (OUT / "OFL-STIXTwo.txt").write_bytes(get(f"{STIX}/OFL.txt"))
    print(f"fonts: wrote {len(list(OUT.iterdir()))} files in assets/fonts")


if __name__ == "__main__":
    main()
