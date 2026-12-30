"""Download the pinned fonts into assets/fonts. Run it with `just generate`.

Typst and LilyPond read the .ttf and .otf files. The web edition gets a smaller .woff2 of each text font.
Each font has its license (SIL OFL) next to it. woff2_compress comes from flake.nix.
The versions are the same as in glob.
"""

import io
import subprocess
import urllib.request
import zipfile
from pathlib import Path

from fontTools.subset import Options, Subsetter
from fontTools.ttLib import TTFont

OUT = Path(__file__).resolve().parent.parent / "assets" / "fonts"

STIX = "https://raw.githubusercontent.com/stipub/stixfonts/v2.13b171"
COMMIT_MONO = "1.143"
COMMIT_MONO_ZIP = (
    f"https://github.com/eigilnikolajsen/commit-mono/releases/download/v{COMMIT_MONO}/CommitMono-{COMMIT_MONO}.zip"
)
WEB_CHARACTERS = [
    *range(0x20, 0x7F),
    *range(0xA0, 0x180),
    *range(0x2500, 0x25A1),
    *map(ord, "–—‘’“”•…−×∎§∆Δ♭♯→←↑↓♩ø°ℤ∑‖𝑉𝑣𝑖"),
]


def get(url: str) -> bytes:
    request = urllib.request.Request(url, headers={"User-Agent": "font-build/1"})
    with urllib.request.urlopen(request, timeout=120) as response:
        return response.read()


def web(font_file: Path) -> None:
    """Write the .woff2 with only the characters of the web edition."""
    font = TTFont(font_file)
    subsetter = Subsetter(Options(layout_features=["*"]))
    subsetter.populate(unicodes=WEB_CHARACTERS)
    subsetter.subset(font)
    small = font_file.with_name(f"{font_file.stem}-web{font_file.suffix}")
    font.save(small)
    subprocess.run(["woff2_compress", small], check=True, capture_output=True)
    small.unlink()
    small.with_suffix(".woff2").rename(font_file.with_suffix(".woff2"))


def main() -> None:
    for name in ("Text-Regular", "Text-Italic", "Text-SemiBold", "Math-Regular"):
        file = OUT / f"STIXTwo{name}.ttf"
        file.write_bytes(get(f"{STIX}/fonts/static_ttf/{file.name}"))
        web(file)
    (OUT / "OFL-STIXTwo.txt").write_bytes(get(f"{STIX}/OFL.txt"))
    with zipfile.ZipFile(io.BytesIO(get(COMMIT_MONO_ZIP))) as archive:
        for member in archive.namelist():
            name = Path(member).name
            if name in ("CommitMono-400-Regular.otf", "CommitMono-700-Regular.otf"):
                (OUT / name).write_bytes(archive.read(member))
                web(OUT / name)
            elif name == "license.txt":
                (OUT / "OFL-CommitMono.txt").write_bytes(archive.read(member))
    print(f"fonts: wrote {len(list(OUT.iterdir()))} files in assets/fonts")


if __name__ == "__main__":
    main()
