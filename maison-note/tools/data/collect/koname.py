# Latin words left inside Korean names -> their usual Korean spelling: zzname.patches.jsonl. Run from the project folder after new items came in.
import json,re,glob
D='tools/data/catalog/'
W={'City of Light':'시티 오브 라이트','A Toute Allure':'아 투트 알뤼르','A Toute Berline':'아 투트 베를린','Les Chevaux Dechaines':'레 슈보 데셰네','Le Pommier Sellier':'르 포미에 셀리에',"Le Monde d'Hermes":'르 몽드 데르메스','au Fil de Soie':'오 필 드 수아','Grand Manege a jouets':'그랑 마네쥬 아 주에','Rendez-Vous Chez Hermes':'랑데부 셰 에르메스','Hermes en Contrepoint':'에르메스 앙 콩트르푸앵',"Soleil d'Hermes":'솔레이 데르메스','Mosaique au 24 gold':'모자이크 오 24 골드','Mosaique au 24':'모자이크 오 24',"Cheval d'Orient":'슈발 도리앙','tangram':'탕그램','SECONDSKIN':'세컨드스킨','Detail cuir':'디테일 퀴르','Eschatology':'에스카톨로지','Elements Vetta':'엘리먼츠 베타',"Chaine d'Ancre":'쉔 당크르',"Carnets d'Equateur":'카르네 데콰퇴르',"Duo d'Etriers":'듀오 데트리에',"Bleus d'Ailleurs":'블루 다이외르',"Fleurs d'Orient":'플뢰르 도리앙',"d'Hermes":'데르메스','CASSANDRE':'카산드르','Cassandre':'카산드르','NIKI':'니키','KATE':'케이트','SOLFERINO':'솔페리노','CITY':'시티','City':'시티','Buzz':'버즈','Cashmere':'캐시미어','Oasi':'오아시','Tote':'토트','Cheval':'슈발','Chevaux':'슈보','Mosaique':'모자이크','Contrepoint':'콩트르푸앵','Passifolia':'파시폴리아','Avalon':'아발론','Stitch':'스티치','Triple':'트리플','platinum':'플래티넘','Hourglass':'아워글라스','Oran':'오란','Oasis':'오아시스','Royal':'로얄','Sellier':'셀리에','Constance':'콘스탄스','Derby':'더비','Rock':'락','Flap':'플랩','Folded':'폴디드','Rollup':'롤업','Light':'라이트','Nature':'네이처','Gala':'갈라','MATELASSÉ':'마틀라쎄','CELINE':'셀린느','Gucci':'구찌','Hermes':'에르메스','Amulettes':'아뮬레트','Novita':'노비타','Riley':'라일리','Calvi':'칼비','Allure':'알뤼르','Grand Manege':'그랑 마네쥬','Grand':'그랑','Neospeed':'네오스피드','Detail':'디테일','Dressage':'드레사쥬','Tressage':'트레사쥬','Trefles':'트레플','Euclide':'유클리드','Farandole':'파랑돌','Rewilding':'리와일딩','Brides de Gala':'브리드 드 갈라','Sphere':'스피어','Encadre':'앙카드레','Pique':'피크','Monde':'몽드','Berline':'베를린','Pommier':'포미에','Intervalle':'인터발','Pivot':'피봇','Trek':'트렉','Giro':'지로'}
L=sorted(W,key=len,reverse=True);A={};PT={}
for f in sorted(glob.glob(D+'*.products.jsonl')):
    for l in open(f):
        if l.strip():x=json.loads(l);A.setdefault(x['id'],x)
for f in sorted(glob.glob(D+'*.patches.jsonl')):
    if f.endswith('zzname.patches.jsonl'):continue
    for l in open(f):
        if l.strip():
            x=json.loads(l)
            if x['id'] in A and x['patch'].get('k'):A[x['id']]={**A[x['id']],'k':x['patch']['k']}
out=[]
for i,x in A.items():
    if not x.get('fx') or x['c'] in('car','watch'):continue
    k=x['k']
    for w in L:k=re.sub(r"(?<![A-Za-zÀ-ÿ'])"+re.escape(w)+r"(?![A-Za-zÀ-ÿ'])",W[w],k)
    if x['b']=='diptyque':k=k.replace('스프레이 안감','룸 스프레이').replace('글라스 디퓨저 퍼퓸 안감 보틀','인테리어 디퓨저 글라스 보틀')
    k=k.replace('본드 노 9','본드 넘버 나인')
    k=re.sub(r'(?<!\S)([가-힣]{2,})( \1)+(?!\S)',r'\1',k).replace('롤업 업','롤업').replace('아이섀도 섀도','아이섀도').replace('플랩 랩','플랩').replace('스위코트 코트','스위코트') # the same word twice
    if k!=x['k']:out.append((i,x['k'],k))
open(D+'zzname.patches.jsonl','w').write('\n'.join(json.dumps({'id':i,'patch':{'k':k}},ensure_ascii=False) for i,_,k in out)+'\n')
print(len(out))
if __name__=='__main__':
    import sys
    if '-v' in sys.argv:
        for i,a,b in out:print(i,'|',a,'->',b)
