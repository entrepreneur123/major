#!/usr/bin/env bash
# build_android.sh <project_dir> <out.apk>
#
# Headless Android APK export for Godot 4.7.x using the prebuilt export template (no Gradle):
#   1. setup_godot_android.sh  (idempotent; editor settings + debug keystore)
#   2. godot --headless --path P --import
#   3. script check: load() every res://**/*.gd headless (catches parse errors the export ignores)
#   4. godot --headless --path P --export-release "Android" out.apk
#   5. fail loudly on any Godot error line in the logs, then verify the APK (apksigner + aapt2; it must be allowed on the net).
#
# Environment:
#   GODOT    Godot editor binary            PRESET   preset name in export_presets.cfg (default "Android")
#   MODE     release (default) | debug
#            release = the player's engine: what is tried on a phone is what will be sold. The debug engine is slower (10-14 % more
#            CPU per frame, measured on Linux), so heat judged on it is judged wrong. Signed with
#            GODOT_ANDROID_KEYSTORE_RELEASE_{PATH,USER,PASSWORD} when these are set, else with the debug keystore (DEBUG_KEYSTORE*
#            of setup_godot_android.sh): an APK to try by hand, which goes over an earlier one that was signed with the same key.
#   TESTSHOP=1                              a build to try the shop, the ads and the revive in without a store: it asks for no money and
#                                           shows stand-ins (the feature "testshop", src/meta/ads.gd). NEVER for the store. Without it the
#                                           APK is what the store would get: no plugin in the project = no shop and no ads in it
#   ANDROID_SDK_PATH / JAVA_SDK_PATH        passed to setup_godot_android.sh
#   GODOT_SHARED_EDITOR_SETTINGS=1          use ~/.config/godot instead of a private config dir (see below)
#   GODOT_BUILD_CONFIG_HOME                 private config dir (default ~/.cache/godot-build/config)
#   ALLOW_ERRORS_REGEX                      extended regex of error lines to tolerate (default: none)
#   SKIP_SCRIPT_CHECK=1                     skip step 3
#   TIMEOUT                                 seconds per Godot invocation (default 900)
#
# Why a private config dir by default: every Godot *editor* process (--import/--export-*/--editor) rewrites
# editor_settings-4.7.tres when it EXITS, using the copy it loaded at start. With several Godot processes
# running on one machine, a late-exiting one silently reverts export/android/* edits. A private
# XDG_CONFIG_HOME makes the build independent of that. Export templates live under XDG_DATA_HOME, untouched.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GODOT="${GODOT:-godot}"   # Godot 4.7.x editor binary: set GODOT=/path/to/godot if it is not on PATH
GODOT="$(command -v "$GODOT" 2>/dev/null || echo "$GODOT")"
PRESET="${PRESET:-Android}"
MODE="${MODE:-release}"
TIMEOUT="${TIMEOUT:-900}"
ALLOW_ERRORS_REGEX="${ALLOW_ERRORS_REGEX:-}"

die() { echo "[build_android] ERROR: $*" >&2; exit 1; }
say() { echo "[build_android] $*"; }

