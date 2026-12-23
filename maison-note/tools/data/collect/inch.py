# sizes in inches and ounces -> cm and ml, as a last step over a catalogue file
import json,re,sys
F={'½':.5,'¼':.25,'¾':.75,'⅛':.125,'⅜':.375,'⅝':.625,'⅞':.875,'⅓':1/3,'⅔':2/3}
N=r'(?:\d+(?:\.\d+)?(?:\s?[½¼¾⅛⅜⅝⅞⅓⅔]|\s\d/\d{1,2})?|[½¼¾⅛⅜⅝⅞])'
def val(t):
    t=t.strip();v=0
    for m in re.finditer(r'\d+/\d+|\d+(?:\.\d+)?|[½¼¾⅛⅜⅝⅞⅓⅔]',t):
        x=m[0];v+=F[x] if x in F else (int(x.split('/')[0])/int(x.split('/')[1]) if '/' in x else float(x))
    return v
def cm(v):return re.sub(r'\.0$','',f'{v*2.54:.1f}')
def conv(s):
    def one(m):return re.sub(N,lambda x:cm(val(x[0])),m[1])+' cm'
    s=re.sub(rf'((?:{N}\s*(?:x|/|–|-)\s*)*{N})\s?(?:in\b|inch(?:es)?\b|인치|")',one,s)
    s=re.sub(r'(\d+(?:\.\d+)?)\s?(?:fl\.?\s?)?oz\b',lambda m:f'{round(float(m[1])*29.5735/5)*5}ml',s)
    return s
if __name__=='__main__':
    for f in sys.argv[1:]:
        L=[json.loads(l) for l in open(f) if l.strip()];n=0
        for x in L:
            sp=x.get('spec') or (x.get('patch') or {}).get('spec') or {}
            for k,v in sp.items():
                if isinstance(v,str) and k in('크기','케이스','용량','굽','폭') and re.search(r'\d["\s]*(in\b|inch|인치|oz\b|")',v) :
                    w=conv(v)
                    if w!=v:n+=1;print(x['id'],'|',v,'->',w);sp[k]=w
        if n:open(f,'w').write('\n'.join(json.dumps(x,ensure_ascii=False) for x in L)+'\n')
