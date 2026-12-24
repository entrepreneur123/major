# the gallery of one product page, item's own pictures only, in the order of the page
import re,html
uq=lambda l:list(dict.fromkeys(l))
def gallery(b,t,u=''):
    h=html.unescape(t).replace('\\u002F','/').replace('\\/','/')
    if b=='burberry':
        L=[]
        for m in re.finditer(r'gallery__image__picture"?>(.{0,900})',h,re.S):
            q=re.search(r'image/upload/(?:[^"\s]*?/)?([0-9A-F]{8}-[0-9A-F-]{27})',m[1]);L+=[q[1]] if q else []
        return ['https://media.assets.burberry.com/image/upload/w_{w},c_limit,f_auto,q_auto/'+x for x in uq(L)][:7]
    if b=='valentino':
        L=re.findall(r'https://valentino-cdn\.thron\.com/delivery/public/image/valentino/([0-9a-f-]{36})/ihqstx/std/\d+x0/([^"\'\s?]+)',h);m=re.search(r'"@type"\s*:\s*"Product".{0,3000}?/image/valentino/([0-9a-f-]{36})/ihqstx/std/\d+x0/([^"\'\s?]+)',h,re.S)
        nm=m[2] if m else (L[0][1] if L else '');return [f'https://valentino-cdn.thron.com/delivery/public/image/valentino/{a}/ihqstx/std/{{w}}x0/{n}?quality=80&format=auto' for a,n in uq(L) if n==nm][:7]
    if b=='montblanc':
        L=re.findall(r'mtb-swipperGallery__pdpImageCont.{0,900}?data-srcset="(/content/dam/[^"\s]+?\.(?:png|jpe?g))\.transform',h,re.S);return ['https://www.montblanc.com'+x+'.transform.global_image_800_2x.png' for x in uq(L)][:7]
    if b=='dolce-gabbana':
        m=re.search(r'-([A-Z0-9]{10,})\.html',u);k=m[1] if m else '';L=uq(re.findall(r'(/on/demandware\.static/-/Sites-15/default/dw[0-9a-f]+/images/zoom/([A-Z0-9_]+?)_(\d+)\.jpg)',h));S=set();o=[]
        for p,c,n in L:
            if k and c.replace('_','')!=k or n in S:continue
            S.add(n);o.append('https://www.dolcegabbana.com/dw/image/v2/BKDB_PRD'+p+'?sw={w}')
        return o[:7]
    if b=='zegna':
        L=re.findall(r'(https://productimage\.zegna\.com/is/image/zegna/([A-Z0-9]+(?:-[A-Z0-9]*)*?)-([A-Z]))\?',h);k=L[0][1] if L else '';return [a+'?wid={w}' for a,c,n in uq(L) if c==k][:7]
    return []
if __name__=='__main__':
    for b in ['burberry','valentino','montblanc','dolce-gabbana','zegna']:
        L=gallery(b,open(f'.work/lux/raw_{b}.html').read(),'FTCTUTFURL6N0000'.join(['-','.html']) if b[0]=='d' else '');print(b,len(L),[x[-90:] for x in L])
