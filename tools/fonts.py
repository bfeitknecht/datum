"""Download the pinned fonts into assets/fonts. Run it with `just generate --fonts`.

Typst reads the .ttf and .otf files. The web edition gets the .woff2 files. Each font has
its license (SIL OFL) next to it. woff2_compress comes from flake.nix.
"""

import io
import subprocess
import urllib.request
import zipfile
from pathlib import Path

from fontTools.subset import Options, Subsetter
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

OUT = Path(__file__).resolve().parent.parent / "assets" / "fonts"

JETBRAINS_MONO = "2.304"
GOOGLE_FONTS = "56384eb502e39b51e8f286b4655f1414241b9e93"

# Family, width in percent, and the weights that the design uses.
ARCHIVO = [
    ("Archivo", 100, {400: "Regular", 600: "SemiBold"}),
    ("Archivo Condensed", 75, {800: "ExtraBold"}),
    ("Archivo Expanded", 125, {900: "Black"}),
]
LICENSES = {
    "Archivo": f"https://raw.githubusercontent.com/google/fonts/{GOOGLE_FONTS}/ofl/archivo/OFL.txt",
    "JetBrainsMono": f"https://raw.githubusercontent.com/JetBrains/JetBrainsMono/v{JETBRAINS_MONO}/OFL.txt",
}
# JetBrains Mono also supplies the signs that Archivo does not have.
WEB_CHARACTERS = [*range(0x20, 0x7F), *range(0xA0, 0x180), *map(ord, "–—‘’“”•…−×≈∆♭♯→←ø°↑↓")]


def get(url: str) -> bytes:
    request = urllib.request.Request(url, headers={"User-Agent": "font-build/1"})
    with urllib.request.urlopen(request, timeout=120) as response:
        return response.read()


def archivo() -> None:
    """Cut fixed styles from the variable font. Typst does not read variable fonts."""
    base = f"https://raw.githubusercontent.com/google/fonts/{GOOGLE_FONTS}/ofl/archivo"
    blob = get(f"{base}/Archivo%5Bwdth,wght%5D.ttf")
    for family, width, weights in ARCHIVO:
        for weight, style in weights.items():
            font = instantiateVariableFont(TTFont(io.BytesIO(blob)), {"wght": weight, "wdth": width})
            subsetter = Subsetter(Options(layout_features=["*"]))
            subsetter.populate(unicodes=WEB_CHARACTERS)
            subsetter.subset(font)
            full = f"{family} {style}"
            names = {1: full, 2: "Regular", 3: f"{full} cut", 4: full, 6: full.replace(" ", ""), 16: family, 17: style}
            font["name"].names = []
            for name_id, text in names.items():
                font["name"].setName(text, name_id, 3, 1, 0x409)
            font["OS/2"].usWeightClass = weight
            font["OS/2"].usWidthClass = 5
            ttf = OUT / f"{family}-{weight}.ttf".lower().replace(" ", "-")
            font.save(ttf)
            subprocess.run(["woff2_compress", ttf], check=True, capture_output=True)


def jetbrains_mono() -> None:
    base = "https://github.com/JetBrains/JetBrainsMono/releases/download"
    blob = get(f"{base}/v{JETBRAINS_MONO}/JetBrainsMono-{JETBRAINS_MONO}.zip")
    with zipfile.ZipFile(io.BytesIO(blob)) as archive:
        for weight, name in ((400, "Regular"), (700, "Bold")):
            data = archive.read(f"fonts/ttf/JetBrainsMono-{name}.ttf")
            ttf = OUT / f"jetbrains-mono-{weight}.ttf"
            subsetter = Subsetter(Options(layout_features=["*"]))
            subsetter.populate(unicodes=WEB_CHARACTERS)
            font = TTFont(io.BytesIO(data))
            subsetter.subset(font)
            font.save(ttf)
            subprocess.run(["woff2_compress", ttf], check=True, capture_output=True)
            ttf.write_bytes(data)


def main() -> None:
    archivo()
    jetbrains_mono()
    for name, url in LICENSES.items():
        (OUT / f"OFL-{name}.txt").write_bytes(get(url))
    print(f"fonts: wrote {len(list(OUT.iterdir()))} files in assets/fonts")


if __name__ == "__main__":
    main()
