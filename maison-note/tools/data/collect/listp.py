import re
SALE=re.compile(r'(?i)(\d ?%|was\b|was\\|"list"|original|regular price|reduced|인하|할인|discount|sale price|standard price|\bnow\b|%\s?off)')
def listprice(x):
    """(price, on sale?): the higher price that stands beside the present one, where the page says the present one is reduced"""
    p=x.get('p')
    if not p or x['b'] in('acqua-di-parma','dr-barbara-sturm','sisley','la-mer','frederic-malle'):return p,False
    best=p
    for t in x.get('near') or []:
        t=t.replace(' . ','.')
        for m in re.finditer(r"(\d{1,3}(?:[.,' ’]\d{3})+(?:[.,]\d{2})?|\d{2,4}(?:[.,]\d{2})?)(?!\d|\s?(?:mm|cm|ml|%|ct|m\b|g\b))",t):
            s=re.sub(r"[ '’]",'',m[1]);k=re.fullmatch(r'(\d{1,3}(?:[.,]\d{3})+)(?:[.,](\d{2}))?',s)
            v=float(re.sub('[.,]','',k[1])+'.'+(k[2] or '0')) if k else float(s.replace(',','.'))
            if not 1.045*p<v<=3.4*p:continue
            near=t[max(0,m.start()-5):m.end()+5]
            if not re.search(r'₩|\$|€|£|KRW|USD|EUR|GBP|CHF|원|"',near):continue
            i=80 if len(t)>150 else len(t)//2;a,b=(m.end(),i+12) if m.end()<=i+12 else (i,m.start());gap=t[min(a,b):max(a,b)]
            if re.search(r'(?i)\d ?m ?l|\boz\b|spray|motif|reference',t[max(0,m.start()-30):m.end()+30]+gap):continue
            if SALE.search(t[max(0,min(a,b)-34):max(a,b)+44]) or not re.sub(r'[^A-Za-z가-힣]','',re.sub(r'KRW|USD|EUR|GBP|CHF|원','',gap)):best=max(best,v)
    return best,best>p
