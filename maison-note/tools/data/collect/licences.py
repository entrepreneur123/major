# licence, author and size of Commons files, one page at a time (list: json of file names; result kept in lic.json)
import sys,json,os,time;sys.path.insert(0,'tools/photos');import commons as C
C.GAP['commons.wikimedia.org']=2.6;F='.work/g2/lic.json';R=json.load(open(F)) if os.path.exists(F) else {};n=0
for f in json.load(open(sys.argv[1])):
    if f in R:continue
    try:
        x=C.info(f);x.pop('description',None);x['categories']=x.get('categories',[])[:8];R[f]=x
    except Exception as e:print(f,str(e)[:80],flush=True);time.sleep(30);continue
    n+=1
    if n%20==0:json.dump(R,open(F+'.t','w'),ensure_ascii=False);os.replace(F+'.t',F)
json.dump(R,open(F,'w'),ensure_ascii=False);print('done',len(R),sum(1 for v in R.values() if v.get('ok')))
