#!/usr/bin/env bash
# Runs the game from the command line with a time limit (checks, bots, captures).
#   [GODOT=/path/to/godot] [PROJ=/path/to/project] [RES=720x1600] run.sh <timeout-sec> --headless|--gfx -- <game args...>
#   --headless : no drawing at all (logic, bots, soak). Errors inside _draw only show up with --gfx.
#   --gfx      : software OpenGL under Xvfb (captures). Add --fixed: then only the saved frames are drawn.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GODOT="${GODOT:-godot}"
PROJ="${PROJ:-$HERE/..}"
RES="${RES:-720x1280}"
[ $# -ge 2 ] || { sed -n '2,6p' "$0"; exit 2; }
T=$1; MODE=$2; shift 2
cd "$PROJ" || exit 2
if [ "$MODE" = "--gfx" ]; then
  timeout -s KILL "$T" xvfb-run -a -s "-screen 0 ${RES}x24" "$GODOT" --rendering-driver opengl3 --path . --resolution "$RES" "$@" 2>&1 \
    | grep -v "^$" | grep -v "ALSA\|alsa\|snd_\|PulseAudio\|pulse\|V-Sync\|set_use_vsync\|audio drivers failed\|audio_server.cpp\|status < 0"
else
  timeout -s KILL "$T" "$GODOT" --headless --path . "$@" 2>&1 | grep -v "^$"
fi
exit "${PIPESTATUS[0]}"
