# Latin words inside a Korean name -> as Korean shops say them: the hand list first (sk_words.tsv), then the word list of names.py
import re,sys,collections;sys.path.insert(0,'.work')
import names
LN={}
for l in open('.work/lux/sk_words.tsv'):
    q=l.rstrip('\n').split('\t')
    if len(q)==2:LN[q[0].lower()]=q[1]
MISS=collections.Counter()
KEEP=r'[A-Z]{1,3}|[A-Z]\d+|\d+[A-Z]*|XXS|XXL|RWB|MM|mm|cm|ml|cl|x'
def hangul(t,b=''):
    t=t.replace('œ','oe').replace('Œ','OE').replace('’',"'")
    def r(m):
        w=m[0];l=w.lower().strip("'-")
        if l in LN:return LN[l]
        if re.fullmatch(KEEP,w):return w
        k=names.word(w)
        if k=='-':return ''
        if k and re.search('[가-힣]',k):return k
        MISS[b+' '+w]+=1;return w
    return re.sub(r'\s+',' ',re.sub(r"[A-Za-zÀ-ÿ][A-Za-zÀ-ÿ'\-]*",r,t)).strip()
