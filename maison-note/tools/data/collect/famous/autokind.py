# the checker names the kind an English name ends with; where that is right the item takes it (.work/lux/so_kinds.json, ko_kinds.json)
import re,json,os
E=[re.match(r'ERROR (so|ko)\.products\.jsonl:\d+ ([^:]+): stands under (\w+)/(\w+), but "(.*?)" \((.*?)\) reads like (\w+)',l) for l in open('.work/build.log')]
KEEP=re.compile(r'(?i)pillow slip|pillow mist|\bmug\b|gift set|watch (case|roll|box|winder)|sabot|cummerbund|snuffer|holder|tray|bookend')
W=[];MAN=set(json.load(open('.work/lux/kind_manual.json')))
for f in('so','ko'):
    F=f'.work/lux/{f}_kinds.json';D=json.load(open(F)) if os.path.exists(F) else {};n=0
    for m in E:
        if not m or m[1]!=f:continue
        if m[2] in MAN or KEEP.search(m[5]) or m[2].startswith(('kilian','assouline')):W.append(m[2]);continue
        D[m[2]]=m[7];n+=1
    json.dump(D,open(F,'w'));print(f,n,'taken',len(D))
json.dump(W,open('.work/lux/kind_ok.json','w'))
import sys;sys.path.insert(0,'.work');from cls import CAT;sys.path.insert(0,'.work/lux');from ksub import CATOF
for f in('so','ko'): # the product files at once, so that the converters need not run again
    F=f'tools/data/catalog/{f}.products.jsonl';D=json.load(open(f'.work/lux/{f}_kinds.json'));L=[json.loads(l) for l in open(F) if l.strip()]
    for p in L:
        k=D.get(p['id'])
        if k and (CATOF.get(k) or CAT.get(k)):p['s']=k;p['c']=CATOF.get(k) or CAT[k]
    open(F,'w').write('\n'.join(json.dumps(p,ensure_ascii=False) for p in L)+'\n')
G=json.load(open('tools/data/kinds_ok.json'));G['ok']=sorted(set(G['ok'])|set(W));json.dump(G,open('tools/data/kinds_ok.json','w'),ensure_ascii=False,indent=0);open('tools/data/kinds_ok.json','a').write('\n')
print(len(W),'right as they are',W[:60])
