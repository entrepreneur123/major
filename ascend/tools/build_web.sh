#!/usr/bin/env bash
# build_web.sh <project_dir> <out_dir>
#
# Headless Web export for Godot 4.7.x:
#   1. godot --headless --path P --import
#   2. script check: load() every res://**/*.gd headless (catches parse errors the export ignores)
#   3. godot --headless --path P --export-debug "Web" <out_dir>/index.html
#   4. fail loudly on any Godot error line in the logs, then check the expected files exist.
#
# Serve + open:  (cd <out_dir> && python3 -m http.server 8060 --bind 127.0.0.1)  ->  http://127.0.0.1:8060/index.html
# With variant/thread_support=false (the template's "Web" preset) no COOP/COEP headers are needed.
#
# Environment:
#   GODOT    Godot editor binary            PRESET   preset name in export_presets.cfg (default "Web")
#   MODE     debug (default) | release      ALLOW_ERRORS_REGEX   extended regex of error lines to tolerate
#   SKIP_SCRIPT_CHECK=1  skip step 2
#   TIMEOUT  seconds per Godot invocation (default 900)
#   GODOT_SHARED_EDITOR_SETTINGS=1 / GODOT_BUILD_CONFIG_HOME   same meaning as in build_android.sh
set -euo pipefail

GODOT="${GODOT:-godot}"   # Godot 4.7.x editor binary: set GODOT=/path/to/godot if it is not on PATH
GODOT="$(command -v "$GODOT" 2>/dev/null || echo "$GODOT")"
PRESET="${PRESET:-Web}"
MODE="${MODE:-debug}"
TIMEOUT="${TIMEOUT:-900}"
ALLOW_ERRORS_REGEX="${ALLOW_ERRORS_REGEX:-}"

die() { echo "[build_web] ERROR: $*" >&2; exit 1; }
say() { echo "[build_web] $*"; }

