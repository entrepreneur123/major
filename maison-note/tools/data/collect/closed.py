# Houses whose own terms forbid robots, or whose site answered a robot with 403/429, are not asked for anything
# (tools/data/info/rights.jsonl, read = "no"): ask them first, then change their row. Importing this file puts the
# check in front of every request of the running script. Own domains of a house count, whatever the ending
# (tiffany.kr, tiffany.com); run from maison-note/.
import json,os,urllib.parse,urllib.request
_f=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../info/rights.jsonl')
if not os.path.exists(_f): _f='tools/data/info/rights.jsonl' # a copy of this file in .work
def label(h):
    p=(h or '').lower().rstrip('.').split('.')
    if len(p)>2 and len(p[-1])==2 and p[-2] in('co','com','or','ne','net','org','gov'): p=p[:-1]
    return p[-2] if len(p)>1 else p[0]
CLOSED={label(r['host']) for r in map(json.loads,open(_f,encoding='utf-8')) if r['read']=='no'}
class Closed(Exception): pass
def closed(u): return label(urllib.parse.urlsplit(u).hostname) in CLOSED
def check(u):
    if closed(u): raise Closed('403 not asked: this house does not allow robots (rights.jsonl)')
if not getattr(urllib.request.urlopen,'asks_first',False):
    _open=urllib.request.urlopen
    def urlopen(url,*a,**k):
        check(url if isinstance(url,str) else url.full_url); return _open(url,*a,**k)
    urlopen.asks_first=True; urllib.request.urlopen=urlopen
