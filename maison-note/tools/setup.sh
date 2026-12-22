#!/usr/bin/env bash
# Gets a fresh machine ready for MAISON NOTE. Everything lands outside git (.work/ is ignored).
#   tools/setup.sh android   Android SDK for tools/build_android.sh (about 0.6 GB in /opt/android-sdk or $ANDROID_HOME)
#   tools/setup.sh fonts     font originals (all OFL) in .work/fonts, for tools/fonts/build_fonts.py
#   tools/setup.sh cutout    background-removal model (MIT, 224 MB) in .work/models, for tools/photos/cutout.py
#   tools/setup.sh lint      eslint in .work/lint, for tools/check/lint.sh
#   tools/setup.sh serve     static server on http://127.0.0.1:8765 (the address all tests use)
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; W="$ROOT/.work"; mkdir -p "$W"
get() { curl -sSfL --retry 3 -m 600 -o "$1" "$2"; }

android() {
  export ANDROID_HOME="${ANDROID_HOME:-/opt/android-sdk}"
  if [[ -d "$ANDROID_HOME/build-tools/37.0.0" && -d "$ANDROID_HOME/platforms/android-37.0" ]]; then echo "SDK ready: $ANDROID_HOME"; return; fi
  mkdir -p "$ANDROID_HOME/cmdline-tools"; local d; d="$(mktemp -d "$W/sdk.XXXX")"
  get "$d/t.zip" https://dl.google.com/android/repository/commandlinetools-linux-17093898_latest.zip
  unzip -q "$d/t.zip" -d "$d"; rm -rf "$ANDROID_HOME/cmdline-tools/latest"; mv "$d/cmdline-tools" "$ANDROID_HOME/cmdline-tools/latest"; rm -rf "$d"
  yes | "$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" --licenses >/dev/null 2>&1 || true
  "$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" "platform-tools" "platforms;android-37.0" "build-tools;37.0.0" | tail -2
}
fonts() {
  local d="$W/fonts" g=https://raw.githubusercontent.com/google/fonts/main/ofl; mkdir -p "$d/npm"
  ( cd "$d/npm" && { [[ -f package.json ]] || npm init -y >/dev/null; } && npm i --no-audit --no-fund --ignore-scripts @kfonts/maruburi @sun-typeface/suit pretendard | tail -1 )
  cp "$d"/npm/node_modules/@sun-typeface/suit/fonts/static/woff2/SUIT-{Regular,Medium,SemiBold}.woff2 "$d/"
  cp "$d/npm/node_modules/@kfonts/maruburi/src/MaruBuri-Regular.ttf" "$d/"
  cp "$d/npm/node_modules/pretendard/dist/public/static/alternative/Pretendard-Regular.ttf" "$d/"
  get "$d/Diphylleia-Regular.ttf" "$g/diphylleia/Diphylleia-Regular.ttf"
  get "$d/Jost[wght].ttf" "$g/jost/Jost%5Bwght%5D.ttf"
  get "$d/BodoniModa[opsz,wght].ttf" "$g/bodonimoda/BodoniModa%5Bopsz,wght%5D.ttf"
  rm -rf "$d/npm"; ls "$d"; echo "next: pip install fonttools brotli && python3 -I tools/fonts/build_fonts.py $d"
}
cutout() {
  mkdir -p "$W/models"; [[ -s "$W/models/birefnet_lite.onnx" ]] || get "$W/models/birefnet_lite.onnx" https://huggingface.co/onnx-community/BiRefNet_lite-ONNX/resolve/main/onnx/model.onnx
  ls -la "$W/models"; echo "next: pip install onnxruntime numpy pillow scipy"
}
lint() { mkdir -p "$W/lint"; ( cd "$W/lint" && { [[ -f package.json ]] || npm init -y >/dev/null; } && npm i --no-audit --no-fund --ignore-scripts eslint@9 globals | tail -1 ); }
serve() {
  if curl -s -o /dev/null -m 3 http://127.0.0.1:8765/web/index.html; then echo "already serving"; return; fi
  ( cd "$ROOT" && nohup python3 -m http.server 8765 --bind 127.0.0.1 >/dev/null 2>&1 & ); sleep 1; curl -s -o /dev/null -w "%{http_code}\n" http://127.0.0.1:8765/web/index.html
}
[[ $# -gt 0 ]] || { sed -n 2,8p "$0"; exit 1; }
for x in "$@"; do case "$x" in android|fonts|cutout|lint|serve) echo "== $x"; "$x";; *) echo "unknown: $x"; exit 1;; esac; done
