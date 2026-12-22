#!/usr/bin/env python3
"""Turn a licence-checked photo into the app's product image.

  python3 -I cutout.py IN.jpg OUT_BASE [--mode cutout|photo] [--fill 0.80] [--rot DEG]

cutout: the object is separated from its background with BiRefNet-lite (MIT licence, ONNX,
        onnx-community/BiRefNet_lite-ONNX) and placed on the app's image ground (#F4F3F1).
photo : no background change; the photo is only cropped to the card ratio around the object.
Writes OUT_BASE.webp (900x1080), OUT_BASE@s.webp (450x540) and OUT_BASE.review.png (side by side:
source | mask | result) for a person to check. Prints JSON stats (mask coverage, uncertain-edge
share) to help decide between the two modes.
The model file is not in the repo (224 MB): run tools/setup.sh cutout, or set MN_MODEL.
"""
import json, os, sys
import numpy as np
from PIL import Image, ImageOps

WORK = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../.work')
MODEL = os.environ.get('MN_MODEL', os.path.join(WORK, 'models/birefnet_lite.onnx'))
BG = (0xF4, 0xF3, 0xF1)
W, H = 900, 1080  # 5:6, the app's card ratio (300x360)
_sess = None


_slot = None


def _take_slot(n=2):
    """Machine-wide limit: at most n model runs at once (several workers OOM-killed each other)."""
    global _slot
    import fcntl, time
    d = os.environ.get('MN_LOCKDIR', WORK)
    while True:
        for i in range(n):
            f = open(os.path.join(d, 'cutout.slot.%d' % i), 'w')
            try:
                fcntl.flock(f, fcntl.LOCK_EX | fcntl.LOCK_NB)
                _slot = f  # held until the process exits
                return
            except OSError:
                f.close()
        time.sleep(2)


def mask_of(img):
    global _sess
    import onnxruntime as ort
    if _slot is None:
        _take_slot()
    if _sess is None:
        so = ort.SessionOptions()
        so.intra_op_num_threads = int(os.environ.get('MN_THREADS', '2'))
        _sess = ort.InferenceSession(MODEL, so, providers=['CPUExecutionProvider'])
    x = np.asarray(img.convert('RGB').resize((1024, 1024), Image.BILINEAR), dtype=np.float32) / 255.0
    x = (x - np.array([0.485, 0.456, 0.406], np.float32)) / np.array([0.229, 0.224, 0.225], np.float32)
    x = x.transpose(2, 0, 1)[None]
    y = _sess.run(None, {_sess.get_inputs()[0].name: x})[0][0, 0]
    if y.min() < 0 or y.max() > 1:
        y = 1 / (1 + np.exp(-y))
    m = Image.fromarray((np.clip(y, 0, 1) * 255).astype(np.uint8)).resize(img.size, Image.BILINEAR)
    return m


def bbox(mask, thr=128):
    a = np.asarray(mask) >= thr
    ys, xs = np.where(a)
    if len(xs) == 0:
        return (0, 0, mask.size[0], mask.size[1])
    return (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)


def frame(img, box, fill, bg):
    """Place `box` of img centred on a W:H canvas so the object fills `fill` of the tighter side."""
    x0, y0, x1, y1 = box
    bw, bh = max(1, x1 - x0), max(1, y1 - y0)
    scale = min(W * fill / bw, H * fill / bh)
    obj = img.crop(box).resize((max(1, round(bw * scale)), max(1, round(bh * scale))), Image.LANCZOS)
    canvas = Image.new('RGB', (W, H), bg)
    ox, oy = (W - obj.size[0]) // 2, (H - obj.size[1]) // 2
    if obj.mode == 'RGBA':
        canvas.paste(obj, (ox, oy), obj)
    else:
        canvas.paste(obj, (ox, oy))
    return canvas


def photo_crop(img, box):
    """Crop the photo itself to 5:6 around the object's centre (no background change)."""
    iw, ih = img.size
    cx, cy = (box[0] + box[2]) / 2, (box[1] + box[3]) / 2
    if iw / ih > W / H:
        ch, cw = ih, ih * W / H
    else:
        cw, ch = iw, iw * H / W
    # zoom in so the object is not lost in a large scene, but never beyond the object
    need = max((box[2] - box[0]) / 0.9 / cw, (box[3] - box[1]) / 0.9 / ch, 0.55)
    z = min(1.0, need)
    cw, ch = cw * z, ch * z
    x0 = min(max(0, cx - cw / 2), iw - cw)
    y0 = min(max(0, cy - ch / 2), ih - ch)
    return img.crop((round(x0), round(y0), round(x0 + cw), round(y0 + ch))).resize((W, H), Image.LANCZOS)


def main():
    a = sys.argv[1:]
    if len(a) < 2:
        raise SystemExit(__doc__)
    src, out = a[0], a[1]
    mode = a[a.index('--mode') + 1] if '--mode' in a else 'cutout'
    fill = float(a[a.index('--fill') + 1]) if '--fill' in a else 0.80
    rot = float(a[a.index('--rot') + 1]) if '--rot' in a else 0
    img = ImageOps.exif_transpose(Image.open(src)).convert('RGB')
    if rot:
        img = img.rotate(rot, expand=True, resample=Image.BICUBIC, fillcolor=BG)
    m = mask_of(img)
    arr = np.asarray(m, dtype=np.float32) / 255
    stats = {
        'coverage': round(float((arr > 0.5).mean()), 3),
        'uncertain_share': round(float(((arr > 0.1) & (arr < 0.9)).sum() / max(1, (arr > 0.5).sum())), 3),
        'mode': mode,
    }
    box = bbox(m)
    if mode == 'cutout':
        rgba = img.copy()
        rgba.putalpha(m)
        res = frame(rgba, box, fill, BG)
    else:
        res = photo_crop(img, box)
    res.save(out + '.webp', 'WEBP', quality=82, method=6)
    res.resize((W // 2, H // 2), Image.LANCZOS).save(out + '@s.webp', 'WEBP', quality=80, method=6)
    # review sheet: source | mask | result, each 360px tall
    th = 360
    def fit(i):
        return i.resize((max(1, round(i.size[0] * th / i.size[1])), th), Image.LANCZOS)
    parts = [fit(img), fit(m.convert('RGB')), fit(res)]
    sheet = Image.new('RGB', (sum(p.size[0] for p in parts) + 20, th), (255, 255, 255))
    x = 0
    for p in parts:
        sheet.paste(p, (x, 0)); x += p.size[0] + 10
    sheet.save(out + '.review.png')
    stats['bytes'] = os.path.getsize(out + '.webp')
    stats['bytes_small'] = os.path.getsize(out + '@s.webp')
    print(json.dumps(stats))


if __name__ == '__main__':
    main()
