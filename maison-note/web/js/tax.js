// Taxonomy: every classification MAISON NOTE uses. Within one dimension options are OR-ed; across
// dimensions they are AND-ed. Ids are stable (they appear in links, saved data and the catalogue).
// Judgement-type labels (level, mood, age, occasion) are MAISON NOTE's own editorial view.

const sub = (id, label) => ({ id, label });

export const TAX = {
  gender: [
    { id: 'W', label: '여성' }, { id: 'M', label: '남성' }, { id: 'U', label: '공용' },
  ],

  // Each category: groups of sub-categories, in the order a shop would show them. face: the item whose picture stands for it.
  cat: [
    { id: 'bag', label: '가방', icon: 'bag', face: 'hermes-birkin-25', groups: [
      { label: '손에 드는 가방', subs: [sub('tophandle', '탑핸들백'), sub('tote', '토트·쇼퍼백'), sub('boston', '보스턴·볼링백'), sub('basket', '바스켓·라피아백'), sub('clutch', '클러치'), sub('evening', '이브닝백')] },
      { label: '어깨·크로스', subs: [sub('shoulder', '숄더백'), sub('chain', '체인백'), sub('woc', '월릿 온 체인·폰백'), sub('hobo', '호보백'), sub('baguette', '바게트백'), sub('crossbody', '크로스백'), sub('camera', '카메라백'), sub('saddle', '새들백'), sub('bucket', '버킷백'), sub('mini', '미니백'), sub('messenger', '메신저백')] },
      { label: '등·허리', subs: [sub('backpack', '백팩'), sub('beltbag', '벨트백')] },
      { label: '업무·여행', subs: [sub('briefcase', '브리프케이스'), sub('duffle', '더플·위켄더'), sub('travel', '캐리어·트렁크')] },
    ] },
    { id: 'clothing', label: '의류', icon: 'hanger', face: 'chanel-tweed-jacket', groups: [
      { label: '아우터', subs: [sub('coat', '코트'), sub('trench', '트렌치코트'), sub('cape', '케이프·판초'), sub('blazer', '블레이저·재킷'), sub('tweed', '트위드 재킷'), sub('leatherjk', '가죽·스웨이드 재킷'), sub('blouson', '블루종·봄버'), sub('denimjk', '데님 재킷'), sub('overshirt', '오버셔츠'), sub('down', '패딩·다운'), sub('shearling', '시어링·무스탕'), sub('parka', '파카·윈드브레이커'), sub('vest', '베스트'), sub('ski', '스키·아웃도어 웨어')] },
      { label: '상의', subs: [sub('knit', '니트·스웨터'), sub('turtleneck', '터틀넥'), sub('cardigan', '카디건'), sub('shirt', '셔츠'), sub('blouse', '블라우스'), sub('tee', '티셔츠'), sub('polo', '폴로·피케'), sub('sweat', '스웨트셔츠'), sub('hoodie', '후디·집업'), sub('top', '톱·슬리브리스')] },
      { label: '하의', subs: [sub('pants', '슬랙스·팬츠'), sub('denim', '데님 팬츠'), sub('skirt', '스커트'), sub('shorts', '쇼츠'), sub('leatherpt', '가죽 팬츠'), sub('track', '트랙·조거 팬츠')] },
      { label: '원피스·셋업', subs: [sub('onepiece', '원피스'), sub('knitdress', '니트 원피스'), sub('gown', '이브닝드레스'), sub('suit', '수트·턱시도'), sub('jumpsuit', '점프수트'), sub('swim', '수영복'), sub('lounge', '라운지·이너웨어')] },
    ] },
    { id: 'shoes', label: '신발', icon: 'shoe', face: 'tods-suede-tassel-loafer', groups: [
      { label: '낮은 굽', subs: [sub('loafer', '로퍼'), sub('flats', '발레 플랫'), sub('maryjane', '메리제인'), sub('derby', '더비·옥스퍼드'), sub('monk', '몽크스트랩'), sub('driving', '드라이빙·모카신'), sub('boat', '보트·데크 슈즈')] },
      { label: '굽 있는 신발', subs: [sub('pumps', '펌프스'), sub('slingback', '슬링백'), sub('mule', '뮬'), sub('kitten', '키튼힐'), sub('wedge', '웨지·플랫폼')] },
      { label: '캐주얼', subs: [sub('sneakers', '스니커즈'), sub('runner', '러너·테크 스니커즈'), sub('slimsneaker', '슬림·발레 스니커즈'), sub('slide', '슬라이드·풀 샌들'), sub('sandals', '샌들'), sub('espadrille', '에스파드리유'), sub('clog', '클로그')] },
      { label: '부츠', subs: [sub('ankle', '앵클·첼시 부츠'), sub('boots', '롱부츠'), sub('otk', '오버니 부츠'), sub('combat', '컴뱃 부츠·워커'), sub('western', '웨스턴 부츠'), sub('rainboots', '레인·스노 부츠')] },
    ] },
    { id: 'jewelry', label: '주얼리', icon: 'ring', face: 'cartier-trinity-ring', groups: [
      { label: '반지', subs: [sub('ring', '패션 링'), sub('signet', '시그닛 링'), sub('band', '밴드·커플링'), sub('engagement', '약혼·다이아몬드 링')] },
      { label: '목·귀', subs: [sub('necklace', '목걸이·펜던트'), sub('longneck', '롱 네크리스'), sub('pearl', '진주 주얼리'), sub('stud', '스터드 귀걸이'), sub('earring', '드롭 귀걸이'), sub('hoop', '후프·이어커프')] },
      { label: '손목', subs: [sub('bracelet', '체인 팔찌'), sub('bangle', '뱅글·커프'), sub('tennis', '테니스 팔찌·목걸이')] },
      { label: '그 외', subs: [sub('brooch', '브로치'), sub('charm', '참·키 펜던트'), sub('highjewel', '하이 주얼리')] },
    ] },
    { id: 'watch', label: '시계', icon: 'watch', face: 'rolex-submariner-date', groups: [
      { label: '격식', subs: [sub('dress', '드레스 워치'), sub('shaped', '사각·토노 워치'), sub('jewelwatch', '주얼리 워치')] },
      { label: '스포츠·툴', subs: [sub('diver', '다이버 워치'), sub('chrono', '크로노그래프'), sub('pilot', '파일럿 워치'), sub('gmt', 'GMT·월드타임'), sub('field', '필드·탐험 워치'), sub('luxsport', '일체형 브레이슬릿')] },
      { label: '기계식 기능', subs: [sub('calendar', '문페이즈·캘린더'), sub('tourbillon', '투르비용'), sub('skeleton', '스켈레톤'), sub('complication', '하이 컴플리케이션')] },
      { label: '그 외', subs: [sub('otherwatch', '그 밖의 시계')] },
    ] },
    { id: 'acc', label: '액세서리', icon: 'scarf', face: 'thombrowne-tb001', groups: [
      { label: '패션 소품', subs: [sub('scarf', '실크 스카프'), sub('twilly', '트윌리·반다나'), sub('muffler', '머플러·숄'), sub('belt', '벨트'), sub('hat', '버킷햇·페도라'), sub('cap', '볼캡'), sub('beanie', '비니·니트 모자'), sub('gloves', '장갑'), sub('socks', '양말·타이츠'), sub('hair', '헤어 액세서리'), sub('sunglasses', '선글라스'), sub('glasses', '안경테'), sub('tie', '넥타이'), sub('cuff', '커프스·타이핀')] },
      { label: '가죽 소품', subs: [sub('wallet', '지갑'), sub('cardholder', '카드지갑'), sub('pouch', '파우치'), sub('keyring', '키링·백참'), sub('tech', '폰·테크 케이스'), sub('travelacc', '여권 케이스·여행 소품')] },
      { label: '문구·생활', subs: [sub('writing', '필기구'), sub('agenda', '다이어리·노트'), sub('lighter', '라이터'), sub('umbrella', '우산'), sub('pet', '펫 용품')] },
    ] },
    { id: 'beauty', label: '향수·뷰티', icon: 'perfume', face: 'chanel-no5-edp', groups: [
      { label: '향', subs: [sub('perfume', '하우스 향수'), sub('niche', '니치 향수'), sub('candle', '캔들'), sub('homescent', '디퓨저·룸 스프레이'), sub('discovery', '디스커버리·기프트 세트')] },
      { label: '메이크업', subs: [sub('lip', '립'), sub('base', '베이스'), sub('eyecheek', '아이·치크'), sub('nail', '네일'), sub('tool', '브러시·뷰티 툴')] },
      { label: '케어', subs: [sub('skincare', '스킨케어'), sub('sun', '선케어'), sub('bodycare', '핸드·보디 케어'), sub('bath', '비누·배스'), sub('haircare', '헤어 케어'), sub('grooming', '맨즈 그루밍')] },
    ] },
    { id: 'home', label: '리빙', icon: 'cup', face: 'vitra-eames-lounge-chair', groups: [
      { label: '식탁', subs: [sub('tableware', '접시·테이블웨어'), sub('teaware', '찻잔·머그'), sub('glassware', '크리스털·글라스'), sub('cutlery', '커트러리')] },
      { label: '공간', subs: [sub('blanket', '블랭킷·스로'), sub('cushion', '쿠션·러그'), sub('vase', '화병·오브제'), sub('tray', '트레이·재떨이'), sub('bedding', '침구·타월'), sub('furniture', '가구'), sub('lighting', '조명'), sub('audio', '오디오'), sub('game', '게임·레저'), sub('book', '아트북·데스크 소품'), sub('kids', '키즈·베이비 선물')] },
      { label: '주방과 취미', subs: [sub('kitchen', '주방 가전·조리도구'), sub('cam', '카메라'), sub('instrument', '악기')] },
    ] },
    { id: 'food', label: '미식', icon: 'choco', face: 'patrick-roger-c6', groups: [
      { label: '미식', subs: [sub('chocolate', '초콜릿·과자'), sub('tea', '차'), sub('caviar', '캐비아·트러플·식재료')] },
    ] },
    { id: 'drink', label: '주류', icon: 'glass', face: 'glenmorangie-original-12', groups: [
      { label: '와인', subs: [sub('champagne', '샴페인'), sub('wine', '와인')] },
      { label: '증류주', subs: [sub('whisky', '위스키'), sub('cognac', '코냑'), sub('tequila', '테킬라'), sub('spirits', '진·보드카·럼'), sub('liqueur', '리큐어')] },
      { label: '한국과 일본 술', subs: [sub('sake', '사케·전통주')] },
    ] },
    { id: 'car', label: '자동차', icon: 'car', face: 'lamborghini-temerario', groups: [
      { label: '승용차', subs: [sub('sedan', '세단'), sub('coupe', '쿠페'), sub('convertible', '컨버터블'), sub('suv', 'SUV'), sub('ev', '전기차')] },
      { label: '특별한 차', subs: [sub('hypercar', '하이퍼카'), sub('classic', '클래식카')] },
      { label: '두 바퀴', subs: [sub('moto', '모터사이클'), sub('bicycle', '자전거')] },
      { label: '바다와 하늘', subs: [sub('yacht', '요트'), sub('jet', '비즈니스 제트')] },
    ] },
  ],

  // Category-specific detail (size, fit, heel, case diameter, design, scent family). `cat` ties each
  // option to its category; the filter shows them only when that category is selected.
  detail: [
    { id: 'zmicro', cat: 'bag', label: '마이크로' }, { id: 'zmini', cat: 'bag', label: '미니' }, { id: 'zsmall', cat: 'bag', label: '스몰' }, { id: 'zmedium', cat: 'bag', label: '미디엄' }, { id: 'zlarge', cat: 'bag', label: '라지' },
    { id: 'q11', cat: 'bag', label: '11인치 태블릿이 들어갈 크기' }, { id: 'qa4', cat: 'bag', label: 'A4가 들어갈 크기' }, { id: 'q13', cat: 'bag', label: '13인치 노트북이 들어갈 크기' }, { id: 'q15', cat: 'bag', label: '15인치 노트북이 들어갈 크기' }, // from the stated measures (bagsize.js), never set by hand
    { id: 'fslim', cat: 'clothing', label: '슬림핏' }, { id: 'freg', cat: 'clothing', label: '레귤러핏' }, { id: 'fover', cat: 'clothing', label: '오버핏' }, { id: 'fcrop', cat: 'clothing', label: '크롭' }, { id: 'flong', cat: 'clothing', label: '롱' },
    { id: 'h0', cat: 'shoes', label: '플랫' }, { id: 'h1', cat: 'shoes', label: '로우힐 (4cm 이하)' }, { id: 'h2', cat: 'shoes', label: '미드힐 (5–7cm)' }, { id: 'h3', cat: 'shoes', label: '하이힐 (8cm 이상)' }, { id: 'hp', cat: 'shoes', label: '플랫폼' },
    { id: 'jplain', cat: 'jewelry', label: '플레인' }, { id: 'jmotif', cat: 'jewelry', label: '모티프' }, { id: 'jpave', cat: 'jewelry', label: '파베 세팅' }, { id: 'jsolitaire', cat: 'jewelry', label: '솔리테어' }, { id: 'jbold', cat: 'jewelry', label: '볼드' },
    { id: 'w1', cat: 'watch', label: '29mm 이하' }, { id: 'w2', cat: 'watch', label: '30–35mm' }, { id: 'w3', cat: 'watch', label: '36–39mm' }, { id: 'w4', cat: 'watch', label: '40–42mm' }, { id: 'w5', cat: 'watch', label: '43mm 이상' },
    { id: 'sfloral', cat: 'beauty', label: '플로럴' }, { id: 'swoody', cat: 'beauty', label: '우디' }, { id: 'scitrus', cat: 'beauty', label: '시트러스' }, { id: 'smusk', cat: 'beauty', label: '머스크·파우더리' }, { id: 'samber', cat: 'beauty', label: '앰버·스파이시' }, { id: 'sgourmand', cat: 'beauty', label: '구르망' }, { id: 'sgreen', cat: 'beauty', label: '그린·허벌' }, { id: 'saqua', cat: 'beauty', label: '아쿠아틱' },
  ],
  detailName: [
    { id: 'bag', label: '가방 크기' }, { id: 'clothing', label: '핏·기장' }, { id: 'shoes', label: '굽 높이' }, { id: 'jewelry', label: '주얼리 디자인' }, { id: 'watch', label: '케이스 지름' }, { id: 'beauty', label: '향 계열' },
  ],

  age: [
    { id: '20e', label: '20대 초반' }, { id: '20l', label: '20대 후반' }, { id: '30e', label: '30대 초반' }, { id: '30l', label: '30대 후반' },
    { id: '40', label: '40대' }, { id: '50', label: '50대' }, { id: '60', label: '60대 이상' },
  ],
  occasion: [
    { id: 'daily', label: '데일리' }, { id: 'weekend', label: '주말 나들이' }, { id: 'campus', label: '캠퍼스' }, { id: 'office', label: '출근' },
    { id: 'meeting', label: '비즈니스 미팅' }, { id: 'date', label: '데이트' }, { id: 'formal', label: '하객·격식' }, { id: 'wedding', label: '예물·웨딩' },
    { id: 'party', label: '파티·연말' }, { id: 'travel', label: '여행' }, { id: 'resort', label: '휴양지' }, { id: 'sport', label: '골프·운동' },
    { id: 'gift', label: '선물' }, { id: 'parents', label: '부모님 선물' }, { id: 'selfgift', label: '나에게 주는 선물' },
    { id: 'layer', label: '레이어드' }, { id: 'statement', label: '포인트' },
  ],
  mood: [
    { id: 'minimal', label: '미니멀' }, { id: 'quiet', label: '콰이어트 럭셔리' }, { id: 'oldmoney', label: '올드머니' }, { id: 'classic', label: '클래식' },
    { id: 'officechic', label: '오피스 시크' }, { id: 'french', label: '프렌치 시크' }, { id: 'feminine', label: '페미닌' }, { id: 'romantic', label: '로맨틱' },
    { id: 'ballet', label: '발레코어' }, { id: 'glam', label: '글래머러스' }, { id: 'boho', label: '보헤미안' }, { id: 'vintage', label: '빈티지·레트로' },
    { id: 'y2k', label: 'Y2K' }, { id: 'preppy', label: '프레피' }, { id: 'street', label: '스트릿' }, { id: 'sporty', label: '스포티' },
    { id: 'gorp', label: '고프코어' }, { id: 'western', label: '웨스턴' }, { id: 'resort', label: '리조트' }, { id: 'genderless', label: '젠더리스' },
    { id: 'avant', label: '아방가르드' }, { id: 'dark', label: '다크·고스' }, { id: 'art', label: '아티스틱' }, { id: 'playful', label: '위트·키치' },
  ],
  logo: [
    { id: 'none', label: '로고리스', hint: '로고가 드러나지 않음' },
    { id: 'subtle', label: '은은한 로고', hint: '하드웨어·각인 정도' },
    { id: 'bold', label: '로고 플레이', hint: '패턴·로고가 한눈에' },
  ],
  level: [
    { id: 'entry', label: '입문', hint: '첫 명품으로 고려하기 좋은' },
    { id: 'steady', label: '스테디', hint: '오래 사랑받는 기본' },
    { id: 'high', label: '상위 라인', hint: '하우스의 정점' },
  ],
  // Model grade: price position among all items of the same category, every brand together (engine.js, gradeOf).
  grade: [
    { id: 'g1', label: '최상급', hint: '같은 카테고리에서 가격이 위에서 10% 안' },
    { id: 'g2', label: '상급', hint: '위에서 10–35%' },
    { id: 'g3', label: '중급', hint: '위에서 35–70%' },
    { id: 'g4', label: '입문급', hint: '아래에서 30% 안' },
  ],
  // Can it be bought now? Worked out in engine.js (availOf) from what a source said and when; never a guess.
  avail: [
    { id: 'on', label: '공식 사이트에 있음', hint: '확인한 날 정가와 함께 올라 있던 상품' },
    { id: 'lim', label: '한정판', hint: '수량, 기간, 장소를 정해 판 상품' },
    { id: 'out', label: '공식 사이트 품절', hint: '확인한 날 품절로 표시된 상품' },
    { id: 'end', label: '단종·판매 종료', hint: '더 만들거나 팔지 않는 상품' },
    { id: 'unk', label: '판매 여부 미확인', hint: '지금 파는지 확인하지 못한 상품' },
  ],
  season: [
    { id: 'all', label: '사계절' }, { id: 'ss', label: '봄·여름' }, { id: 'tr', label: '간절기' }, { id: 'fw', label: '가을·겨울' },
  ],
  price: [
    { id: 'b1', label: '30만원 이하', min: 0, max: 300000 },
    { id: 'b2', label: '30–50만원', min: 300001, max: 500000 },
    { id: 'b3', label: '50–100만원', min: 500001, max: 1000000 },
    { id: 'b4', label: '100–200만원', min: 1000001, max: 2000000 },
    { id: 'b5', label: '200–300만원', min: 2000001, max: 3000000 },
    { id: 'b6', label: '300–500만원', min: 3000001, max: 5000000 },
    { id: 'b7', label: '500–1,000만원', min: 5000001, max: 10000000 },
    { id: 'b8', label: '1,000–3,000만원', min: 10000001, max: 30000000 },
    { id: 'b9', label: '3,000만–1억원', min: 30000001, max: 100000000 },
    { id: 'b10', label: '1억원 이상', min: 100000001, max: Infinity },
  ],
  pattern: [
    { id: 'solid', label: '무지' }, { id: 'monogram', label: '모노그램' }, { id: 'logoprint', label: '로고 프린트' }, { id: 'check', label: '체크' },
    { id: 'stripe', label: '스트라이프' }, { id: 'quilt', label: '퀼팅' }, { id: 'woven', label: '위빙·엮음' }, { id: 'tweedy', label: '트위드 조직' },
    { id: 'floral', label: '플로럴' }, { id: 'animal', label: '애니멀' }, { id: 'dot', label: '도트' }, { id: 'graphic', label: '그래픽·일러스트' },
    { id: 'emboss', label: '엠보·크로커 무늬' }, { id: 'studded', label: '스터드 장식' }, { id: 'gemset', label: '스톤 세팅' }, { id: 'embroidery', label: '자수·비즈' },
  ],
  color: [
    { id: 'black', label: '블랙', hex: '#1E1B18' }, { id: 'white', label: '화이트·아이보리', hex: '#F3EEE4' },
    { id: 'beige', label: '베이지·카멜', hex: '#CDB08A' }, { id: 'brown', label: '브라운', hex: '#7A5236' },
    { id: 'grey', label: '그레이', hex: '#A8A39B' }, { id: 'navy', label: '네이비', hex: '#2A3450' }, { id: 'blue', label: '블루', hex: '#2F5DA8' },
    { id: 'sky', label: '스카이블루', hex: '#A9C3D6' }, { id: 'red', label: '레드', hex: '#A3262A' },
    { id: 'burgundy', label: '버건디', hex: '#5B1F2B' }, { id: 'orange', label: '오렌지', hex: '#C8743A' },
    { id: 'yellow', label: '옐로', hex: '#E3C44A' }, { id: 'pink', label: '핑크', hex: '#E3C1B9' },
    { id: 'purple', label: '퍼플', hex: '#77608C' }, { id: 'green', label: '그린', hex: '#41594A' },
    { id: 'khaki', label: '카키·올리브', hex: '#77714E' }, { id: 'gold', label: '골드', hex: '#C9A764' },
    { id: 'rosegold', label: '로즈골드', hex: '#D3A28C' }, { id: 'silver', label: '실버', hex: '#C9C8C4' },
    { id: 'clear', label: '투명', hex: '#EEF2F3' }, { id: 'multi', label: '멀티·패턴', hex: 'multi' },
  ],
  material: [
    { id: 'leather', label: '가죽(기타)' }, { id: 'calf', label: '카프스킨' }, { id: 'lambskin', label: '램스킨' }, { id: 'grained', label: '그레인드 가죽' },
    { id: 'suede', label: '스웨이드' }, { id: 'patent', label: '페이턴트' }, { id: 'exotic', label: '이그조틱 레더' }, { id: 'shearlingm', label: '시어링·퍼' },
    { id: 'canvas', label: '코팅 캔버스' }, { id: 'jacquard', label: '캔버스·자카드' }, { id: 'nylon', label: '나일론' }, { id: 'raffia', label: '라피아' },
    { id: 'tech', label: '기능성 소재' }, { id: 'rubber', label: '러버' }, { id: 'mesh', label: '메쉬' }, { id: 'synthetic', label: '폴리에스테르·합성섬유' },
    { id: 'cashmere', label: '캐시미어' }, { id: 'vicuna', label: '비쿠냐' }, { id: 'wool', label: '울' }, { id: 'alpaca', label: '알파카·모헤어' }, { id: 'tweedm', label: '트위드' },
    { id: 'cotton', label: '코튼·린넨' }, { id: 'denimm', label: '데님' }, { id: 'silk', label: '실크·새틴' }, { id: 'velvet', label: '벨벳' }, { id: 'lace', label: '레이스·시스루' }, { id: 'jersey', label: '저지·비스코스' }, { id: 'downm', label: '다운' },
    { id: 'yg', label: '옐로골드' }, { id: 'wg', label: '화이트골드' }, { id: 'rg', label: '로즈골드' }, { id: 'gold', label: '골드(기타)' }, { id: 'platinum', label: '플래티넘' }, { id: 'silver', label: '실버(925)' },
    { id: 'steel', label: '스틸' }, { id: 'titanium', label: '티타늄' }, { id: 'ceramic', label: '세라믹' }, { id: 'bronze', label: '브론즈' }, { id: 'aluminum', label: '알루미늄' }, { id: 'carbon', label: '카본' }, { id: 'metal', label: '메탈(도금)' },
    { id: 'diamond', label: '다이아몬드' }, { id: 'pearl', label: '진주' }, { id: 'gem', label: '컬러 스톤' }, { id: 'mop', label: '자개·오닉스' }, { id: 'crystal', label: '크리스털' },
    { id: 'resin', label: '레진·아세테이트' }, { id: 'porcelain', label: '도자기' }, { id: 'glass', label: '유리' }, { id: 'wood', label: '우드' },
  ],
  country: [
    { id: 'fr', label: '프랑스' }, { id: 'it', label: '이탈리아' }, { id: 'uk', label: '영국' }, { id: 'us', label: '미국' },
    { id: 'ch', label: '스위스' }, { id: 'jp', label: '일본' }, { id: 'kr', label: '한국' }, { id: 'es', label: '스페인' },
    { id: 'de', label: '독일' }, { id: 'be', label: '벨기에' }, { id: 'se', label: '스웨덴' }, { id: 'dk', label: '덴마크' },
    { id: 'ca', label: '캐나다' }, { id: 'au', label: '호주' }, { id: 'at', label: '오스트리아' }, { id: 'hu', label: '헝가리' },
    { id: 'om', label: '오만' }, { id: 'hk', label: '홍콩' }, { id: 'nl', label: '네덜란드' }, { id: 'pt', label: '포르투갈' },
    { id: 'tr', label: '튀르키예' }, { id: 'hr', label: '크로아티아' }, { id: 'mx', label: '멕시코' }, { id: 'pl', label: '폴란드' },
    { id: 'cl', label: '칠레' }, { id: 'gt', label: '과테말라' }, { id: 've', label: '베네수엘라' }, { id: 'bb', label: '바베이도스' }, { id: 'jm', label: '자메이카' },
    { id: 'in', label: '인도' }, { id: 'ua', label: '우크라이나' }, { id: 'lb', label: '레바논' }, { id: 'mc', label: '모나코' }, { id: 'cz', label: '체코' }, { id: 'za', label: '남아프리카공화국' }, { id: 'bg', label: '불가리아' },
    { id: 'br', label: '브라질' }, { id: 'ge', label: '조지아' }, { id: 'ie', label: '아일랜드' }, { id: 'ro', label: '루마니아' }, { id: 'ec', label: '에콰도르' },
    { id: 'no', label: '노르웨이' }, { id: 'gr', label: '그리스' }, { id: 'sg', label: '싱가포르' }, { id: 'fi', label: '핀란드' }, { id: 'co', label: '콜롬비아' }, { id: 'nz', label: '뉴질랜드' }, { id: 'il', label: '이스라엘' }, { id: 'cn', label: '중국' },
  ],
  // Derived from each brand's founding year, so it is factual rather than a judgement.
  era: [
    { id: 'heritage', label: '헤리티지', hint: '1980년 이전 설립' },
    { id: 'modern', label: '모던', hint: '1980–1999년 설립' },
    { id: 'new', label: '뉴 제너레이션', hint: '2000년 이후 설립' },
  ],
  // Year the model first appeared (only where a source gives it).
  decade: [
    { id: 'd0', label: '1950년 이전', min: 0, max: 1949 }, { id: 'd1', label: '1950–60년대', min: 1950, max: 1969 },
    { id: 'd2', label: '1970–80년대', min: 1970, max: 1989 }, { id: 'd3', label: '1990년대', min: 1990, max: 1999 },
    { id: 'd4', label: '2000년대', min: 2000, max: 2009 }, { id: 'd5', label: '2010년대', min: 2010, max: 2019 },
    { id: 'd6', label: '2020년 이후', min: 2020, max: 9999 },
  ],
  // Level of the brand by price: MAISON NOTE's own grouping, not an official ranking. A brand's record holds
  // top, core or access; engine.js levelOf moves it by where its own prices sit in its field.
  tier: [
    { id: 'top', label: '하이엔드' },
    { id: 'high', label: '하이 럭셔리' },
    { id: 'core', label: '럭셔리' },
    { id: 'access', label: '프리미엄' },
  ],
  // Who owns the brand today (sourced, checked in December 2026).
  group: [
    { id: 'lvmh', label: 'LVMH' }, { id: 'kering', label: '케링' }, { id: 'richemont', label: '리치몬트' }, { id: 'pradagroup', label: '1913 그룹(옛 프라다 그룹)' },
    { id: 'swatch', label: '스와치 그룹' }, { id: 'puig', label: '푸이그' }, { id: 'otb', label: 'OTB' }, { id: 'tapestry', label: '태피스트리' },
    { id: 'zegnagroup', label: '에르메네질도 제냐 그룹' }, { id: 'armanigroup', label: '아르마니 그룹' }, { id: 'esteelauder', label: '에스티 로더' }, { id: 'loreal', label: '로레알' },
    { id: 'monclergroup', label: '몽클레르 그룹' }, { id: 'family', label: '창업가·가족 소유' }, { id: 'listed', label: '단독 상장사' }, { id: 'other', label: '그 외 그룹·투자사' },
  ],
};

/** Flat sub-category list per category (keeps the shape older code expects). */
for (const c of TAX.cat) c.subs = c.groups.flatMap((g) => g.subs);
