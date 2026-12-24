# two houses whose Korean pages are written in English: Thom Browne (names by hand, tb_names.tsv) and Chaumet (names by rule)
import json,re,html,collections
from urllib.parse import unquote as Q
from ksub import CATOF
TBC={'001':'black','100':'white','415':'navy','035':'grey','055':'grey','025':'grey','045':'silver','982':'multi','480':'blue','275':'beige','015':'grey','960':''}
TBM=[('울 캐시미어','wool cashmere','울 캐시미어'),('메리노 울','wool','메리노 울'),('캐시미어','cashmere','캐시미어'),('슈퍼 120수 트윌','wool','울 트윌 (슈퍼 120수)'),('울 플란넬','wool','울 플란넬'),('트위드','tweedm','트위드'),('울 ','wool','울'),('플란넬','','플란넬'),('시어링','shearlingm','시어링'),('페블 그레인','grained','페블 그레인 가죽'),('페블 루치도','leather','페블 루치도 가죽'),('카프','calf','송아지 가죽'),('코튼','cotton','코튼'),('옥스퍼드','','옥스퍼드'),('포플린','','포플린'),('저지','jersey','저지'),('피케','','피케'),('시어서커','','시어서커'),('나일론','nylon','나일론'),('스털링 실버','silver','스털링 실버'),('실버 플래티넘','silver','실버 플래티넘'),('실버 에나멜','silver','실버, 에나멜'),('티타늄','titanium','티타늄'),('크리스털','crystal','크리스털'),('포슬린','porcelain','포슬린'),('폴리 트윌','','폴리 트윌'),('와플','','와플'),('루프백','','루프백')]
KM={'jacket':'blouson','brogue':'derby','flat':'flats','tiebar':'cuff','decor':'kitchen','kitchen':'kitchen','bath':'bedding'}
def tb():
    N={l.split('\t')[0]:l.rstrip('\n').split('\t')[1:] for l in open('.work/lux/tb_names.tsv') if l.strip()}
    for l in open('.work/lux/kr/thom-browne.jsonl'):
        x=json.loads(l);u=Q(x['u']);m=re.search(r'-([a-z]{3}\d{3}[a-z])-([a-z0-9]{5})-(\d{3})$',u);t=html.unescape(x['og'].get('og:title') or '')
        if not m or m[1] not in N or 'Official' in t:continue
        k,s=N[m[1]];s=KM.get(s,s);c={'kitchen':'home','cuff':'acc'}.get(s) or CATOF[s];mm=next((a for a in TBM if a[0] in k),None)
        o=dict(b='thom-browne',n=re.sub(r"'S\b","'s",t.replace('’',"'")).replace('Mm','mm')+' '+m[1].upper(),k=k,c=c,s=s,g=['U'] if m[1][0]=='u' else ['W'] if m[1][0]=='f' else ['M'],p=0,cl=[z for z in [TBC.get(m[3],'')] if z and ('펀믹스' not in k or m[3]=='982')],mt=mm[1].split() if mm else [],spec={'소재':mm[2]} if mm else {},src=x['u'],code=m[1].upper(),st=m[1],im=[re.sub(r'^http:','https:',i) for i in x['im'] if i.startswith('https')][:7],col='',sale=0)
        if s in('glasses','sunglasses') and mm:o['spec']={'프레임':mm[2]}
        if '(여성)' in k:o['k']=k.replace(' (여성)',' (FJQ024)')
        yield o
