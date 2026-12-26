#!/usr/bin/env bash
# setup_godot_android.sh — prepare this machine for Godot 4.7.x Android export (prebuilt-template APK path).
#
# Idempotent. Does three things:
#   1. validates the Android SDK and the JDK,
#   2. creates the debug keystore with keytool if it is missing,
#   3. sets ONLY the export/android/* keys in Godot's editor settings file, leaving every other line untouched
#      (a timestamped .bak is written only when the file actually changes).
#
# Tested with Godot 4.7.2.stable.official, OpenJDK 21.0.13, Android SDK build-tools 37.0.0 (see godot_export.md).
#
# Overridable via environment:
#   GODOT             Godot editor binary (only used to derive the "4.7" in editor_settings-4.7.tres)
#   GODOT_SETTINGS_VERSION  e.g. "4.7" (skips calling the binary)
#   ANDROID_SDK_PATH  default: $ANDROID_HOME, else /root/android-sdk
#   JAVA_SDK_PATH     default: $JAVA_HOME, else derived from `java` on PATH
#   XDG_CONFIG_HOME   Godot honours it: settings file is $XDG_CONFIG_HOME/godot/editor_settings-<maj>.<min>.tres
#   XDG_DATA_HOME     Godot honours it: default keystore is $XDG_DATA_HOME/godot/keystores/debug.keystore
#   DEBUG_KEYSTORE / DEBUG_KEYSTORE_USER / DEBUG_KEYSTORE_PASS   (defaults = Godot's own defaults)
#   QUIET=1           print only errors
set -euo pipefail

GODOT="${GODOT:-godot}"   # Godot 4.7.x editor binary: set GODOT=/path/to/godot if it is not on PATH
GODOT="$(command -v "$GODOT" 2>/dev/null || echo "$GODOT")"
ANDROID_SDK_PATH="${ANDROID_SDK_PATH:-${ANDROID_HOME:-/root/android-sdk}}"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/godot"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/godot"
DEBUG_KEYSTORE="${DEBUG_KEYSTORE:-$DATA_DIR/keystores/debug.keystore}"
DEBUG_KEYSTORE_USER="${DEBUG_KEYSTORE_USER:-androiddebugkey}"
DEBUG_KEYSTORE_PASS="${DEBUG_KEYSTORE_PASS:-android}"
QUIET="${QUIET:-0}"

say() { [ "$QUIET" = "1" ] || echo "[setup_godot_android] $*"; }
die() { echo "[setup_godot_android] ERROR: $*" >&2; exit 1; }

# --- JDK -------------------------------------------------------------------------------------------
if [ -z "${JAVA_SDK_PATH:-}" ]; then
	if [ -n "${JAVA_HOME:-}" ]; then
		JAVA_SDK_PATH="$JAVA_HOME"
	elif command -v java >/dev/null 2>&1; then
		JAVA_SDK_PATH="$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")"
	else
		die "no JDK found: set JAVA_SDK_PATH or JAVA_HOME"
	fi
fi
[ -x "$JAVA_SDK_PATH/bin/java" ] || die "JAVA_SDK_PATH=$JAVA_SDK_PATH has no bin/java (Godot: \"Invalid Java SDK path in Editor Settings. Missing 'bin' directory!\")"
[ -x "$JAVA_SDK_PATH/bin/keytool" ] || die "JAVA_SDK_PATH=$JAVA_SDK_PATH has no bin/keytool (need a JDK, not a JRE)"
KEYTOOL="$JAVA_SDK_PATH/bin/keytool"

# --- Android SDK -----------------------------------------------------------------------------------
[ -x "$ANDROID_SDK_PATH/platform-tools/adb" ] || die "ANDROID_SDK_PATH=$ANDROID_SDK_PATH has no platform-tools/adb"
APKSIGNER="$(ls -1 "$ANDROID_SDK_PATH"/build-tools/*/apksigner 2>/dev/null | sort -V | tail -n 1 || true)"
[ -n "$APKSIGNER" ] && [ -x "$APKSIGNER" ] || die "ANDROID_SDK_PATH=$ANDROID_SDK_PATH has no build-tools/<ver>/apksigner"

# --- settings file name ----------------------------------------------------------------------------
if [ -z "${GODOT_SETTINGS_VERSION:-}" ]; then
	[ -x "$GODOT" ] || die "Godot binary not found at $GODOT (set GODOT or GODOT_SETTINGS_VERSION=4.7)"
	GODOT_SETTINGS_VERSION="$("$GODOT" --version 2>/dev/null | head -n 1 | cut -d. -f1,2)"
fi
case "$GODOT_SETTINGS_VERSION" in
	[0-9]*.[0-9]*) ;;
	*) die "could not derive Godot major.minor (got '$GODOT_SETTINGS_VERSION')" ;;
