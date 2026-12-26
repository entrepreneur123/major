#!/bin/bash
# clip.sh <frames_dir> <out.mp4|out.gif> [fps=60] [crop=W:H:X:Y] [scale_w=0]
# Turns frames recorded with --rec (f_0001.png …) into a clip. Needs ffmpeg.
set -e
D="$1"; OUT="$2"; FPS="${3:-60}"; CROP="$4"; SW="${5:-0}"
VF=""
[ -n "$CROP" ] && VF="crop=$CROP"
if [ "$SW" != "0" ]; then [ -n "$VF" ] && VF="$VF,"; VF="${VF}scale=$SW:-2:flags=lanczos"; fi
case "$OUT" in
  *.gif)
    [ -n "$VF" ] && VF="$VF,"
    ffmpeg -y -loglevel error -framerate "$FPS" -i "$D/f_%04d.png" -vf "${VF}split[a][b];[a]palettegen=max_colors=128[p];[b][p]paletteuse=dither=bayer:bayer_scale=4" "$OUT" ;;
  *)
    [ -n "$VF" ] && VF="$VF,"
    ffmpeg -y -loglevel error -framerate "$FPS" -i "$D/f_%04d.png" -vf "${VF}pad=ceil(iw/2)*2:ceil(ih/2)*2" -c:v libx264 -pix_fmt yuv420p -crf 18 -movflags +faststart "$OUT" ;;
esac
echo "wrote $OUT"
