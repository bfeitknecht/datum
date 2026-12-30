# The commands for this repository.

# List the commands
default:
    @just --list

# Serve the web edition with live reload on http://127.0.0.1:8080
[arg("port", long)]
serve port="8080": build
    #!/usr/bin/env bash
    set -euo pipefail
    watchexec --quiet --postpone --watch book --watch web --watch tools --watch assets -- uv run --locked tools/build.py &
    trap 'kill $!' EXIT
    live-server --host 127.0.0.1 --port {{ quote(port) }} build/public

# Build the book in build/datum.pdf and the web edition in build/public/
build:
    uv run --locked tools/build.py

# Remake files that Git keeps: --fonts (assets/fonts), --links (book/listen-links.typ). Both use the network.
[arg("fonts", long, value="yes")]
[arg("links", long, value="yes")]
generate fonts="" links="":
    #!/usr/bin/env bash
    set -euo pipefail
    if [[ -z "{{ fonts + links }}" ]]; then echo "generate: choose --fonts or --links"; fi
    if [[ -n "{{ fonts }}" ]]; then uv run --locked --group fonts tools/fonts.py; fi
    if [[ -n "{{ links }}" ]]; then uv run --locked tools/links.py; fi

# Format every file (treefmt.toml). --check only reports.
[arg("check", long, value="--ci")]
fmt check="":
    treefmt {{ check }}

# Build, then check the links, the CSS classes, the page count and the text lengths
test: build
    uv run --locked tools/check.py

# Everything CI runs: format, lint, build, tests
check: (fmt "--ci") _lint test

_lint:
    uv sync --locked --quiet --group fonts
    ruff check .
    ty check

# Remove build output
clean:
    rm -rf build

# Tag the next version and push. --check only validates. Pre-release: --pre rc
[arg("check", long, value="yes")]
[arg("major", long, value="major")]
[arg("minor", long, value="minor")]
[arg("patch", long, value="patch")]
[arg("pre", long)]
[group("on request")]
release major="" minor="" patch="" pre="" check="":
    #!/usr/bin/env bash
    set -euo pipefail
    # The tags on origin count. '~' sorts a pre-release before its version.
    current="$(git ls-remote --tags --refs origin 'v[0-9]*' | sed 's|.*/v||; s|-|~|' | sort -V | tail -n 1 | tr '~' '-')"
    version="$(just _next "${current:-0.0.0}" "{{ major + minor + patch }}" {{ quote(pre) }})"
    tag="v${version}"
    stop() { echo "release: $1" >&2; exit 1; }
    git fetch -q origin
    head="$(git rev-parse HEAD)"
    [[ -z "$(git status --porcelain)" ]] || stop "the working tree is not clean; commit first"
    [[ "${head}" == "$(git rev-parse origin/main)" ]] || stop "HEAD differs from origin/main; push or pull first"
    just check
    [[ -z "$(git status --porcelain)" && "${head}" == "$(git rev-parse HEAD)" ]] || stop "the checkout changed during the checks"
    if [[ -n "{{ check }}" ]]; then echo "release: ${tag} is ready"; exit; fi
    git tag -a --cleanup=whitespace "${tag}" "${head}" -m "Release ${version}"
    git push origin "refs/tags/${tag}"
    echo "release: pushed ${tag}"

# Print the version after `current`. A level ends a pre-release: 0.3.0-rc.1, minor, gives 0.3.0.
[positional-arguments]
_next current level pre="":
    #!/usr/bin/env bash
    set -euo pipefail
    [[ "$1" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)(-([a-z]+)\.([0-9]+))?$ ]] || { echo "version '$1' is not X.Y.Z or X.Y.Z-name.N" >&2; exit 1; }
    major="${BASH_REMATCH[1]}" minor="${BASH_REMATCH[2]}" patch="${BASH_REMATCH[3]}" name="${BASH_REMATCH[5]}" number="${BASH_REMATCH[6]}"
    [[ "$3" =~ ^[a-z]*$ ]] || { echo "--pre takes a name such as rc, alpha or preview" >&2; exit 1; }
    end=""
    if [[ -n "$name" && -z "$3" ]]; then end=yes; fi
    case "$2" in
        major) if [[ -z "$end" || "$minor.$patch" != 0.0 ]]; then major=$((major + 1)); fi; minor=0 patch=0 ;;
        minor) if [[ -z "$end" || "$patch" != 0 ]]; then minor=$((minor + 1)); fi; patch=0 ;;
        patch) if [[ -z "$end" ]]; then patch=$((patch + 1)); fi ;;
        "") [[ -n "$name" && -n "$3" ]] || { echo "choose one: --major, --minor or --patch" >&2; exit 1; } ;;
        *) echo "choose only one: --major, --minor or --patch" >&2; exit 1 ;;
    esac
    if [[ -z "$3" ]]; then echo "$major.$minor.$patch"
    elif [[ -z "$2" && "$name" == "$3" ]]; then echo "$major.$minor.$patch-$3.$((number + 1))"
    else echo "$major.$minor.$patch-$3.1"; fi
