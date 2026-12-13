#!/usr/bin/env python3
"""Tiny CLI wrapper around the `typst` Python bindings.

`typst` ships as a library in this environment (the PyPI `typst` wheel exposes no console
script), and the bindings take `package_path` per call, which is what keeps builds offline.

Usage: tools/typst.py <input.typ> <output> [--format html|pdf|png|svg|bundle] [--ppi N]
"""
import argparse
import os
import sys

import typst

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PACKAGES = os.path.join(ROOT, ".cache", "packages")
FONTS = os.path.join(ROOT, "assets", "fonts")


def main() -> int:
    p = argparse.ArgumentParser()
    p.add_argument("input")
    p.add_argument("output")
    p.add_argument("--format")
    p.add_argument("--ppi", type=int)
    p.add_argument("--root")
    a = p.parse_args()
    kwargs = dict(
        package_path=PACKAGES,
        font_paths=[FONTS, "/usr/share/fonts/truetype/dejavu"],
        ignore_system_fonts=True,
    )
    if a.root:
        kwargs["root"] = a.root
    if a.format:
        kwargs["format"] = a.format
    if a.ppi:
        kwargs["ppi"] = a.ppi
    try:
        result = typst.compile(a.input, output=a.output, **kwargs)
    except Exception as e:  # noqa: BLE001
        print(e, file=sys.stderr)
        return 1
    if isinstance(result, tuple) and len(result) == 2:
        print(str(result[1]), file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
