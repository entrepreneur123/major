# one round: the converters, the build, the kinds that are right as they are, the errors
cd /home/user/major/maison-note
(git show 6dbfb4d:./tools/data/catalog/ko.products.jsonl; cat tools/data/catalog/ko.products.jsonl) > .work/hold/ko_prev.jsonl
(timeout 110 python3 .work/lux/kr_conv.py > .work/lux/krc.log 2>&1; grep -h "Error" .work/lux/krc.log; sed -n 3p .work/lux/krc.log | cut -c1-60) &
(timeout 100 python3 .work/lux/shopkr_conv.py > .work/lux/sk.log 2>&1; grep -h "Error" .work/lux/sk.log; sed -n 30p .work/lux/sk.log | cut -c1-60) &
(timeout 110 python3 .work/lux/big_conv.py > .work/lux/big.log 2>&1; grep -h "Error" .work/lux/big.log; wc -l < tools/data/catalog/kb.products.jsonl) & wait
node tools/data/catalog.cjs build > .work/build.log; python3 .work/kindfix27.py | tail -1 | cut -c1-200; node tools/data/catalog.cjs build > .work/build.log
grep -c ERROR .work/build.log; grep ERROR .work/build.log | sed 's/^ERROR //' | cut -c1-300 | head -${1:-60}
