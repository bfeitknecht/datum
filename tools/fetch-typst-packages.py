#!/usr/bin/env python3
"""Vendor the Typst Universe packages that the book imports into a local cache.

Typst resolves `@preview/<name>:<version>` from `--package-path` first, so pointing the
compiler at the directory this script fills makes builds work offline and reproducible.

packages.typst.org (the normal source) is unreachable from the build sandbox, so packages
are mirrored out of the `typst/packages` GitHub repository through the contents API.

Usage: tools/fetch-typst-packages.py <target-dir> [name:version ...]
"""
from __future__ import annotations

import base64
import json
import os
import sys
import urllib.request

GH = "https://api.github.com"
REPO = "typst/packages"
# Packages imported by @preview/thyme 0.6.0 (the site engine), plus thyme itself.
DEFAULT = [
    "thyme:0.6.0",
    "syndicate:0.1.0",
    "cheq:0.4.0",
    "marge:0.1.0",
    "merman:0.6.0",
    "showybox:2.0.4",
    "tablem:0.3.0",
    "zebraw:0.6.3",
    # Used by the week pages: QR codes for the listen links (cades runs on jogs).
    "cades:0.3.1",
    "jogs:0.2.4",
]


def api(url: str) -> bytes:
    req = urllib.request.Request(url, headers={"Accept": "application/vnd.github+json"})
    token = os.environ.get("GITHUB_TOKEN") or os.environ.get("GH_TOKEN")
    if token:
        req.add_header("Authorization", f"Bearer {token}")
    with urllib.request.urlopen(req, timeout=180) as r:
        return r.read()


def blob(sha: str) -> bytes:
    """Fetch a file by blob SHA: no filenames in the URL, so spaces and quotes are fine."""
    payload = json.loads(api(f"{GH}/repos/{REPO}/git/blobs/{sha}"))
    if payload.get("encoding") == "base64":
        return base64.b64decode(payload["content"])
    # Blobs over ~1 MB come back as raw bytes with encoding "none".
    return api(f"{GH}/repos/{REPO}/git/blobs/{sha}")


def contents(path: str) -> list[dict]:
    return json.loads(api(f"{GH}/repos/{REPO}/contents/{path}?ref=main"))


def fetch_tree(src: str, dest: str) -> int:
    """Recursively copy one directory of the packages repo."""
    n = 0
    for entry in contents(src):
        out = os.path.join(dest, entry["name"])
        if entry["type"] == "dir":
            n += fetch_tree(entry["path"], out)
        elif entry["type"] == "file":
            os.makedirs(os.path.dirname(out), exist_ok=True)
            raw = blob(entry["sha"])
            with open(out, "wb") as f:
                f.write(raw)
            n += 1
    return n


def main() -> None:
    target = sys.argv[1]
    specs = sys.argv[2:] or DEFAULT
    os.makedirs(target, exist_ok=True)
    print(f"Vendoring {len(specs)} package(s) into {target}")
    for spec in specs:
        name, version = spec.split(":")
        dest = os.path.join(target, "preview", name, version)
        if os.path.exists(os.path.join(dest, "typst.toml")):
            print(f"  {name}:{version} (cached)")
            continue
        n = fetch_tree(f"packages/preview/{name}/{version}", dest)
        print(f"  {name}:{version}  {n} files")


if __name__ == "__main__":
    main()
