#!/usr/bin/env python3
"""Render site pages to PNG for design review, without a browser.

WeasyPrint lays out the HTML/CSS to PDF; pypdfium2 rasterises it. It is not a browser
(no `@layer` cascade, no JS, partial grid), but it is enough to judge type, colour,
rhythm and the general composition.
"""
import sys
from pathlib import Path

import pypdfium2 as pdfium
import weasyprint

ROOT = Path(__file__).resolve().parent.parent
PUBLIC = ROOT / "build" / "public"
OUT = ROOT / "build" / "web-preview"


def main() -> int:
    pages = sys.argv[1:] or ["index.html", "weeks/7.html", "print.html"]
    OUT.mkdir(parents=True, exist_ok=True)
    for page in pages:
        html = weasyprint.HTML(filename=str(PUBLIC / page), base_url=str(PUBLIC))
        doc = html.render()
        pdf_path = OUT / (page.replace("/", "_") + ".pdf")
        doc.write_pdf(pdf_path)
        with pdfium.PdfDocument(str(pdf_path)) as pdf:
            for i in range(min(len(pdf), 3)):
                img = pdf[i].render(scale=1.4).to_pil()
                img.save(OUT / f"{page.replace('/', '_')}-{i + 1}.png")
        print(f"  {page}: {len(doc.pages)} page(s)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
