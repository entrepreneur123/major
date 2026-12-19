"""Generate the Jigsaw Joy launcher icon: one source of geometry -> VectorDrawables + SVG previews.

Usage (from the repo root):
  python3 tools/android_icon/gen_icon.py android/app/src/main/res /tmp/icon-svg
  # legacy (API 24-25) PNG mipmaps, rasterized with Playwright Chromium:
  cd /tmp/icon-svg/.. && R=$OLDPWD/android/app/src/main/res
  for d in mdpi:48 hdpi:72 xhdpi:96 xxhdpi:144 xxxhdpi:192; do n=${d%%:*}; s=${d##*:}
    node $OLDPWD/tools/android_icon/render_png.js $R/mipmap-$n icon-svg/legacy_square.svg:$s:ic_launcher.png \
         icon-svg/legacy_round.svg:$s:ic_launcher_round.png; done
"""
import math, os, sys

OUT_RES = sys.argv[1]          # android res dir
OUT_SVG = sys.argv[2]          # dir for svg previews

# ---- geometry (108x108 adaptive-icon canvas, safe circle r=33 around (54,54)) ----
S = 34.0          # body side
R = 6.5           # body corner radius
NECK = 4.6        # half neck width
BULB = 8.8        # half bulb width
H = 12.0          # knob height
# centre the bounding box (body + top knob + right knob) on (54,54)
x0 = 54 - (S + H) / 2
y0 = 54 - (S + H) / 2 + H
cx0, cy0 = x0 + S / 2, y0 + S / 2
x1, y1 = x0 + S, y0 + S


def f(v):
    return f"{v:.2f}".rstrip("0").rstrip(".")


def knob_top(cx, y):
    """Knob sticking UP from a horizontal edge at y, drawn left->right."""
    return (f"L{f(cx-NECK)},{f(y)} "
            f"C{f(cx-NECK+0.9)},{f(y-2.0)} {f(cx-BULB)},{f(y-1.6)} {f(cx-BULB)},{f(y-H*0.52)} "
            f"C{f(cx-BULB)},{f(y-H*0.85)} {f(cx-BULB*0.6)},{f(y-H)} {f(cx)},{f(y-H)} "
            f"C{f(cx+BULB*0.6)},{f(y-H)} {f(cx+BULB)},{f(y-H*0.85)} {f(cx+BULB)},{f(y-H*0.52)} "
            f"C{f(cx+BULB)},{f(y-1.6)} {f(cx+NECK-0.9)},{f(y-2.0)} {f(cx+NECK)},{f(y)} ")


def knob_right(x, cy):
    """Knob sticking RIGHT from a vertical edge at x, drawn top->bottom."""
    return (f"L{f(x)},{f(cy-NECK)} "
            f"C{f(x+2.0)},{f(cy-NECK+0.9)} {f(x+1.6)},{f(cy-BULB)} {f(x+H*0.52)},{f(cy-BULB)} "
            f"C{f(x+H*0.85)},{f(cy-BULB)} {f(x+H)},{f(cy-BULB*0.6)} {f(x+H)},{f(cy)} "
            f"C{f(x+H)},{f(cy+BULB*0.6)} {f(x+H*0.85)},{f(cy+BULB)} {f(x+H*0.52)},{f(cy+BULB)} "
            f"C{f(x+1.6)},{f(cy+BULB)} {f(x+2.0)},{f(cy+NECK-0.9)} {f(x)},{f(cy+NECK)} ")


def blank_left(x, cy):
    """Socket cut INTO the left edge (drawn bottom->top)."""
    h = H * 0.82
    b = BULB * 0.95
    n = NECK
    return (f"L{f(x)},{f(cy+n)} "
            f"C{f(x+2.6)},{f(cy+n-0.6)} {f(x+3.3)},{f(cy+b)} {f(x+h*0.58)},{f(cy+b)} "
            f"C{f(x+h*0.9)},{f(cy+b)} {f(x+h)},{f(cy+b*0.55)} {f(x+h)},{f(cy)} "
            f"C{f(x+h)},{f(cy-b*0.55)} {f(x+h*0.9)},{f(cy-b)} {f(x+h*0.58)},{f(cy-b)} "
            f"C{f(x+3.3)},{f(cy-b)} {f(x+2.6)},{f(cy-n+0.6)} {f(x)},{f(cy-n)} ")


