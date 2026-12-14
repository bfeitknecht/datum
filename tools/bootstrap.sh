#!/usr/bin/env bash
# Local, offline-capable build toolchain for datum.
#   .venv/           Python venv with `typst` (Typst 0.15.x) and `pypdfium2` (PDF raster)
#   .cache/packages  vendored Typst Universe packages (@preview/thyme and its deps)
# Everything lands in gitignored directories; nothing here is part of the book's source.
set -euo pipefail
cd "$(dirname "$0")/.."

PY=${PYTHON:-python3}
if [ ! -x .venv/bin/python ]; then
  "$PY" -m venv .venv
fi
.venv/bin/pip install -q --disable-pip-version-check "typst==0.15.2" "pypdfium2>=4.30" "pillow>=10" "segno>=1.6"
.venv/bin/typst --version

mkdir -p .cache/packages
.venv/bin/python tools/fetch-typst-packages.py .cache/packages