[ $# -eq 2 ] || die "usage: $0 <project_dir> <out.apk>"
[ -d "$1" ] || die "project dir not found: $1"
PROJECT="$(cd "$1" && pwd)"
case "$2" in /*) OUT="$2" ;; *) OUT="$PWD/$2" ;; esac
case "$OUT" in *.apk) ;; *) die "output must end in .apk (got $OUT)" ;; esac
case "$MODE" in debug|release) ;; *) die "MODE must be debug or release" ;; esac
[ -x "$GODOT" ] || die "Godot binary not found/executable: $GODOT"
[ -f "$PROJECT/project.godot" ] || die "no project.godot in $PROJECT"
[ -f "$PROJECT/export_presets.cfg" ] || die "no export_presets.cfg in $PROJECT (copy export_presets.cfg.template)"
grep -q -F "name=\"$PRESET\"" "$PROJECT/export_presets.cfg" || die "preset \"$PRESET\" not found in export_presets.cfg"
mkdir -p "$(dirname "$OUT")"
IMPORT_LOG="$OUT.import.log"
CHECK_LOG="$OUT.check.log"
EXPORT_LOG="$OUT.export.log"
# Export to a temporary name and rename only after every check passed: 4.7.2 leaves an (unsigned or
# script-broken) APK behind on some failures, and a failed build must not look like a fresh artifact.
TMP_OUT="${OUT%.apk}.building.apk"
WORK=""
trap 'rm -f "$TMP_OUT" "$TMP_OUT.idsig"; [ -z "$WORK" ] || rm -rf "$WORK"' EXIT

SHOP="as in the store"
if [ "${TESTSHOP:-0}" = 1 ]; then      # (the preset in the project stays the store's: the feature goes into a copy)
	SHOP="TEST SHOP: not for the store"
	WORK="$(mktemp -d)"
	mkdir "$WORK/p"
	tar -C "$PROJECT" --exclude=./server -cf - . | tar -C "$WORK/p" -xf -
	PROJECT="$WORK/p"
	sed -i "/^name=\"$PRESET\"\$/,/^custom_features=/ s|^custom_features=\"\"|custom_features=\"testshop\"|" "$PROJECT/export_presets.cfg"
	grep -q '^custom_features="testshop"' "$PROJECT/export_presets.cfg" || die "could not switch the test shop on"
fi

if [ "${GODOT_SHARED_EDITOR_SETTINGS:-0}" != "1" ]; then
	export XDG_CONFIG_HOME="${GODOT_BUILD_CONFIG_HOME:-$HOME/.cache/godot-build/config}"
	mkdir -p "$XDG_CONFIG_HOME"
fi
GODOT="$GODOT" QUIET=1 "$HERE/setup_godot_android.sh" || die "setup_godot_android.sh failed"
SIGNED_BY="the debug keystore"
if [ "$MODE" = release ]; then
	if [ -n "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:-}" ]; then
		SIGNED_BY="the release keystore"
	else
		export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="${DEBUG_KEYSTORE:-${XDG_DATA_HOME:-$HOME/.local/share}/godot/keystores/debug.keystore}"
		export GODOT_ANDROID_KEYSTORE_RELEASE_USER="${DEBUG_KEYSTORE_USER:-androiddebugkey}"
		export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="${DEBUG_KEYSTORE_PASS:-android}"
	fi
fi

ANDROID_SDK_PATH="${ANDROID_SDK_PATH:-${ANDROID_HOME:-/root/android-sdk}}"
BUILD_TOOLS="$(dirname "$(ls -1 "$ANDROID_SDK_PATH"/build-tools/*/apksigner | sort -V | tail -n 1)")"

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
		echo "[build_android] FAILED: Godot errors during $label (full log: $file):" >&2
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
say "config:  ${XDG_CONFIG_HOME:-$HOME/.config}/godot"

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
rm -f "$OUT" "$OUT.idsig" "$TMP_OUT" "$TMP_OUT.idsig"
rc=0
timeout "$TIMEOUT" "$GODOT" --headless --path "$PROJECT" "--export-$MODE" "$PRESET" "$TMP_OUT" > "$EXPORT_LOG" 2>&1 || rc=$?
scan_log "$EXPORT_LOG" "export"
[ "$rc" -eq 0 ] || die "export exited with code $rc (log: $EXPORT_LOG)"
[ -s "$TMP_OUT" ] || die "export reported success but no APK was written (log: $EXPORT_LOG)"
grep -q -x 'Signed' "$EXPORT_LOG" || say "note: no 'Signed' line in the export log (package/signed=false?)"

# --- verify ----------------------------------------------------------------------------------------
VERIFY="$("$BUILD_TOOLS/apksigner" verify --verbose "$TMP_OUT" 2>&1)" || { echo "$VERIFY" >&2; die "apksigner verify failed (log: $EXPORT_LOG)"; }
BADGING="$("$BUILD_TOOLS/aapt2" dump badging "$TMP_OUT" 2>/dev/null)" || die "aapt2 dump badging failed"
case "$BADGING" in *"'android.permission.INTERNET'"*) ;; *) die "the APK may not use the internet: no account, no cloud save, no ranking (permissions/internet in export_presets.cfg)" ;; esac
MANIFEST="$("$BUILD_TOOLS/aapt2" dump xmltree --file AndroidManifest.xml "$TMP_OUT" 2>/dev/null)" || die "aapt2 dump xmltree failed"
ORIENT="$(printf '%s\n' "$MANIFEST" | grep -o 'screenOrientation([^)]*)=[0-9]*' | head -n 1 | sed 's/.*=//')"
RENDER="$(printf '%s\n' "$MANIFEST" | grep -A1 'org.godotengine.rendering.method' | grep -o 'value([^)]*)="[^"]*"' | sed 's/.*="//; s/"$//')"
mv "$TMP_OUT" "$OUT"
[ ! -f "$TMP_OUT.idsig" ] || mv "$TMP_OUT.idsig" "$OUT.idsig"
say "OK: $OUT"
echo "    size:        $(stat -c %s "$OUT") bytes ($(du -h "$OUT" | cut -f1))"
echo "    $(printf '%s\n' "$BADGING" | grep -E '^package:' | sed -E "s/ platformBuild.*//")"
echo "    $(printf '%s\n' "$BADGING" | grep -E '^minSdkVersion|^targetSdkVersion' | tr '\n' ' ')"
echo "    $(printf '%s\n' "$BADGING" | grep -E '^native-code:')"
echo "    permissions: $(printf '%s\n' "$BADGING" | grep -E '^uses-permission:' | sed -E "s/uses-permission: name='([^']*)'.*/\1/" | tr '\n' ' ')"
echo "    shop:        $SHOP"
echo "    debuggable:  $(printf '%s\n' "$BADGING" | grep -q '^application-debuggable' && echo yes || echo no)"
echo "    screenOrientation: ${ORIENT:-?}  (0=landscape 6=sensorLandscape 11=userLandscape)   rendering.method: ${RENDER:-?}"
echo "    signature:   $(printf '%s\n' "$VERIFY" | grep -E 'Verified using v[23] scheme' | sed -E 's/Verified using (v[0-9]) scheme[^:]*: /\1=/' | tr '\n' ' ')  ($SIGNED_BY)"