# Shift so the whole piece (body + top knob + right knob) is optically centred.
cx = cx0

piece = (f"M{f(x0+R)},{f(y0)} "
         + knob_top(cx, y0)
         + f"L{f(x1-R)},{f(y0)} Q{f(x1)},{f(y0)} {f(x1)},{f(y0+R)} "
         + knob_right(x1, cy0)
         + f"L{f(x1)},{f(y1-R)} Q{f(x1)},{f(y1)} {f(x1-R)},{f(y1)} "
         + f"L{f(x0+R)},{f(y1)} Q{f(x0)},{f(y1)} {f(x0)},{f(y1-R)} "
         + f"L{f(x0)},{f(y0+R)} Q{f(x0)},{f(y0)} {f(x0+R)},{f(y0)} Z")

# Glossy highlight: a soft rounded sliver along the upper-left of the body.
hx0, hy0 = x0 + 4.0, y0 + 3.8
highlight = (f"M{f(hx0+3)},{f(hy0)} L{f(hx0+11)},{f(hy0)} "
             f"C{f(hx0+13)},{f(hy0)} {f(hx0+13)},{f(hy0+2.6)} {f(hx0+11)},{f(hy0+2.6)} "
             f"L{f(hx0+4.2)},{f(hy0+2.6)} C{f(hx0+3)},{f(hy0+2.6)} {f(hx0+2.6)},{f(hy0+3.2)} {f(hx0+2.6)},{f(hy0+4.4)} "
             f"L{f(hx0+2.6)},{f(hy0+9)} C{f(hx0+2.6)},{f(hy0+11)} {f(hx0)},{f(hy0+11)} {f(hx0)},{f(hy0+9)} "
             f"L{f(hx0)},{f(hy0+3)} C{f(hx0)},{f(hy0+1.2)} {f(hx0+1.2)},{f(hy0)} {f(hx0+3)},{f(hy0)} Z")
# small round gloss dot on the top knob
kd = (cx - 3.4, y0 - H * 0.6, 1.7)
knob_dot = (f"M{f(kd[0]-kd[2])},{f(kd[1])} a{f(kd[2])},{f(kd[2])} 0 1,0 {f(2*kd[2])},0 "
            f"a{f(kd[2])},{f(kd[2])} 0 1,0 {f(-2*kd[2])},0 Z")

# Cute face, centred on the body.
fcx, fcy = (x0 + x1) / 2 + 1.0, cy0 + 1.6


def ellipse(cx, cy, rx, ry):
    return (f"M{f(cx-rx)},{f(cy)} a{f(rx)},{f(ry)} 0 1,0 {f(2*rx)},0 "
            f"a{f(rx)},{f(ry)} 0 1,0 {f(-2*rx)},0 Z")


eye_dx, eye_y = 7.0, fcy - 0.6
eyes = ellipse(fcx - eye_dx, eye_y, 2.3, 3.0) + " " + ellipse(fcx + eye_dx, eye_y, 2.3, 3.0)
sparkles = ellipse(fcx - eye_dx + 0.8, eye_y - 1.2, 0.85, 0.85) + " " + ellipse(fcx + eye_dx + 0.8, eye_y - 1.2, 0.85, 0.85)
smile = f"M{f(fcx-3.0)},{f(fcy+3.6)} Q{f(fcx)},{f(fcy+6.6)} {f(fcx+3.0)},{f(fcy+3.6)}"
blush = ellipse(fcx - eye_dx - 2.0, fcy + 4.2, 2.6, 1.4) + " " + ellipse(fcx + eye_dx + 2.0, fcy + 4.2, 2.6, 1.4)

