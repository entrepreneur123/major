import re
def tmpl(u):
    """address with {w} where the shop's own image server takes a width (each kind tried in resz.py)"""
    m=re.match(r'https://img\.(?:piaget|alange-soehne|rogerdubuis|jaeger-lecoultre)\.com/.*?([0-9a-f]{40}\.jpg)$',u)
    if m:return '/'.join(u.split('/')[:3])+'/open-graph-squared-boxed-image-1/'+m[1] # whole piece on white, 1080 px
    if '{w}' in u:return u
    b0=u.split('?')[0]
    if re.search(r'cdn\.media\.amplience\.net/i/|media\.debeers\.com/i/|images\.hermanmiller\.group/m/|cdn\.thorcommerce\.io/',u):return b0+'?w={w}'
    if 'patek-res.cloudinary.com/media/' in u:return b0.replace('.com/media/','.com/w_{w}/media/')
    if 'objects-prod.cdn.chopard.com' in u:return re.sub(r'w_\d+','w_{w}',b0)
    if 'assetsprod.qeelin.com' in u:return b0+'?x-oss-process=image/resize,w_{w}'
    if re.search(r'www\.grand-seiko\.com/.*/media/',u):return b0+'?mw={w}'
    if re.search(r'(www\.meissen|www\.buccellati|www\.mikimotoamerica)\.com/(pub/)?media/catalog',u):return b0+'?width={w}'
    if 'static2.goldengoose.com' in u:return b0+'?im=Resize={w}'
    if re.match(r'https://www\.chanel\.com/images/as///f_auto//-',u):return b0.replace('/as///f_auto//','/as/w_{w}/f_auto/')
    if 'cdn.shopify.com' in u or '/cdn/shop/' in u:
        u=re.sub(r'([?&])width=\d+(&|$)',lambda m:m.group(1) if m.group(2)=='&' else '',u).rstrip('?&');return u+('&' if '?' in u else '?')+'width={w}'
    if '/dw/image/v2/' in u and 'longchamp' not in u:
        b,_,q=u.partition('?');ps=[p for p in q.split('&') if p and not re.match(r'(sw|sh|sm|cx|cy|cw|ch)=',p)];return b+'?'+'&'.join(['sw={w}']+ps)
    if '/is/image/' in u and not re.search('toryburch|coach|moncler',u):
        b,_,q=u.partition('?')
        q='&'.join(p for p in q.split('&') if p and not re.match(r'(wid|hei|fit)=',p));return b+'?'+(q+'&' if q else '')+'wid={w}'
    if re.search(r'burberry\.com/image/upload/[^/]+$|armani\.com/image/upload/v\d+/',u):return u.replace('/image/upload/','/image/upload/w_{w},c_limit,f_auto,q_auto/')
    m=re.search(r'paulsmith\.com/.*?/([^/]*w_\d+[^/]*c_pad[^/]*)/',u)
    if m:return u.replace(m.group(1),'f_auto,q_auto,w_{w},c_limit')
    if 'valentino-cdn.thron.com' in u:return re.sub(r'/std/\d+x0/','/std/{w}x0/',u)
    if 'ctfassets.net' in u or 'imgix.net' in u:return u.split('?')[0]+'?w={w}'
    return u
