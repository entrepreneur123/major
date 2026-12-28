#!/usr/bin/env bash
# site.sh [git ref | project dir] [out_dir]
#
# The PC play page, in one command: web export + the page around it, ready to be put on a site.
#   ascend/tools/site.sh                 the newest version among the pushed branches
#   ascend/tools/site.sh main            a given branch, tag or commit
#   ascend/tools/site.sh ascend          a project folder as it stands, uncommitted changes included
# Output: dist/site/ (default). It is served as plain files: no special headers, no server code.
#
# The engine (engine-*.json, page.js, *.worklet.js) is the same for every version of the game: an update of a site that
# already has it needs index.html and game-*.json only.
#
# Godot 4.7 and its web template are fetched once when GODOT is not set and godot is not on PATH.
# This script deletes nothing: its working files stay in the system's temp folder.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(cd "$HERE/../.." && pwd)"
SRC="${1:-}"
OUT="${2:-$REPO/dist/site}"
GODOT_VERSION="4.7-stable"
WORK="$(mktemp -d)"

say() { echo "[site] $*"; }
die() { echo "[site] ERROR: $*" >&2; exit 1; }
version_of() { sed -n 's/^config\/version="\(.*\)"/\1/p'; }

# --- the engine ---------------------------------------------------------------------------------------
get_godot() {
	local cache="$HOME/.cache/godot-site" url="https://github.com/godotengine/godot/releases/download/$GODOT_VERSION"
	local bin="Godot_v${GODOT_VERSION}_linux.x86_64.zip" tpl="Godot_v${GODOT_VERSION}_export_templates.tpz"
	local dest="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/${GODOT_VERSION/-/.}"
	mkdir -p "$cache" "$dest"
	if [ ! -x "$cache/godot" ] || [ ! -f "$dest/web_nothreads_release.zip" ]; then
		curl -fsSL --retry 3 -o "$WORK/sums" "$url/SHA512-SUMS.txt"
	fi
	if [ ! -x "$cache/godot" ]; then
		say "fetching Godot $GODOT_VERSION"
		curl -fsSL --retry 3 -o "$WORK/$bin" "$url/$bin"
		(cd "$WORK" && grep -F "  $bin" sums | sha512sum -c --quiet) || die "checksum of $bin does not match"
		unzip -qo "$WORK/$bin" -d "$WORK"
		mv "$WORK/Godot_v${GODOT_VERSION}_linux.x86_64" "$cache/godot"
	fi
	if [ ! -f "$dest/web_nothreads_release.zip" ]; then
		say "fetching the web template (1.3 GB, once)"
		curl -fsSL --retry 3 -o "$WORK/$tpl" "$url/$tpl"
		(cd "$WORK" && grep -F "  $tpl" sums | sha512sum -c --quiet) || die "checksum of $tpl does not match"
		unzip -qoj "$WORK/$tpl" templates/version.txt templates/web_nothreads_release.zip templates/web_nothreads_debug.zip -d "$dest"
	fi
	GODOT="$cache/godot"
}
if [ -z "${GODOT:-}" ]; then
	if command -v godot > /dev/null; then GODOT="$(command -v godot)"; else get_godot; fi
fi
export GODOT

# --- which version ------------------------------------------------------------------------------------
if [ -n "$SRC" ] && [ -f "$SRC/project.godot" ]; then
	PROJECT="$(cd "$SRC" && pwd)"
	WHAT="$(git -C "$PROJECT" rev-parse --short HEAD 2>/dev/null || echo local)"
	[ -z "$(git -C "$PROJECT" status --porcelain -- . 2>/dev/null)" ] || WHAT="$WHAT+"
else
	git -C "$REPO" fetch -q origin '+refs/heads/*:refs/remotes/origin/*'
	if [ -z "$SRC" ]; then
		SRC="$(git -C "$REPO" for-each-ref --format='%(refname) %(committerdate:unix)' refs/remotes/origin \
			| while read -r ref at; do
				v="$(git -C "$REPO" show "$ref:ascend/project.godot" 2>/dev/null | version_of || true)"
				[ -z "$v" ] || echo "$v $at $ref"
			done | sort -k1,1V -k2,2n | tail -n 1 | cut -d' ' -f3)"
		[ -n "$SRC" ] || die "no branch with ascend/project.godot"
	elif git -C "$REPO" rev-parse -q --verify "origin/$SRC^{commit}" > /dev/null; then
		SRC="origin/$SRC"
	fi
	mkdir -p "$WORK/src"
	git -C "$REPO" archive "$SRC" ascend | tar -x -C "$WORK/src"
	PROJECT="$WORK/src/ascend"
	WHAT="$(git -C "$REPO" rev-parse --short "$SRC^{commit}")"
fi
VERSION="$(version_of < "$PROJECT/project.godot")"
say "ASCEND $VERSION ($WHAT) from ${SRC#refs/remotes/}"

# --- build and pack -----------------------------------------------------------------------------------
# (Godot 4.7 itself crashes now and then while it imports, about one time in ten: what is really wrong fails twice)
export MODE=release
"$HERE/build_web.sh" "$PROJECT" "$WORK/web" || { say "once more"; "$HERE/build_web.sh" "$PROJECT" "$WORK/web"; }
mkdir -p "$OUT"
cp "$WORK/web/index.js" "$OUT/page.js"
cp "$WORK/web/index.audio.worklet.js" "$WORK/web/index.audio.position.worklet.js" "$OUT/"
python3 - "$HERE/site/index.html" "$WORK/web" "$OUT" "$VERSION" "$WHAT" <<'PY'
# The engine (gzip: 39 MB as it is) and the game's data as JSON files of {"data": base64}: some hosts serve no other kind of
# binary file than pictures, sounds and fonts, and none larger than some 30 MB.
import base64, gzip, hashlib, json, os, sys
page, web, out, version, what = sys.argv[1:]
PART = 12 * 1024 * 1024
read = lambda name: open(os.path.join(web, name), "rb").read()
files = {}
for name, data in {"engine": gzip.compress(read("index.wasm"), 9, mtime=0), "game": read("index.pck")}.items():
    files[name] = []
    for i in range(0, len(data), PART):
        text = json.dumps({"data": base64.b64encode(data[i:i + PART]).decode()}).encode()
        part = f"{name}-{i // PART + 1}.json"
        open(os.path.join(out, part), "wb").write(text)
        files[name].append({"name": part, "size": len(text), "sha256": hashlib.sha256(text).hexdigest()})
html = open(page, encoding="utf-8").read()
for key, value in {"__VERSION__": version, "__BUILD__": what, "__FILES__": json.dumps(files)}.items():
    assert key in html, key
    html = html.replace(key, value)
open(os.path.join(out, "index.html"), "w", encoding="utf-8").write(html)
PY
say "OK: $OUT"
ls -l "$OUT" | awk 'NR > 1 { printf "    %10d  %s\n", $5, $9 }'
