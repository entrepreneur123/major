# what the kind check of catalog.cjs says about the items of the English shops: its word is taken unless a person said otherwise (HAND)
import json,re,os
F='.work/lux/sk_kinds.json';M=json.load(open(F)) if os.path.exists(F) else {}
HAND={'lemaire-scarf-charm-garment-jewel-unisex':'brooch','barrie-shearling-collar-in-cashmere-and-alpaca-shore':'muffler','jw-anderson-big-landscape-pearwood-frame':'vase','jw-anderson-small-landscape-pearwood-frame':'vase','jw-anderson-x-eddie-glew-blanket-basket':'furniture','jw-anderson-x-eddie-glew-log-basket':'furniture','rapport-heritage-humidor-burr-walnut':'lighter','victoria-beckham-oversized-soft-square-acetate-frame':'glasses'}
KEEP=re.compile(r'pearwood-frame|glew-blanket|shearling-collar-in|garment-jewel|square-acetate-frame|jayne-champaca|heritage-humidor|loafer-pouch-fish|flat-top-acetate|table-top-|40-knots|sarong|dog-vest|football-jersey|jersey$')
n=0
for l in open('.work/build.log'):
    m=re.match(r'ERROR sk\.products\S*(?: \+ \S+)* ([a-z0-9-]+): stands under (\w+)/(\w+), but .* reads like (\w+)',l)
    if not m:continue
    i,z=m[1],HAND.get(m[1]) or m[4]
    if KEEP.search(i):print('look',l[:200].strip());continue
    if M.get(i)!=z:M[i]=z;n+=1
M.update(HAND);json.dump(M,open(F,'w'),indent=0);print(n,'kinds taken',len(M))
