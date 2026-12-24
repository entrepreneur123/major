cd /home/user/major/maison-note
bash .work/lux/again.sh > .work/lux/again.log 2>&1
python3 .work/lux/kindman.py > .work/lux/kindman.log 2>&1
bash .work/lux/kloop.sh > .work/lux/kloop.log 2>&1
bash .work/put.sh > .work/put.log 2>&1 && node .work/dump.mjs > .work/dump.log 2>&1
python3 .work/lux/samecode.py > .work/lux/samecode.log 2>&1; python3 .work/lux/samepic.py > .work/lux/samepic.log 2>&1; python3 .work/lux/fix12.py > .work/lux/fix12.log 2>&1; bash .work/lux/kloop.sh > .work/lux/kloop2.log 2>&1; bash .work/put.sh > .work/put.log 2>&1 && node .work/dump.mjs > .work/dump.log 2>&1
node .work/lux/icons.mjs > .work/icons.log 2>&1; python3 tools/data/collect/shops/picks.py > .work/picks.log 2>&1; python3 .work/lux/sib.py > .work/sib.log 2>&1; python3 .work/lux/latfix.py > .work/latfix.log 2>&1
bash .work/put.sh > .work/put.log 2>&1; node .work/dump.mjs > .work/dump.log 2>&1
node tools/data/info.mjs build > .work/info.log 2>&1; node tools/data/sizes.mjs build > .work/sizes.log 2>&1; node .work/num.mjs > .work/num.log 2>&1; echo FIN > .work/chain.done