esac
SETTINGS="$CONFIG_DIR/editor_settings-$GODOT_SETTINGS_VERSION.tres"

# --- debug keystore --------------------------------------------------------------------------------
# JAVA_TOOL_OPTIONS/_JAVA_OPTIONS banners go to stderr; keep keytool quiet unless it fails.
keytool_quiet() { local out; if ! out="$("$KEYTOOL" "$@" 2>&1)"; then echo "$out" >&2; return 1; fi; }
if [ ! -f "$DEBUG_KEYSTORE" ]; then
	mkdir -p "$(dirname "$DEBUG_KEYSTORE")"
	keytool_quiet -genkeypair -keyalg RSA -keysize 2048 -validity 9999 \
		-alias "$DEBUG_KEYSTORE_USER" -keypass "$DEBUG_KEYSTORE_PASS" \
		-keystore "$DEBUG_KEYSTORE" -storepass "$DEBUG_KEYSTORE_PASS" -deststoretype pkcs12 \
		-dname "CN=Android Debug,O=Android,C=US" || die "keytool failed to create $DEBUG_KEYSTORE"
	say "created debug keystore $DEBUG_KEYSTORE (alias $DEBUG_KEYSTORE_USER)"
else
	keytool_quiet -list -keystore "$DEBUG_KEYSTORE" -storepass "$DEBUG_KEYSTORE_PASS" -alias "$DEBUG_KEYSTORE_USER" \
		|| die "existing keystore $DEBUG_KEYSTORE has no alias '$DEBUG_KEYSTORE_USER' with the given password; refusing to overwrite it"
	say "debug keystore OK: $DEBUG_KEYSTORE"
fi

# --- editor settings -------------------------------------------------------------------------------
mkdir -p "$CONFIG_DIR"
TMP="$(mktemp "$CONFIG_DIR/.editor_settings.XXXXXX")"
trap 'rm -f "$TMP"' EXIT

if [ ! -f "$SETTINGS" ]; then
	# Minimal file; Godot expands it to the full ~336-line file (keeping these values) on its next editor run.
	printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n' > "$TMP"
else
	cat "$SETTINGS" > "$TMP"
	[ -z "$(tail -c 1 "$TMP")" ] || echo >> "$TMP"
	grep -q '^\[resource\]' "$TMP" || die "$SETTINGS has no [resource] section; not touching it"
fi

# set_key KEY VALUE [DEFAULT]
#   Replaces the "KEY = ..." line, or appends it ([resource] is always the last section of the .tres).
#   If VALUE equals DEFAULT and the key is absent, nothing is written: Godot drops keys that equal their
#   default when it rewrites the file, so writing them would make this script non-idempotent.
set_key() {
	local key="$1" value="$2" default="${3-__none__}" esc line
	esc="${value//\\/\\\\}"; esc="${esc//\"/\\\"}"
	line="$key = \"$esc\""
	if grep -q -F -x -- "$line" "$TMP"; then
		return 0
	fi
	if grep -q -E "^${key//\//\\/} = " "$TMP"; then
		KEY="$key" LINE="$line" awk 'index($0, ENVIRON["KEY"] " = ") == 1 { print ENVIRON["LINE"]; next } { print }' "$TMP" > "$TMP.new"
		mv "$TMP.new" "$TMP"
	elif [ "$value" != "$default" ]; then
		echo "$line" >> "$TMP"
	fi
}

set_key export/android/android_sdk_path "$ANDROID_SDK_PATH"
set_key export/android/java_sdk_path "$JAVA_SDK_PATH"
set_key export/android/debug_keystore "$DEBUG_KEYSTORE"
set_key export/android/debug_keystore_user "$DEBUG_KEYSTORE_USER" "androiddebugkey"
set_key export/android/debug_keystore_pass "$DEBUG_KEYSTORE_PASS"

if [ -f "$SETTINGS" ] && cmp -s "$TMP" "$SETTINGS"; then
	say "editor settings already up to date: $SETTINGS"
else
	if [ -f "$SETTINGS" ]; then
		cp -p "$SETTINGS" "$SETTINGS.bak-$(date +%Y%m%d-%H%M%S)"
	fi
	chmod 644 "$TMP"
	mv "$TMP" "$SETTINGS"
	say "wrote $SETTINGS"
fi
trap - EXIT
rm -f "$TMP"

if [ "$QUIET" != "1" ]; then
	grep -E '^export/android/(android_sdk_path|java_sdk_path|debug_keystore|debug_keystore_user|debug_keystore_pass) = ' "$SETTINGS" | sed 's/^/    /'
	echo "    apksigner: $APKSIGNER"
	echo "    zipalign:  $(dirname "$APKSIGNER")/zipalign (not needed: Godot aligns the APK itself)"
fi