NAVY = "#1B2A4A"
ORANGE, PINK = "#FFB23E", "#FF5E8A"
SKY_TOP, SKY_BOT = "#4FB6F0", "#2E8BE0"
STROKE = 3.0

# Background: diagonal sky gradient + soft glow + a few sparkles.
glow = ellipse(54, 54, 29, 29)


def star(cx, cy, r):
    k = r * 0.28
    return (f"M{f(cx)},{f(cy-r)} Q{f(cx+k)},{f(cy-k)} {f(cx+r)},{f(cy)} "
            f"Q{f(cx+k)},{f(cy+k)} {f(cx)},{f(cy+r)} Q{f(cx-k)},{f(cy+k)} {f(cx-r)},{f(cy)} "
            f"Q{f(cx-k)},{f(cy-k)} {f(cx)},{f(cy-r)} Z")


stars = star(33, 34, 3.2) + " " + star(78, 75, 2.4) + " " + star(76, 33, 1.9)
shadow_dy = 2.6

# ------------------------------- SVG preview -------------------------------
svg_fg = f'''
  <path d="{piece}" transform="translate(0,{shadow_dy})" fill="{NAVY}" fill-opacity="0.28"/>
  <path d="{piece}" fill="url(#pg)" stroke="{NAVY}" stroke-width="{STROKE}" stroke-linejoin="round"/>
  <path d="{highlight}" fill="#FFFFFF" fill-opacity="0.85"/>
  <path d="{knob_dot}" fill="#FFFFFF" fill-opacity="0.85"/>
  <path d="{blush}" fill="#FF3D7F" fill-opacity="0.45"/>
  <path d="{eyes}" fill="{NAVY}"/>
  <path d="{sparkles}" fill="#FFFFFF"/>
  <path d="{smile}" fill="none" stroke="{NAVY}" stroke-width="1.8" stroke-linecap="round"/>
'''
svg_bg = f'''
  <rect width="108" height="108" fill="url(#bg)"/>
  <path d="{glow}" fill="#FFFFFF" fill-opacity="0.16"/>
  <path d="{stars}" fill="#FFFFFF" fill-opacity="0.75"/>
'''
defs = f'''<defs>
  <linearGradient id="bg" x1="0" y1="0" x2="108" y2="108" gradientUnits="userSpaceOnUse">
    <stop offset="0" stop-color="{SKY_TOP}"/><stop offset="1" stop-color="{SKY_BOT}"/></linearGradient>
  <linearGradient id="pg" x1="{f(x0)}" y1="{f(y0-H)}" x2="{f(x1)}" y2="{f(y1)}" gradientUnits="userSpaceOnUse">
    <stop offset="0" stop-color="{ORANGE}"/><stop offset="1" stop-color="{PINK}"/></linearGradient>
</defs>'''


def svg(body, clip=None, size=108):
    clipdef = ""
    if clip == "circle":
        clipdef = '<clipPath id="c"><circle cx="54" cy="54" r="54"/></clipPath>'
    elif clip == "squircle":
        clipdef = '<clipPath id="c"><rect x="0" y="0" width="108" height="108" rx="24"/></clipPath>'
    g = f'<g clip-path="url(#c)">{body}</g>' if clip else body
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 108 108">'
            f'{defs}{clipdef}{g}</svg>')


os.makedirs(OUT_SVG, exist_ok=True)
open(f"{OUT_SVG}/full_square.svg", "w").write(svg(svg_bg + svg_fg))
open(f"{OUT_SVG}/full_circle.svg", "w").write(svg(svg_bg + svg_fg, "circle"))
open(f"{OUT_SVG}/full_squircle.svg", "w").write(svg(svg_bg + svg_fg, "squircle"))
# Legacy (pre-API 26) icons: the 108 canvas is cropped to the central 72x72 (like the launcher
# mask would), then clipped to a rounded square / circle.
legacy_body = f'<g transform="translate(-18,-18) scale(1)">{svg_bg + svg_fg}</g>'
def legacy(clip):
    c = ('<clipPath id="c"><rect x="2" y="2" width="68" height="68" rx="15"/></clipPath>' if clip == "sq"
         else '<clipPath id="c"><circle cx="36" cy="36" r="34"/></clipPath>')
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 72 72">{defs}{c}'
            f'<g clip-path="url(#c)">{legacy_body}</g></svg>')