COL=[('joséphine aigrette','조세핀 에그레트'),('joséphine impériale','조세핀 앵페리알'),('triomphe de chaumet','트리옹프 드 쇼메'),('joséphine','조세핀'),('jeux de liens','죄 드 리앙'),('liens évidence','리앙 에비당스'),('liens','리앙'),('bee de chaumet','비 드 쇼메'),('torsade de chaumet','토르사드 드 쇼메'),('les éternelles de chaumet','레 제테르넬 드 쇼메'),('hortensia','오르텐시아'),('laurier','로리에'),('mélodie nacrée','멜로디 나크레')]
MET=[('white gold','화이트 골드','wg','silver'),('rose gold','로즈 골드','rg','rosegold'),('yellow gold','옐로 골드','yg','gold'),('platinum','플래티넘','platinum','silver'),('steel','스틸','steel','silver')]
KIN=[('solitaire','솔리테어 링','engagement'),('hoop earrings','후프 이어링','hoop'),('wedding band','웨딩 밴드','band'),('earrings','이어링','earring'),('earring','이어링','earring'),('pendant','펜던트','necklace'),('necklace','네크리스','necklace'),('bracelet','브레이슬릿','bracelet'),('brooch','브로치','brooch'),('watch','워치','jewelwatch'),('ring','링','ring')]
STO=[('black aventurine','블랙 어벤추린','gem'),('yellow diamond','옐로 다이아몬드','diamond'),('mother-of-pearl','마더 오브 펄','mop'),('malachite','말라카이트','gem'),('carnelian','카넬리안','gem'),('onyx','오닉스','mop'),('aquamarine','아쿠아마린','gem'),('sapphire','사파이어','gem'),('pearls','진주','pearl'),('rub(?:y|ie)','루비','gem'),('emerald','에메랄드','gem'),('garnet','가넷','gem'),('tourmaline','투르말린','gem'),('spinel','스피넬','gem'),('tanzanite','탄자나이트','gem'),('opal','오팔','gem'),('topaz','토파즈','gem'),('tsavorite','차보라이트','gem'),('morganite','모거나이트','gem'),('peridot','페리도트','gem'),('turquoise','터콰이즈','gem'),('lapis','라피스 라줄리','gem'),('(?<!shaped )diamond','다이아몬드','diamond')]
KC=[('조세핀 아그레뜨','조세핀 아그레뜨','Joséphine Aigrette'),('조세핀 임페리얼','조세핀 임페리얼','Joséphine Impériale'),('트리옹프 드 쇼메','트리옹프 드 쇼메','Triomphe de Chaumet'),('조세핀','조세핀','Joséphine'),('주 드 리앙','주 드 리앙','Jeux de Liens'),('리앙 에비당스','리앙 에비당스','Liens Évidence'),('리앙 다무르','리앙 다무르','Liens d\'Amour'),('리앙','리앙','Liens'),('비 드 쇼메','비 드 쇼메','Bee de Chaumet'),('토르사드 드 쇼메','토르사드 드 쇼메','Torsade de Chaumet'),('레 제떼르넬 드 쇼메','레 제떼르넬 드 쇼메','Les Éternelles de Chaumet'),('호텐시아','호텐시아','Hortensia'),('로리에','로리에','Laurier')]
KM2=[('화이트 골드','wg','silver'),('로즈 골드','rg','rosegold'),('핑크 골드','rg','rosegold'),('옐로 골드','yg','gold'),('옐로우 골드','yg','gold'),('플래티넘','platinum','silver'),('스틸','steel','silver')]
KK=[('솔리테어','engagement'),('후프 이어링','hoop'),('이어커프','hoop'),('웨딩 밴드','band'),('이어링','earring'),('펜던트','necklace'),('네크리스','necklace'),('뱅글','bangle'),('커프','bangle'),('브레이슬릿','bracelet'),('브로치','brooch'),('워치','jewelwatch'),('링','ring'),('참','charm')]
KS=[('마더 오브 펄','mop'),('자개','mop'),('말라카이트','gem'),('카넬리안','gem'),('커넬리언','gem'),('카닐리언','gem'),('오닉스','mop'),('아쿠아마린','gem'),('사파이어','gem'),('루비','gem'),('에메랄드','gem'),('가넷','gem'),('투르말린','gem'),('스피넬','gem'),('오팔','gem'),('토파즈','gem'),('터콰이즈','gem'),('라피스','gem'),('차보라이트','gem'),('진주','pearl'),('다이아몬드','diamond')]
def chaumet():
    """names, stones and prices as the house's own Korean product data has them"""
    seen=set()
    for l in open('.work/probe/chaumet_kr.jsonl'):
        x=json.loads(l);t=re.sub(r'\s+',' ',x['t'] or '').strip();d=re.sub(r'\s+',' ',re.sub(r'<[^>]+>',' ',html.unescape(x['d'] or ''))).strip();d=re.sub(r'Torsade de Chaumet ?','토르사드 드 쇼메 ',d).replace('Bee de Chaumet ','비 드 쇼메 ');sl=x['u'].split('/')[-1];m=re.search(r'-([a-z]?\d[0-9a-z]{4,6})$',sl)
        if not m or m[1] in seen:continue
        seen.add(m[1]);h=d[:110]
        if re.search('tiara|티아라|맞춤|스트랩$|교체|유니크',t+' '+h):yield('?',x['u'],t);continue
        co=next((c for c in KC if c[0] in h),None) or next((c for c in KC if c[0] in d),None);me=next((a for a in KM2 if a[0] in t),None) or next((a for a in KM2 if a[0] in h),None);ki=next((a for a in KK if a[0] in t),None) or next((a for a in KK if a[0] in h),None)
        if not(co and me and ki):yield('?',x['u'],t,h);continue
        one='개별 판매' in t or '개별 판매' in h;t2=re.sub(r',? ?개별 판매','',t).replace('다이아몬드 세팅 ','').replace(', 다이아몬드, 다이아몬드',', 다이아몬드');t2=re.sub(r'(캐럿) 다이아몬드, 다이아몬드',r'\1 다이아몬드',t2);t2=re.sub(', (미디엄|스몰|라지) 모델',r' \1',t2)
        k=(co[1]+' '+t2 if co[0] not in t2 else t2);w=re.search(r'(\d+(?:[.,]\d+)?) ?mm',t);st=[a for a in KS if a[0] in t+' '+h]
        sp={'소재':', '.join([me[0].replace('옐로우','옐로')]+list(dict.fromkeys(a[0] for a in st)))[:80]}
        if w:sp['폭' if ki[1] in('ring','band','bracelet','bangle') else '크기']=w[1].replace(',','.')+'mm'
        ct=re.search(r'약 (\d{1,2}(?:\.\d+)?) ?캐럿',d)
        if ct:sp['캐럿']='약 '+ct[1]+'캐럿'
        en=' '.join(z if z in('and','of','with') else z.upper() if z in('ii',) else z[:1].upper()+z[1:] for z in re.sub(r'(\d) (\d\d) carat',r'\1.\2 carat',re.sub(r'(\d)-(\d)mm',r'\1.\2mm',sl[:m.start()]).replace('-',' ')).split());en=en.replace('Diamond Diamonds','Diamonds')
        yield dict(b='chaumet',n=(co[2]+' '+en)[:82].rstrip(' ,')+' '+m[1].upper(),k=k+(' (한 짝)' if one else ''),c='watch' if ki[1]=='jewelwatch' else 'jewelry',s=ki[1],g=['W'] if co[1]!='리앙 에비당스' and ki[1]!='band' else ['U'],p=(x.get('pm') or 0)//100,cl=[me[2]],mt=[me[1]]+list(dict.fromkeys(a[1] for a in st)),spec=sp,src=x['u'],code=m[1].upper(),st=m[1],im=['https:'+i if i.startswith('//') else i for i in (x['im'] or [])][:7],col='',sale=0)
if __name__=='__main__':
    bad=0
    for o in list(tb())+list(chaumet()):
        if isinstance(o,tuple):bad+=1;print('SKIP',o[1:]);continue
        print(o['b'][:4],'|',o['k'],'|',o['n'],'|',o['s'],o['g'],o['cl'],o['mt'],o['spec'],len(o['im']))
    print(bad)
