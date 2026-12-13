#!/usr/bin/env python3
"""Build everything datum ships: the print PDF, the page images, and the static site.

    tools/build.py            # book + web, into build/
    tools/build.py book       # only build/datum.pdf
    tools/build.py pages      # only the page images (from build/datum.pdf)
    tools/build.py web        # only the site (into build/public/)
    tools/build.py preview    # a few pages as PNG, for design review
    tools/build.py check      # the lint (links, classes, prose length)

Run `tools/bootstrap.sh` once first: it installs the compiler and vendors the packages.
"""
from __future__ import annotations

import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

import pypdfium2 as pdfium
import typst
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
BUILD = ROOT / "build"
PACKAGES = ROOT / ".cache" / "packages"
FONTS = ROOT / "assets" / "fonts"
PUBLIC = BUILD / "public"

# Page images: the web reader is a facsimile of the print pages.
PPI = 150
WEBP_QUALITY = 82

COMPILE = dict(
    root=str(ROOT),
    package_path=str(PACKAGES),
    font_paths=[str(FONTS)],
    ignore_system_fonts=True,
)


def log(msg: str) -> None:
    print(f"  {msg}", flush=True)


def compile_pdf(src: Path, out: Path) -> None:
    out.parent.mkdir(parents=True, exist_ok=True)
    typst.compile(str(src), output=str(out), **COMPILE)


def build_book() -> Path:
    pdf = BUILD / "datum.pdf"
    log("compiling the book (A4 portrait)")
    compile_pdf(ROOT / "book" / "main.typ", pdf)
    with pdfium.PdfDocument(str(pdf)) as doc:
        log(f"book: {len(doc)} pages, {pdf.stat().st_size // 1024} KB")
    return pdf


def build_pages(pdf: Path) -> dict:
    """Render every PDF page to a WebP facsimile and describe the book for the reader."""
    out = BUILD / "web" / "pages"
    if out.exists():
        shutil.rmtree(out)
    out.mkdir(parents=True)

    pages = []
    with pdfium.PdfDocument(str(pdf)) as doc:
        scale = PPI / 72
        for i in range(len(doc)):
            img = doc[i].render(scale=scale).to_pil().convert("RGB")
            name = f"page-{i + 1:03d}.webp"
            img.save(out / name, "WEBP", quality=WEBP_QUALITY, method=6)
            pages.append({"file": name, "w": img.width, "h": img.height})
        log(f"pages: {len(pages)} images at {PPI} ppi")

    # Structure for the reader: the book's own pagination, so a page number in the
    # reader is the page number in the print.
    meta = ROOT / "book" / "toc.json"
    toc = json.loads(meta.read_text()) if meta.exists() else {}

    # The reader needs the page list; the site generator needs the book's structure. Two
    # files, because `web/data.json` is owned by `web/data.py` (the book's contents) and
    # this one is owned by the build (the facsimiles).
    (ROOT / "web" / "pages.json").write_text(json.dumps(pages, separators=(",", ":")))
    log(f"pages: wrote web/pages.json ({len(pages)} entries)")
    return {"pages": pages, "toc": toc, "ppi": PPI}


def build_web() -> None:
    """Regenerate data.json (from the book), data.js, the site, and its assets."""
    log("exporting the book's contents")
    run_py(ROOT / "web" / "data.py")
    run_py(ROOT / "tools" / "make-data-js.py")
    log("generating the site")
    run_py(ROOT / "tools" / "site.py")


def run_py(script: Path) -> None:
    result = subprocess.run([sys.executable, str(script)], cwd=ROOT, capture_output=True, text=True)
    if result.stdout.strip():
        for line in result.stdout.strip().splitlines():
            log(line.strip())
    if result.returncode != 0:
        print(result.stderr, file=sys.stderr)
        raise SystemExit(result.returncode)


def preview(page_numbers: list[int]) -> None:
    """PNG renders at print resolution, for looking at the design."""
    pdf = BUILD / "datum.pdf"
    if not pdf.exists():
        pdf = build_book()
    out = BUILD / "preview"
    out.mkdir(exist_ok=True)
    with pdfium.PdfDocument(str(pdf)) as doc:
        for n in page_numbers:
            if 1 <= n <= len(doc):
                path = out / f"page-{n:03d}.png"
                doc[n - 1].render(scale=2.2).to_pil().save(path)
                log(str(path.relative_to(ROOT)))


def main() -> int:
    cmd = sys.argv[1] if len(sys.argv) > 1 else "all"
    if cmd in ("all", "book"):
        build_book()
    if cmd in ("all", "pages", "web"):
        pdf = BUILD / "datum.pdf"
        if not pdf.exists():
            pdf = build_book()
        build_pages(pdf)
    if cmd in ("all", "web"):
        build_web()
    if cmd in ("all-web", "check"):
        run_py(ROOT / "tools" / "check.py")
    if cmd == "preview":
        nums = [int(a) for a in sys.argv[2:]] or [1]
        preview(nums)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
