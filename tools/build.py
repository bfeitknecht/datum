"""Build the book and the web edition into build/. Run it with `just build`.

build/weeks.json, build/scores/   the checked music, from tools/music.py
build/datum.pdf                   all four issues, A5 pages, for the screen
build/datum-1.pdf … datum-4.pdf   the booklets: A4 sheets to print, fold and staple
build/public/                     the web edition: static files, ready to serve
"""

import hashlib
import os
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BUILD = ROOT / "build"
PUBLIC = BUILD / "public"
ISSUES = 4


def typst(*args: str) -> None:
    """Run Typst with the fonts of the repository only. A warning is an error."""
    options = ["--root", str(ROOT), "--font-path", str(ROOT / "assets" / "fonts"), "--ignore-system-fonts"]
    # The environment has a fixed date, so the same source gives the same PDF.
    env = os.environ | {"SOURCE_DATE_EPOCH": "0"}
    result = subprocess.run(
        ["typst", "compile", *options, *args], cwd=ROOT, env=env, capture_output=True, text=True, check=False
    )
    # Typst warns that its web target is new. That is not about this source.
    lines = [line for line in result.stderr.splitlines() if "bundle export is experimental" not in line]
    if result.returncode or any("warning:" in line for line in lines):
        sys.exit(f"build: typst {args[-1]} failed\n{result.stderr}")


def booklet(issue: int) -> None:
    typst("--input", f"issue={issue}", "book/booklet.typ", f"build/datum-{issue}.pdf")


def web() -> None:
    """The pages come from web/site.typ, with thyme. The other files are copies."""
    stamp = hashlib.sha256((BUILD / "datum.pdf").read_bytes()).hexdigest()[:10]
    bundle = ("--features", "html,bundle", "--format", "bundle")
    typst(*bundle, "--input", f"stamp={stamp}", "web/site.typ", "build/public")
    for name in ("scores", "fonts"):
        (PUBLIC / name).mkdir(exist_ok=True)
    for path in BUILD.glob("*.pdf"):
        shutil.copy(path, PUBLIC)
    for number, path in enumerate(sorted(BUILD.glob("cover-*.png")), 1):
        shutil.copy(path, PUBLIC / f"cover-{number}.png")
    for path in (BUILD / "scores").glob("*.svg"):
        shutil.copy(path, PUBLIC / "scores")
    for path in (ROOT / "assets" / "fonts").glob("*.woff2"):
        shutil.copy(path, PUBLIC / "fonts")


def main() -> None:
    # build/public/ stays, because `just serve` shows it during the build. The new files replace the old ones.
    BUILD.mkdir(exist_ok=True)
    for path in BUILD.iterdir():
        if path.is_file():
            path.unlink()
        elif path.name != "public":
            shutil.rmtree(path)
    subprocess.run([sys.executable, ROOT / "tools" / "music.py"], check=True)
    typst("book/main.typ", "build/datum.pdf")
    with ThreadPoolExecutor() as pool:
        list(pool.map(booklet, range(1, ISSUES + 1)))
    # The pictures of the covers, for the web edition
    typst("--pages", "1,33,65,97", "--ppi", "110", "book/main.typ", "build/cover-{0p}.png")
    web()
    print("build: build/datum.pdf, four booklets, and the web edition in build/public/")


if __name__ == "__main__":
    try:
        main()
    except subprocess.CalledProcessError as error:
        # The script that failed has said why.
        sys.exit(error.returncode)
