# Givenchy's pages are in English: "<thing> in <material> with <detail>" -> a Korean name made of the same parts; None when a part is not known
import re
TH=[ # longest first; (english, korean, kind)
('mini slashed dress','미니 슬래시드 드레스','onepiece'),('slashed mini dress','슬래시드 미니 드레스','onepiece'),('mini striped polo dress','스트라이프 폴로 미니 드레스','onepiece'),('midi striped dress','스트라이프 미디 드레스','onepiece'),('short striped dress','스트라이프 쇼트 드레스','onepiece'),('long shirt dress','롱 셔츠 드레스','onepiece'),('midi tailored dress','테일러드 미디 드레스','onepiece'),('draped midi dress','드레이프 미디 드레스','onepiece'),('mini bustier dress','뷔스티에 미니 드레스','onepiece'),('midi bustier dress','뷔스티에 미디 드레스','onepiece'),('long bustier dress','뷔스티에 롱 드레스','onepiece'),('long dress','롱 드레스','onepiece'),('midi dress','미디 드레스','onepiece'),('mini dress','미니 드레스','onepiece'),
('vanity bag','배니티 백','mini'),('bucket bag','버킷 백','bucket'),('cargo backpack','카고 백팩','backpack'),('soft bag','소프트 백','shoulder'),('soft clutch','소프트 클러치','clutch'),('wallet on chain','월릿 온 체인','woc'),('zipped wallet','지퍼 월릿','wallet'),('long wallet','롱 월릿','wallet'),('stamped wallet','스탬프 월릿','wallet'),('wallet','월릿','wallet'),('flap card holder','플랩 카드 홀더','cardholder'),('zipped card holder','지퍼 카드 홀더','cardholder'),('card holder','카드 홀더','cardholder'),('credit card key ring','카드 키링','keyring'),('key ring','키링','keyring'),('pouch','파우치','pouch'),('bag','백','shoulder'),
('heeled mules','힐 뮬','mule'),('flat mules','플랫 뮬','mule'),('square mules','스퀘어 뮬','mule'),('mules','뮬','mule'),('heeled sandals','힐 샌들','sandals'),('cowboy ankle boots','카우보이 앵클 부츠','ankle'),('bicolor ankle boots','투톤 앵클 부츠','ankle'),('over-the-knee boots','오버 더 니 부츠','otk'),('cowboy boots','카우보이 부츠','western'),('bicolor boots','투톤 부츠','boots'),('ankle boots','앵클 부츠','ankle'),('flat boots','플랫 부츠','boots'),('boots','부츠','boots'),('heeled loafers','힐 로퍼','loafer'),('loafers','로퍼','loafer'),('sneakers','스니커즈','sneakers'),('cargo derbies','카고 더비 슈즈','derby'),('derbies','더비 슈즈','derby'),('pointy pumps','포인티드 펌프스','pumps'),('flat slingbacks','플랫 슬링백','slingback'),('slingbacks pumps','슬링백 펌프스','slingback'),
('tie','넥타이','tie'),('reversible scarf','리버서블 스카프','scarf'),('bandeau','방도','twilly'),('belt','벨트','belt'),
('slim fit t-shirt','슬림 핏 티셔츠','tee'),('slim t-shirt','슬림 티셔츠','tee'),('t-shirt','티셔츠','tee'),('slim fit tank top','슬림 핏 탱크톱','top'),('cropped tank top','크롭 탱크톱','top'),('tank top','탱크톱','top'),('bra top','브라톱','top'),('striped top','스트라이프 톱','top'),('sliced top','슬라이스드 톱','top'),('zipped hoodie','집업 후디','hoodie'),('hoodie','후디','hoodie'),('polo sweatshirt','폴로 스웨트셔츠','sweat'),('striped polo','스트라이프 폴로 니트','polo'),('polo','폴로 셔츠','polo'),('zipped cardigan','집업 카디건','cardigan'),('cardigan','카디건','cardigan'),('turtleneck sweater','터틀넥 스웨터','turtleneck'),('draped sweater','드레이프 스웨터','knit'),('asymmetric sweater','비대칭 스웨터','knit'),('slashed sweater','슬래시드 스웨터','knit'),('striped sweater','스트라이프 스웨터','knit'),('sweater','스웨터','knit'),
('double collar bomber','더블 칼라 봄버 재킷','blouson'),('double-collar bomber','더블 칼라 봄버 재킷','blouson'),('cocoon bomber','코쿤 봄버 재킷','blouson'),('bomber','봄버 재킷','blouson'),('aviator blouson','에비에이터 블루종','blouson'),('blouson','블루종','blouson'),('windbreaker','윈드브레이커','parka'),('overshirt','오버셔츠','overshirt'),('cropped biker jacket','크롭 바이커 재킷','leatherjk'),('back-to-front biker jacket','백투프론트 바이커 재킷','leatherjk'),('biker jacket','바이커 재킷','leatherjk'),('sleeveless double-breasted jacket','슬리브리스 더블 브레스트 재킷','blazer'),('single-breasted checked jacket','체크 싱글 브레스트 재킷','blazer'),('double-breasted jacket','더블 브레스트 재킷','blazer'),('cropped checked jacket','체크 크롭 재킷','blazer'),('reverse lapel jacket','리버스 라펠 재킷','blazer'),('short pinch jacket','핀치 쇼트 재킷','blazer'),('cropped jacket','크롭 재킷','blazer'),('jacket','재킷','blazer'),('cropped peacoat','크롭 피코트','coat'),('long tailored coat','롱 테일러드 코트','coat'),('short checked coat','체크 쇼트 코트','coat'),('short coat','쇼트 코트','coat'),('long coat','롱 코트','coat'),('trench','트렌치 코트','trench'),('coat','코트','coat'),
('workwear pants','워크웨어 팬츠','pants'),('cargo pants','카고 팬츠','pants'),('jogger pants','조거 팬츠','pants'),('cropped double pleat pants','더블 플리츠 크롭 팬츠','pants'),('double pleat checked pants','체크 더블 플리츠 팬츠','pants'),('double pleat pants','더블 플리츠 팬츠','pants'),('straight pants','스트레이트 팬츠','pants'),('balloon pants','벌룬 팬츠','pants'),('slim striped pants','슬림 스트라이프 팬츠','pants'),('cigarette pants','시가렛 팬츠','pants'),('pants','팬츠','pants'),('double pleat mini shorts','더블 플리츠 미니 쇼츠','shorts'),('double pleat striped shorts','스트라이프 더블 플리츠 쇼츠','shorts'),('pyjama shorts','파자마 쇼츠','shorts'),('shorts','쇼츠','shorts'),
('straight fit shadow washed jeans','스트레이트 핏 섀도 워시드 진','denim'),('white carpenter herringbone jeans','화이트 헤링본 카펜터 진','denim'),('straight light blue jeans','스트레이트 라이트 블루 진','denim'),('light blue jeans','라이트 블루 진','denim'),('straight fit jeans','스트레이트 핏 진','denim'),('raw balloon jeans','로 데님 벌룬 진','denim'),('raw cocoon jeans','로 데님 코쿤 진','denim'),('washed cocoon jeans','워시드 코쿤 진','denim'),('black jeans','블랙 진','denim'),
('slashed long skirt','슬래시드 롱 스커트','skirt'),('slashed mini skirt','슬래시드 미니스커트','skirt'),('slashed midi skirt','슬래시드 미디 스커트','skirt'),('midi kickback skirt','킥백 미디 스커트','skirt'),('long asymmetric skirt','비대칭 롱 스커트','skirt'),('midi striped skirt','스트라이프 미디 스커트','skirt'),('mini pleated skirt','플리츠 미니스커트','skirt'),('long circular skirt','서큘러 롱 스커트','skirt'),('long draped skirt','드레이프 롱 스커트','skirt'),('midi skirt','미디 스커트','skirt'),('mini skirt','미니스커트','skirt'),
('cropped striped shirt','스트라이프 크롭 셔츠','shirt'),('cropped shirt','크롭 셔츠','shirt'),('back-to-front tie-up shirt','백투프론트 타이업 셔츠','shirt'),('asymmetric shirt','비대칭 셔츠','shirt'),('striped shirt','스트라이프 셔츠','shirt'),('shirt','셔츠','shirt'),
('asymmetric earrings','비대칭 이어링','earring'),('earrings','이어링','earring'),('earcuff','이어커프','earring'),('medal short necklace','메달 쇼트 네크리스','necklace'),('medal long necklace','메달 롱 네크리스','longneck'),('medal necklace','메달 네크리스','necklace'),('short necklace','쇼트 네크리스','necklace'),('dress necklace','드레스 네크리스','necklace'),('jacket necklace','재킷 네크리스','necklace'),('top necklace','톱 네크리스','necklace'),('necklace','네크리스','necklace'),('medal bracelet','메달 브레이슬릿','bracelet'),('cuff bracelet','커프 브레이슬릿','bangle'),('cord bracelet','코드 브레이슬릿','bracelet'),('bracelet','브레이슬릿','bracelet'),('cuff','커프 브레이슬릿','bangle'),('signet ring','시그닛 링','signet'),('ring','링','ring')]
LI=[('4g medal','4G 메달'),('4g','4G'),('micro antigona','마이크로 안티고나'),('mini antigona','미니 안티고나'),('small antigona','스몰 안티고나'),('medium antigona','미디엄 안티고나'),('antigona','안티고나'),('mini voyou','미니 보이유'),('small voyou','스몰 보이유'),('medium voyou','미디엄 보이유'),('voyou','보이유'),('mini pinch','미니 핀치'),('medium pinch','미디엄 핀치'),('shark pinch','샤크 핀치'),('gent pinch','젠트 핀치'),('pinch','핀치'),('gent','젠트'),('tux','턱스'),('boudoir','부두아'),('twisted ribbon','트위스티드 리본'),('sliced square givenchy tape','슬라이스드 스퀘어 지방시 테이프'),('sliced square','슬라이스드 스퀘어'),('sliced','슬라이스드'),('givenchy puffy yard','지방시 퍼피 야드'),('givenchy tape','지방시 테이프'),('givenchy tag','지방시 태그'),('givenchy letters','지방시 레터스'),('multicolor givenchy shadow','멀티컬러 지방시 섀도'),('givenchy','지방시'),('couture seam','쿠튀르 심'),('label','라벨'),('pompom','폼폼'),('bettina','베티나'),('makeup','메이크업'),('jewelry','주얼리'),('the muses','더 뮤즈'),('lucky charms','럭키 참'),('rainbow drop','레인보 드롭'),('heartwood','하트우드'),('sculpted gem','스컬프티드 젬'),('sculpt','스컬프트'),('day','데이'),('cocoon','코쿤'),('cropped','크롭'),('short','쇼트')]
MA=[('mirror effect leather','미러 효과 가죽'),('mirror leather','미러 가죽'),('laminated leather','라미네이트 가죽'),('grained leather','그레인 가죽'),('shiny leather','샤이니 가죽'),('tricolor box leather','삼색 박스 가죽'),('box leather','박스 가죽'),('brushed leather','브러시드 가죽'),('patent leather','페이턴트 가죽'),('nappa leather','나파 가죽'),('zebra pony leather','지브라 포니 가죽'),('leopard-effect pony leather','레오파드 포니 가죽'),('leopard pony-effect leather','레오파드 포니 효과 가죽'),('leopard shearling-effect','레오파드 시어링 효과'),('myxine leather','믹신 가죽'),('jacquard effect leather','자카드 효과 가죽'),('leather','가죽'),('raffia-effect','라피아 효과'),('moiré fabric','모아레 패브릭'),('herringbone white denim','화이트 헤링본 데님'),('medium blue denim','미디엄 블루 데님'),('raw denim','로 데님'),('denim','데님'),('piqué cotton','피케 코튼'),('corduroy','코듀로이'),('fleece','플리스'),('poplin','포플린'),('houndstooth wool','하운즈투스 울'),('leopard jacquard','레오파드 자카드'),('crepe cady','크레이프 카디'),('satin','새틴'),('shearling','시어링'),('nylon','나일론'),('canvas','캔버스'),('knit','니트'),('cashmere','캐시미어'),('mohair','모헤어'),('wool','울'),('cotton','코튼'),('silk','실크'),('metal','메탈'),('enamel','에나멜'),('crystals','크리스털'),('pearls','펄'),('resin','레진')]
DE=[('givenchy paris embroidery','지방시 파리 자수'),('givenchy paris print','지방시 파리 프린트'),('givenchy stamp print','지방시 스탬프 프린트'),('scripty print','스크립티 프린트'),('tulip embroidery','튤립 자수'),('tulip print','튤립 프린트'),('tulip pattern','튤립 패턴'),('tulip','튤립'),('leopard print','레오파드 프린트'),('leaopard print','레오파드 프린트'),('zebra print','지브라 프린트'),('jacquard detail','자카드 디테일'),('lining detail','라이닝 디테일'),('flower detail','플라워 디테일'),('visible lining','라이닝 디테일'),('lining','라이닝 디테일'),('contrasting trims','배색 트리밍'),('fringes','프린지'),('chain','체인'),('bows','보'),('bow','보'),('rose petals','장미 꽃잎'),('rose','장미'),('jewels','주얼 장식'),('pompoms','폼폼'),('stitchings','스티치'),('leather pockets','가죽 포켓'),('leather collar','가죽 칼라'),('shearling collar','시어링 칼라'),('removable collar','탈착 칼라'),('deconstructed collar','디컨스트럭티드 칼라'),('zipped shawl collar','지퍼 숄 칼라'),('satin bands','새틴 밴드'),('givenchy scarf','지방시 스카프'),('givenchy band','지방시 밴드'),('givenchy paris','지방시 파리'),('shearling','시어링')]
def ko(n):
    'Korean name, kind, material words; None if some part of the name is not understood'
    s=' '+re.sub(r'\s+',' ',n.lower()).strip()+' ';s=s.replace(' medium voyou bag ',' medium voyou bag in ').replace(' mini pinch soft',' mini pinch soft').replace('raffia-effect flat mules','flat mules in raffia-effect')
    det='';m=re.search(r' with (.+?) $',s)
    inn=''
    if m:
        d=m[1];s=s[:m.start()]+' ';e=re.search(r' in (.+)$',d)
        if e:inn=e[1];d=d[:e.start()]
        r=next((k for a,k in DE if a==d),None)
        if r is None:return None
        det=r
    m=re.search(r' in (.+?) $',s);mt=inn
    if m:mt=m[1];s=s[:m.start()]+' '
    ms=[]
    for z in re.split(r', | and ',mt) if mt else []:
        r=next((k for a,k in MA if a==z.strip()),None)
        if r is None:return None
        ms.append(r)
    t=s.strip();T=next((x for x in TH if t==x[0] or t.endswith(' '+x[0])),None)
    if not T:return None
    rest=t[:len(t)-len(T[0])].strip();li=''
    if rest:
        li=next((k for a,k in LI if a==rest),None)
        if li is None:return None
    kd=T[2]
    if kd=='blazer' and '데님' in ' '.join(ms):kd='denimjk'
    if kd in('blouson','blazer') and any('가죽' in z for z in ms):kd='leatherjk'
    if kd in('blouson','coat') and ms==['시어링']:kd='shearling'
    if kd=='pants' and any('가죽' in z for z in ms):kd='leatherpt'
    if kd=='onepiece' and ms==['니트']:kd='knitdress'
    k=' '.join(x for x in(li,'/'.join(ms) if len(ms)>1 else ''.join(ms),T[1]) if x)
    if det:k+=f' ({det})'
    return k,kd,ms
