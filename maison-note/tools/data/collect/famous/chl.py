import re,json
def grid(t):
    """products of a Chanel list page (first pages carry a quoted json, the further ones a plain one) and the paths of its other pages"""
    for m in re.finditer(r'const pageData = ("(?:[^"\\]|\\.)*")',t):
        y=json.loads(json.loads(m[1]))
        if y.get('mfName')=='productsgrid':
            d=y['data'];return {'products':d.get('products') or [],'page':d.get('page'),'list':(d.get('seo') or {}).get('pageList') or []}
    m=re.search(r'"page":(\{"size":\d+,"totalElements":\d+,"totalPages":\d+,"number":\d+\}),"products":',t)
    if m:
        a,_=json.JSONDecoder().raw_decode(t[m.end():]);return {'products':a,'page':json.loads(m[1]),'list':[]}