open(f"{OUT_SVG}/legacy_square.svg", "w").write(legacy("sq"))
open(f"{OUT_SVG}/legacy_round.svg", "w").write(legacy("round"))

# ------------------------------ VectorDrawables ------------------------------
A = 'xmlns:android="http://schemas.android.com/apk/res/android" xmlns:aapt="http://schemas.android.com/aapt"'


def grad(x_0, y_0, x_1, y_1, c0, c1):
    return (f'<aapt:attr name="android:fillColor"><gradient android:type="linear" '
            f'android:startX="{f(x_0)}" android:startY="{f(y_0)}" android:endX="{f(x_1)}" android:endY="{f(y_1)}" '
            f'android:startColor="{c0}" android:endColor="{c1}"/></aapt:attr>')


def vd(body):
    return (f'<?xml version="1.0" encoding="utf-8"?>\n<vector {A}\n    android:width="108dp" android:height="108dp"\n'
            f'    android:viewportWidth="108" android:viewportHeight="108">\n{body}</vector>\n')


fg = vd(f'''    <group android:translateY="{shadow_dy}">
        <path android:fillColor="{NAVY}" android:fillAlpha="0.28" android:pathData="{piece}"/>
    </group>
    <path android:pathData="{piece}" android:strokeColor="{NAVY}" android:strokeWidth="{STROKE}" android:strokeLineJoin="round">
        {grad(x0, y0-H, x1, y1, ORANGE, PINK)}
    </path>
    <path android:fillColor="#FFFFFF" android:fillAlpha="0.85" android:pathData="{highlight}"/>
    <path android:fillColor="#FFFFFF" android:fillAlpha="0.85" android:pathData="{knob_dot}"/>
    <path android:fillColor="#FF3D7F" android:fillAlpha="0.45" android:pathData="{blush}"/>
    <path android:fillColor="{NAVY}" android:pathData="{eyes}"/>
    <path android:fillColor="#FFFFFF" android:pathData="{sparkles}"/>
    <path android:strokeColor="{NAVY}" android:strokeWidth="1.8" android:strokeLineCap="round" android:pathData="{smile}"/>
''')
bg = vd(f'''    <path android:pathData="M0,0h108v108h-108z">
        {grad(0, 0, 108, 108, SKY_TOP, SKY_BOT)}
    </path>
    <path android:fillColor="#FFFFFF" android:fillAlpha="0.16" android:pathData="{glow}"/>
    <path android:fillColor="#FFFFFF" android:fillAlpha="0.75" android:pathData="{stars}"/>
''')
# Monochrome (themed icons, API 33+): silhouette with the face punched out (evenOdd).
mono = vd(f'''    <path android:fillColor="#FF000000" android:fillType="evenOdd"
        android:pathData="{piece} {eyes}"/>
''')
os.makedirs(f"{OUT_RES}/drawable", exist_ok=True)
open(f"{OUT_RES}/drawable/ic_launcher_foreground.xml", "w").write(fg)
open(f"{OUT_RES}/drawable/ic_launcher_background.xml", "w").write(bg)
open(f"{OUT_RES}/drawable/ic_launcher_monochrome.xml", "w").write(mono)
# monochrome preview
open(f"{OUT_SVG}/mono.svg", "w").write(
    f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 108 108"><rect width="108" height="108" fill="#DDE6F0"/>'
    f'<path fill-rule="evenodd" d="{piece} {eyes}" fill="#33415C"/></svg>')
print("ok")
