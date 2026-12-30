"""Build the book and the web edition into build/. Run it with `just build`.

build/datum.pdf   the print edition
build/data.json   the content of the book, from book/export.typ
build/public/     the web edition: static files, ready to serve
"""

import json
import os
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BUILD = ROOT / "build"
PUBLIC = BUILD / "public"

# The reader shows images of the print pages.
PPI = 150
WEBP_QUALITY = "82"


def typst(command: str, *args: str) -> str:
    """Run Typst with the fonts of the repository only. A warning is an error."""
    options = ["--root", str(ROOT), "--font-path", str(ROOT / "assets" / "fonts"), "--ignore-system-fonts"]
    # The environment has a fixed date, so the same source gives the same PDF.
    env = os.environ | {"SOURCE_DATE_EPOCH": "0"}
    result = subprocess.run(
        ["typst", command, *options, *args], cwd=ROOT, env=env, capture_output=True, text=True, check=False
    )
    if result.returncode or "warning:" in result.stderr:
        sys.exit(f"build: typst {command} failed\n{result.stderr}")
    return result.stdout


def to_webp(png: Path) -> str:
    name = f"{png.stem}.webp"
    subprocess.run(["cwebp", "-quiet", "-q", WEBP_QUALITY, png, "-o", PUBLIC / "pages" / name], check=True)
    return name


def main() -> None:
    shutil.rmtree(BUILD, ignore_errors=True)
    (PUBLIC / "pages").mkdir(parents=True)
    png = BUILD / "png"
    png.mkdir()

    typst("compile", "book/main.typ", "build/datum.pdf")
    typst("compile", "--ppi", str(PPI), "book/main.typ", "build/png/page-{0p}.png")
    # `page-07.png` and `page-007.png` depend on the page count. The sorted order does not.
    with ThreadPoolExecutor() as pool:
        pages = list(pool.map(to_webp, sorted(png.iterdir())))
    shutil.rmtree(png)

    data = json.loads(typst("eval", 'import "/book/export.typ": book; book'))
    data["pages"] = pages
    (BUILD / "data.json").write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")))

    subprocess.run([sys.executable, ROOT / "tools" / "site.py"], check=True)
    print(f"build: {len(pages)} pages in build/datum.pdf, the web edition in build/public/")


if __name__ == "__main__":
    main()
