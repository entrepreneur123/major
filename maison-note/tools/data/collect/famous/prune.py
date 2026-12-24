# hand corrections of machine-made entries that are no longer made (merged with the piece we had)
import json,glob
I={json.loads(l)['id'] for f in glob.glob('tools/data/catalog/*.products.jsonl') for l in open(f) if l.strip()}
F='tools/data/catalog/zzzfix.patches.jsonl';L=[l for l in open(F) if l.strip()];K=[l for l in L if json.loads(l)['id'] in I];open(F,'w').write(''.join(K));print(len(L)-len(K),'taken out')
