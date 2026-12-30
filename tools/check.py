"""Check the build output: files, links, anchors, CSS classes and record links. Run it with `just test`.

tools/music.py checks the music, and the Typst source checks that each page fits.
"""

import base64
import json
import re
import sys
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PUBLIC = ROOT / "build" / "public"


def check_page(page: Path, defined: set[str]) -> list[str]:
    text = page.read_text()
    problems = []
    for target in re.findall(r'(?:href|src)="([^"]+)"', text):
        if target.startswith("https://"):
            continue
        path, _, anchor = target.partition("#")
        file = (page.parent / path.split("?")[0]).resolve() if path else page
        if not file.is_file():
            problems.append(f"broken link {target}")
        elif anchor and f'id="{anchor}"' not in file.read_text():
            problems.append(f"no anchor for {target}")
    used = {name for names in re.findall(r'class="([^"]+)"', text) for name in names.split()}
    problems += [f"class {name} has no CSS rule" for name in sorted(used - defined)]
    return [f"{page.relative_to(PUBLIC)}: {problem}" for problem in problems]


def check_link(week: dict) -> list[str]:
    """The polyphony link must give back the records of the week."""
    payload = week["link"].partition("#v1.")[2]
    data = zlib.decompress(base64.urlsafe_b64decode(payload + "=" * (-len(payload) % 4)), -15)
    if json.loads(data.decode().replace("'", "’"))["tracks"] != week["listen"]:
        return [f"week {week['n']}: the polyphony link has other records"]
    return []


def main() -> None:
    defined = set(re.findall(r"\.([a-zA-Z][\w-]*)", (PUBLIC / "styles.css").read_text()))
    weeks = json.loads((ROOT / "build" / "weeks.json").read_text())
    pages = [PUBLIC / "index.html", *(PUBLIC / "weeks" / f"{w['n']}.html" for w in weeks)]
    problems = [problem for page in pages for problem in check_page(page, defined)]
    problems += [problem for week in weeks for problem in check_link(week)]
    if problems:
        sys.exit("check: " + "\ncheck: ".join(problems))
    print(f"check: {len(pages)} pages are correct")


if __name__ == "__main__":
    main()