CO={'golden yellow':'골드','multicolored':'멀티','chestnut':'브라운','black':'블랙','white':'화이트','red':'레드','brown':'브라운','beige':'베이지','grey':'그레이','gray':'그레이','navy':'네이비','blue':'블루','green':'그린','pink':'핑크','yellow':'옐로','orange':'오렌지','purple':'퍼플','burgundy':'버건디','golden':'골드','gold':'골드','silvery':'실버','silver':'실버','multicolor':'멀티','ivory':'아이보리','cream':'크림','khaki':'카키','camel':'카멜','ecru':'에크루','off white':'오프화이트'}
def col(c):
    c=(c or '').lower().replace('-',' ');r=[]
    for z in re.split(r'[/,]| and ',c):
        z=z.strip();w=CO.get(z) or next((CO[y] for y in reversed(z.split()) if y in CO),None)
        if w and w not in r:r.append(w)
    return ' '.join(r)
FB={'acrylic':'아크릴','cotton':'코튼','wool':'울','cashmere':'캐시미어','silk':'실크','mohair':'모헤어','viscose':'비스코스','acetate':'아세테이트','polyester':'폴리에스터','polyamide':'폴리아미드','elastane':'엘라스탄','linen':'리넨','nylon':'나일론','polyurethane':'폴리우레탄','calfskin leather':'송아지 가죽','calf leather':'송아지 가죽','caflskin leather':'송아지 가죽','calfskin':'송아지 가죽','lambskin leather':'램스킨','lamb leather':'램스킨','lambsksin leather':'램스킨','lambskin':'램스킨','sheep leather':'양가죽','sheepskin leather':'양가죽','buffalo leather':'버펄로 가죽','goat leather':'염소 가죽','goatskin leather':'염소 가죽','cowhide leather':'소가죽','brass':'브라스','raffia':'라피아','virgin wool':'버진 울','cupro':'큐프로','metal':'메탈','shearling':'시어링'}
def comp_en(m):
    m=re.split(r'\. |\.$',(m or '').lower())[0];q=re.findall(r'(\d+)% ([a-z ]+?)(?=,|$| \d)',m)
    if not q or sum(int(a) for a,_ in q)!=100 or any(b.strip() not in FB for _,b in q):return ''
    if len(q)==1 and '가죽' in FB[q[0][1].strip()]+('가죽' if '스킨' in FB[q[0][1].strip()] else ''):return FB[q[0][1].strip()]
    return ', '.join(f'{FB[b.strip()]} {a}%' for a,b in q)
if __name__=='__main__':
    import json,collections
    seen=set();bad=0
    for l in open('.work/lux/kr/givenchy.jsonl'):
        p=(json.loads(l)['ld'] or [{}])[0];n=p.get('name') or ''
        if n in seen:continue
        seen.add(n);r=ko(n)
        if not r:bad+=1;print('??',n);continue
        print(r[0],'|',r[1],'|',n,'|',col(p.get('color')),'<',p.get('color'),'|',comp_en(p.get('material')) or '-- '+(p.get('material') or '')[:60])
    print(bad)