[ $# -eq 2 ] || die "usage: $0 <project_dir> <out_dir>"
[ -d "$1" ] || die "project dir not found: $1"
PROJECT="$(cd "$1" && pwd)"
case "$2" in /*) OUT_DIR="$2" ;; *) OUT_DIR="$PWD/$2" ;; esac
case "$MODE" in debug|release) ;; *) die "MODE must be debug or release" ;; esac
[ -x "$GODOT" ] || die "Godot binary not found/executable: $GODOT"
[ -f "$PROJECT/project.godot" ] || die "no project.godot in $PROJECT"
[ -f "$PROJECT/export_presets.cfg" ] || die "no export_presets.cfg in $PROJECT (copy export_presets.cfg.template)"
grep -q -F "name=\"$PRESET\"" "$PROJECT/export_presets.cfg" || die "preset \"$PRESET\" not found in export_presets.cfg"
case "$OUT_DIR/" in "$PROJECT"/*) say "note: out dir is inside the project; add a .gdignore file to it so Godot does not import the export" ;; esac
mkdir -p "$OUT_DIR"
IMPORT_LOG="$OUT_DIR/build.import.log"
CHECK_LOG="$OUT_DIR/build.check.log"
EXPORT_LOG="$OUT_DIR/build.export.log"

if [ "${GODOT_SHARED_EDITOR_SETTINGS:-0}" != "1" ]; then
	export XDG_CONFIG_HOME="${GODOT_BUILD_CONFIG_HOME:-$HOME/.cache/godot-build/config}"
	mkdir -p "$XDG_CONFIG_HOME"
fi

# scan_log FILE LABEL — exit 1 if Godot printed an error. ANSI colours are stripped first.
scan_log() {
	local file="$1" label="$2" clean hits warns
	clean="$(sed -e 's/\x1b\[[0-9;]*[A-Za-z]//g' "$file")"
	hits="$(printf '%s\n' "$clean" | grep -n -E 'SCRIPT ERROR|ERROR:|Parse Error|USER ERROR|Cannot export project|Project export .* failed' || true)"
	if [ -n "$ALLOW_ERRORS_REGEX" ] && [ -n "$hits" ]; then
		hits="$(printf '%s\n' "$hits" | grep -v -E "$ALLOW_ERRORS_REGEX" || true)"
	fi
	warns="$(printf '%s\n' "$clean" | grep -n -E 'WARNING:' || true)"
	if [ -n "$warns" ]; then
		say "$label warnings (not fatal):"; printf '%s\n' "$warns" | sed 's/^/    /'
	fi
	if [ -n "$hits" ]; then
		echo "[build_web] FAILED: Godot errors during $label (full log: $file):" >&2
		printf '%s\n' "$hits" | sed 's/^/    /' >&2
		exit 1
	fi
}

# --- script check: load() every .gd so parse/analyzer errors are printed ----------------------------
# Needed because 4.7.2 exits 0 and still writes the package when a script has a parse error, and a broken
# script that no loaded scene references prints nothing at all during --import/--export-*.
# Must run AFTER --import (class_name types need .godot/global_script_class_cache.cfg) and as a SceneTree
# script in _initialize() (autoload singletons are registered by then; `--check-only --script` does not know
# them and reports false "Identifier not found" errors). Autoload _ready() functions do run once, headless.
run_script_check() {
	local log="$1" tmpdir rc=0
	tmpdir="$(mktemp -d)"
	cat > "$tmpdir/check_scripts.gd" <<'GDSCRIPT'
extends SceneTree

func _initialize() -> void:
	var n := 0
	var stack: Array[String] = ["res://"]
	while not stack.is_empty():
		var dir_path: String = stack.pop_back()
		var d := DirAccess.open(dir_path)
		if d == null:
			continue
		d.list_dir_begin()
		var f := d.get_next()
		while f != "":
			var p := dir_path.path_join(f)
			if d.current_is_dir():
				if not f.begins_with(".") and f != "addons" and not FileAccess.file_exists(p.path_join(".gdignore")):
					stack.append(p)
			elif f.get_extension() == "gd":
				n += 1
				ResourceLoader.load(p)  # errors are printed as "SCRIPT ERROR: ..." and caught by the log scan
			f = d.get_next()
	print("CHECK_SCRIPTS checked=", n)
	quit()
GDSCRIPT
	timeout "$TIMEOUT" "$GODOT" --headless --path "$PROJECT" -s "$tmpdir/check_scripts.gd" > "$log" 2>&1 || rc=$?
	rm -rf "$tmpdir"
	scan_log "$log" "script check"
	[ "$rc" -eq 0 ] || die "script check exited with code $rc (log: $log)"
	grep -q 'CHECK_SCRIPTS checked=' "$log" || die "script check did not run to completion (log: $log)"
	say "          $(grep -o 'CHECK_SCRIPTS checked=[0-9]*' "$log" | head -n 1 | sed 's/CHECK_SCRIPTS checked=//') scripts OK"
}

say "godot:   $("$GODOT" --version | head -n 1)"
say "project: $PROJECT   preset: $PRESET   mode: $MODE"

say "step 1/3: import  (log: $IMPORT_LOG)"
rc=0
timeout "$TIMEOUT" "$GODOT" --headless --path "$PROJECT" --import > "$IMPORT_LOG" 2>&1 || rc=$?
scan_log "$IMPORT_LOG" "import"
[ "$rc" -eq 0 ] || die "import exited with code $rc (log: $IMPORT_LOG)"

if [ "${SKIP_SCRIPT_CHECK:-0}" != "1" ]; then
	say "step 2/3: script check  (log: $CHECK_LOG)"
	run_script_check "$CHECK_LOG"
fi

say "step 3/3: export-$MODE  (log: $EXPORT_LOG)"
rm -f "$OUT_DIR/index.html" "$OUT_DIR/index.js" "$OUT_DIR/index.wasm" "$OUT_DIR/index.pck"
# 4.7.2 can exit 0 and still write files when the log has errors: never leave a loadable index.html behind.
BUILD_OK=0
trap '[ "$BUILD_OK" = "1" ] || rm -f "$OUT_DIR/index.html"' EXIT
rc=0
timeout "$TIMEOUT" "$GODOT" --headless --path "$PROJECT" "--export-$MODE" "$PRESET" "$OUT_DIR/index.html" > "$EXPORT_LOG" 2>&1 || rc=$?
scan_log "$EXPORT_LOG" "export"
[ "$rc" -eq 0 ] || die "export exited with code $rc (log: $EXPORT_LOG)"
for f in index.html index.js index.wasm index.pck; do
	[ -s "$OUT_DIR/$f" ] || die "export reported success but $OUT_DIR/$f is missing or empty (log: $EXPORT_LOG)"
done

BUILD_OK=1
THREADS="$(grep -o 'GODOT_THREADS_ENABLED = [a-z]*' "$OUT_DIR/index.html" | head -n 1 | sed 's/.*= //')"
TOTAL=0
for f in "$OUT_DIR"/index.*; do TOTAL=$((TOTAL + $(stat -c %s "$f"))); done
say "OK: $OUT_DIR/index.html"
for f in "$OUT_DIR"/index.*; do printf '    %10d  %s\n' "$(stat -c %s "$f")" "$(basename "$f")"; done
echo "    total: $TOTAL bytes ($((TOTAL / 1024 / 1024)) MiB uncompressed; index.wasm gzip -9: $(gzip -9 -c "$OUT_DIR/index.wasm" | wc -c) bytes)"
echo "    threads: ${THREADS:-?}  (false = no COOP/COEP headers needed)"
echo "    serve:   (cd '$OUT_DIR' && python3 -m http.server 8060 --bind 127.0.0.1)"
