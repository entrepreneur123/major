#!/usr/bin/env python3
"""Allow-list sanitiser for downloaded (untrusted) logo SVGs.

Usage: python3 -I sanitize.py IN.svg OUT.svg   -> writes OUT.svg, prints a JSON report

Rules
- Reject any file with an ENTITY declaration or a DOCTYPE that has an internal subset ("[").
  A bare standard W3C SVG DOCTYPE (PUBLIC "-//W3C//DTD SVG ..." with a w3.org .dtd URL and no
  internal subset), as Inkscape and Illustrator write it, is stripped before parsing; any other
  DOCTYPE is rejected. The parser never loads DTDs, never resolves entities, never uses the network.
- Elements kept: svg g path rect circle ellipse line polyline polygon defs clipPath mask
  linearGradient radialGradient stop use. Everything else is dropped with its subtree
  (script, style, foreignObject, image, a, text, metadata, title, desc, sodipodi:*, inkscape:* ...).
- <style> rules with simple selectors (.class, #id, tag, comma lists) are first inlined as
  presentation attributes so colours survive; a <style> containing url() to anything but #id is
  ignored entirely.
- Attributes: allow-list of geometry/presentation attributes; on* handlers, foreign namespaces,
  and any href that is not an internal #ref are dropped. url() values must be url(#id).
"""
import json, re, sys
from lxml import etree

SVG = 'http://www.w3.org/2000/svg'
XLINK = 'http://www.w3.org/1999/xlink'
KEEP = {'svg', 'g', 'path', 'rect', 'circle', 'ellipse', 'line', 'polyline', 'polygon', 'defs',
        'clipPath', 'mask', 'linearGradient', 'radialGradient', 'stop', 'use'}
SHAPES = {'path', 'rect', 'circle', 'ellipse', 'line', 'polyline', 'polygon', 'use'}
PRES = {'fill', 'fill-rule', 'fill-opacity', 'stroke', 'stroke-width', 'stroke-linecap',
        'stroke-linejoin', 'stroke-miterlimit', 'stroke-dasharray', 'stroke-dashoffset',
        'stroke-opacity', 'opacity', 'clip-path', 'clip-rule', 'mask', 'display', 'visibility',
        'color', 'stop-color', 'stop-opacity', 'transform'}
GEOM = {'id', 'd', 'points', 'x', 'y', 'x1', 'y1', 'x2', 'y2', 'cx', 'cy', 'r', 'rx', 'ry',
        'width', 'height', 'viewBox', 'preserveAspectRatio', 'gradientUnits', 'gradientTransform',
        'offset', 'fx', 'fy', 'fr', 'spreadMethod', 'clipPathUnits', 'maskUnits',
        'maskContentUnits', 'class'}
SAFE_DOCTYPE = re.compile(
    r'<!DOCTYPE\s+svg\s+PUBLIC\s+["\']-//W3C//DTD SVG [0-9.]+( Basic| Tiny)?//EN["\']\s+'
    r'["\']http://www\.w3\.org/[A-Za-z0-9/._-]+\.dtd["\']\s*>', re.I)
URL = re.compile(r'url\(\s*["\']?([^)"\']*)["\']?\s*\)', re.I)


def local(tag):
    return tag.split('}', 1)[1] if isinstance(tag, str) and '}' in tag else tag


def url_ok(v):
    return all(u.startswith('#') for u in URL.findall(v))


def parse_css(text):
    """Very small CSS reader: returns [(selector, {prop: value})] for simple selectors only."""
    text = re.sub(r'/\*.*?\*/', '', text, flags=re.S)
    rules = []
    for sel, body in re.findall(r'([^{}]+)\{([^{}]*)\}', text):
        decl = {}
        for part in body.split(';'):
            if ':' in part:
                k, v = part.split(':', 1)
                k, v = k.strip().lower(), v.strip()
                if k in PRES and url_ok(v) and k != 'transform':
                    decl[k] = v
        for s in sel.split(','):
            s = s.strip()
            if re.fullmatch(r'[.#]?[A-Za-z_][\w-]*', s):
                rules.append((s, decl))
    return rules


