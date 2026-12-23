import json,sys,random
sys.path.insert(0,'.work/oh')
random.seed(int(sys.argv[2]) if len(sys.argv)>2 else 5)
def of(o):
    o=o.get('offers');o=o[0] if isinstance(o,list) and o else o
    return (str(o.get('price') or o.get('lowPrice') or (o.get('priceSpecification') or {} if isinstance(o.get('priceSpecification'),dict) else {}).get('price')),o.get('priceCurrency')) if isinstance(o,dict) else None
for b in sys.argv[1].split(','):
    O=json.load(open(f'.work/oh/pg/{b}.json'));print('=====',b,len(O))
    for u,v in random.sample(list(O.items()),min(int(sys.argv[3]) if len(sys.argv)>3 else 4,len(O))):
        o=(v['ld'] or [{}])[0]
        print('-',u.split('/',3)[3][-80:],'| h1',v['h1'][:70],'| ti',v['ti'][:80],'| ld',str(o.get('name'))[:60],of(o),o.get('category'),o.get('material'),o.get('color'),'| tx',v['tx'][len(v['h1']):][:170].replace(' . . .','').replace(' . .',''))
