# robots.txt as RFC 9309 reads it: own group or *, longest matching rule wins, allow wins a tie, * and a closing $ are wild
import re,sys;sys.path.insert(0,'.work');import fetch
from urllib.parse import urlparse,unquote
def groups(t):
    g=[];ua=[];rules=[];last=None
    for l in t.splitlines():
        l=l.split('#')[0].strip();m=re.match(r'([A-Za-z-]+)\s*:\s*(.*)$',l)
        if not m:continue
        k,v=m.group(1).lower(),m.group(2).strip()
        if k=='user-agent':
            if last!='ua':
                if ua:g.append((ua,rules))
                ua,rules=[],[]
            ua.append(v.lower());last='ua'
        elif k in('allow','disallow'):
            if v:rules.append((k,v))
            last='r'
    if ua:g.append((ua,rules))
    return g
def rx(p):
    e=p.endswith('$');p=p[:-1] if e else p
    return re.compile('.*'.join(re.escape(unquote(x)) for x in p.split('*'))+('$' if e else ''))
def allowed(t,url,name='maisonnotebuild'):
    G=groups(t);own=[r for u,rs in G if any(x!='*' and x in name for x in u) for r in rs]
    R=own or [r for u,rs in G if '*' in u for r in rs]
    x=urlparse(url);path=unquote(x.path or '/')+(('?'+x.query) if x.query else '')
    best=(-1,'allow','')
    for k,p in R:
        if not p.startswith(('/','*')):continue
        if rx(p).match(path) and (len(p)>best[0] or len(p)==best[0] and k=='allow'):best=(len(p),k,p)
    return best[1]=='allow',best[2]
if __name__=='__main__':
    import json
    r=json.load(open('.work/og.json'));A={x['id']:x for x in json.load(open('.work/src_all.json'))};T={}
    for i,v in r.items():
        if v.get('err')!='robots':continue
        u=A[i]['src'];h=urlparse(u).netloc
        if h not in T:
            try:T[h]=fetch.get(f'https://{h}/robots.txt',12)[2]
            except Exception as e:T[h]='User-agent: *\nDisallow: /';print(h,e)
        print(allowed(T[h],u),u[:110])