def main(src, dst):
    raw = open(src, 'rb').read()
    report = {'in': src, 'out': dst, 'dropped_elements': {}, 'dropped_attrs': {}, 'warnings': []}
    txt = raw.decode('utf-8', 'replace')
    if re.search(r'<!ENTITY', txt, re.I):
        raise SystemExit('REJECT: ENTITY declaration in %s' % src)
    if re.search(r'<!DOCTYPE', txt, re.I):
        m = SAFE_DOCTYPE.search(txt)
        if not m or len(re.findall(r'<!DOCTYPE', txt, re.I)) != 1:
            raise SystemExit('REJECT: non-standard DOCTYPE in %s' % src)
        txt = txt[:m.start()] + txt[m.end():]
        report['warnings'].append('standard W3C SVG DOCTYPE (no internal subset) stripped')
    parser = etree.XMLParser(resolve_entities=False, no_network=True, load_dtd=False,
                             dtd_validation=False, huge_tree=False, remove_comments=True,
                             remove_pis=True)
    root = etree.fromstring(txt.encode('utf-8'), parser)
    if local(root.tag) != 'svg' or (root.tag.startswith('{') and not root.tag.startswith('{%s}' % SVG)):
        raise SystemExit('REJECT: root is not svg')

    # 1. collect CSS rules from <style> elements, then inline them (lowest priority first)
    rules = []
    for st in root.iter('{%s}style' % SVG, 'style'):
        css = st.text or ''
        if URL.search(css) and not url_ok(css):
            report['warnings'].append('style with external url() ignored')
            continue
        if '@import' in css or '@font-face' in css:
            report['warnings'].append('style with @import/@font-face ignored')
            continue
        rules += parse_css(css)
    if rules:
        report['warnings'].append('inlined %d CSS rules' % len(rules))
        for el in root.iter():
            if not isinstance(el.tag, str):
                continue
            classes = (el.get('class') or '').split()
            applied = {}
            for sel, decl in rules:  # document order; later rules win; specificity: tag<class<id
                if sel.startswith('.') and sel[1:] in classes:
                    applied.update(decl)
            for sel, decl in rules:
                if sel.startswith('#') and sel[1:] == el.get('id'):
                    applied.update(decl)
            tagged = {}
            for sel, decl in rules:
                if not sel[0] in '.#' and sel == local(el.tag):
                    tagged.update(decl)
            tagged.update(applied)
            for k, v in tagged.items():
                # an inline style attribute still overrides; presentation attrs are overridden by CSS
                el.set(k, v)

    # 2. walk and drop
    def drop(el, why):
        report['dropped_elements'][why] = report['dropped_elements'].get(why, 0) + 1
        el.getparent().remove(el)

    for el in list(root.iter()):
        if el is root or el.getparent() is None:
            continue
        if not isinstance(el.tag, str):
            drop(el, 'comment/pi')
            continue
        ns = el.tag[1:].split('}')[0] if el.tag.startswith('{') else ''
        name = local(el.tag)
        if ns not in ('', SVG) or name not in KEEP:
            drop(el, (ns.rsplit('/', 1)[-1] + ':' if ns and ns != SVG else '') + name)
    if report['dropped_elements'].get('text') or report['dropped_elements'].get('tspan'):
        report['warnings'].append('TEXT ELEMENTS DROPPED: logo may be incomplete')

    for el in root.iter():
        for k in list(el.attrib):
            v = el.attrib[k]
            ns = k[1:].split('}')[0] if k.startswith('{') else ''
            name = local(k)
            keep = False
            if ns == XLINK and name == 'href' or (not ns and name == 'href'):
                if v.startswith('#') and local(el.tag) == 'use':
                    keep = True
                    if ns:  # normalise to plain href
                        del el.attrib[k]
                        el.set('href', v)
                        continue
            elif not ns and name == 'style':
                decl = []
                for part in v.split(';'):
                    if ':' in part:
                        pk, pv = part.split(':', 1)
                        pk, pv = pk.strip().lower(), pv.strip()
                        if pk in PRES and pk != 'transform' and url_ok(pv) and 'expression' not in pv.lower():
                            decl.append((pk, pv))
                # move to presentation attributes (style beats attributes, so overwrite)
                del el.attrib[k]
                for pk, pv in decl:
                    el.set(pk, pv)
                continue
            elif not ns and (name in GEOM or name in PRES):
                keep = url_ok(v) if 'url(' in v.lower() else True
                if name.lower().startswith('on'):
                    keep = False
            if not keep:
                report['dropped_attrs'][name] = report['dropped_attrs'].get(name, 0) + 1
                del el.attrib[k]
        if 'class' in el.attrib:
            del el.attrib['class']

    # use elements: only internal refs to existing ids
    ids = {e.get('id') for e in root.iter() if isinstance(e.tag, str) and e.get('id')}
    for u in list(root.iter('{%s}use' % SVG, 'use')):
        h = u.get('href') or ''
        if not h.startswith('#') or h[1:] not in ids:
            drop(u, 'use-bad-ref')

    # root: drop width/height later (finalize); keep viewBox. Ensure a viewBox exists.
    if not root.get('viewBox'):
        w, h = root.get('width'), root.get('height')
        num = lambda s: float(re.match(r'[0-9.]+', s).group(0)) if s and re.match(r'[0-9.]+', s) else None
        if num(w) and num(h) and not re.search(r'(mm|cm|in|pt|pc|em|%)$', (w or '') + (h or '')):
            root.set('viewBox', '0 0 %s %s' % (num(w), num(h)))
            report['warnings'].append('viewBox made from width/height')
        else:
            report['warnings'].append('NO VIEWBOX')
    n = sum(1 for e in root.iter() if isinstance(e.tag, str) and local(e.tag) in SHAPES)
    report['shapes'] = n
    etree.cleanup_namespaces(root, top_nsmap={None: SVG})
    out = etree.tostring(root, encoding='unicode')
    # final paranoia checks on output text
    low = out.lower()
    for bad in ('<script', 'javascript:', '<foreignobject', '<image', 'xlink:href="http', 'href="http', '<!entity', '<!doctype', ' on'):
        if bad == ' on':
            if re.search(r'\son[a-z]+\s*=', low):
                raise SystemExit('REJECT: event handler survived in %s' % src)
        elif bad in low:
            raise SystemExit('REJECT: %s survived in %s' % (bad, src))
    open(dst, 'w').write(out + '\n')
    print(json.dumps(report))


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
