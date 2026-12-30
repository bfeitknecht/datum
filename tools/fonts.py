"""Download the pinned fonts into assets/fonts. Run it with `just generate --fonts`.

Typst reads the .ttf and .otf files. The web edition gets the .woff2 files. Each font has
its license (SIL OFL) next to it. woff2_compress and woff2_decompress come from flake.nix.
"""

import io
import subprocess
import tarfile
import urllib.request
import zipfile
from pathlib import Path

from fontTools.subset import Options, Subsetter
from fontTools.ttLib import TTFont

OUT = Path(__file__).resolve().parent.parent / "assets" / "fonts"

JETBRAINS_MONO = "2.304"
BRAVURA = "1.482"

# Family, npm name, version, and the (weight, style) pairs that the design uses.
LATIN = [
    ("Fraunces", "fraunces", "6.0.3", [(w, "normal") for w in (300, 400, 500, 600, 700, 900)]),
    ("Fraunces", "fraunces", "6.0.3", [(300, "italic"), (400, "italic")]),
    ("Inter", "inter", "6.0.2", [(w, "normal") for w in (400, 500, 600, 700)]),
]
LICENSES = {
    "Fraunces": "https://raw.githubusercontent.com/google/fonts/main/ofl/fraunces/OFL.txt",
    "Inter": "https://raw.githubusercontent.com/google/fonts/main/ofl/inter/OFL.txt",
    "JetBrainsMono": f"https://raw.githubusercontent.com/JetBrains/JetBrainsMono/v{JETBRAINS_MONO}/OFL.txt",
    "Bravura": f"https://raw.githubusercontent.com/steinbergmedia/bravura/bravura-{BRAVURA}/LICENSE.txt",
}
# JetBrains Mono also supplies the signs that the Latin fonts do not have.
WEB_CHARACTERS = [*range(0x20, 0x7F), *range(0xA0, 0x180), *map(ord, "–—‘’“”•…−×≈∆♭♯→←")]


def get(url: str) -> bytes:
    request = urllib.request.Request(url, headers={"User-Agent": "font-build/1"})
    with urllib.request.urlopen(request, timeout=120) as response:
        return response.read()


def latin(family: str, package: str, version: str, faces: list[tuple[int, str]]) -> None:
    blob = get(f"https://registry.npmjs.org/@fontsource/{package}/-/{package}-{version}.tgz")
    with tarfile.open(fileobj=io.BytesIO(blob)) as tar:
        for weight, style in faces:
            member = tar.extractfile(f"package/files/{package}-latin-{weight}-{style}.woff2")
            assert member, f"{package} {weight} {style} is not a file"
            stem = f"{package}-{weight}" + ("-italic" if style == "italic" else "")
            woff2 = OUT / f"{stem}.woff2"
            woff2.write_bytes(member.read())
            subprocess.run(["woff2_decompress", woff2], check=True)
            # One family name for all weights, so Typst selects them by weight.
            ttf = OUT / f"{stem}.ttf"
            font = TTFont(ttf)
            for record in font["name"].names:
                if record.nameID in (1, 16):
                    record.string = family
            font.save(ttf)


def jetbrains_mono() -> None:
    base = "https://github.com/JetBrains/JetBrainsMono/releases/download"
    blob = get(f"{base}/v{JETBRAINS_MONO}/JetBrainsMono-{JETBRAINS_MONO}.zip")
    with zipfile.ZipFile(io.BytesIO(blob)) as archive:
        for weight, name in ((400, "Regular"), (500, "Medium"), (700, "Bold")):
            data = archive.read(f"fonts/ttf/JetBrainsMono-{name}.ttf")
            ttf = OUT / f"jetbrains-mono-{weight}.ttf"
            subsetter = Subsetter(Options(layout_features=["*"]))
            subsetter.populate(unicodes=WEB_CHARACTERS)
            font = TTFont(io.BytesIO(data))
            subsetter.subset(font)
            font.save(ttf)
            subprocess.run(["woff2_compress", ttf], check=True, capture_output=True)
            ttf.write_bytes(data)


def bravura() -> None:
    base = f"https://raw.githubusercontent.com/steinbergmedia/bravura/bravura-{BRAVURA}/redist"
    (OUT / "Bravura.otf").write_bytes(get(f"{base}/otf/Bravura.otf"))
    (OUT / "Bravura.woff2").write_bytes(get(f"{base}/woff/Bravura.woff2"))


def main() -> None:
    for font in LATIN:
        latin(*font)
    jetbrains_mono()
    bravura()
    for name, url in LICENSES.items():
        (OUT / f"OFL-{name}.txt").write_bytes(get(url))
    print(f"fonts: wrote {len(list(OUT.iterdir()))} files in assets/fonts")


if __name__ == "__main__":
    main()
