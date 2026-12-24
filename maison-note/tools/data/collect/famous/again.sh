# one round: the converters, the build, the kinds that are right as they are, the errors
cd /home/user/major/maison-note
python3 .work/lux/shopus_tax.py
(git show 6dbfb4d:./tools/data/catalog/ko.products.jsonl; git show 021bd3e:./tools/data/catalog/ko.products.jsonl; cat tools/data/catalog/ko.products.jsonl) > .work/hold/ko_prev.jsonl
(cat tools/data/catalog/so.products.jsonl 2>/dev/null) > .work/hold/so_prev.jsonl
python3 .work/lux/level_rows.py > .work/lux/lvr.log 2>&1; python3 .work/lux/bloom_rows.py > .work/lux/blr.log 2>&1; python3 .work/lux/pages_shop.py > .work/lux/pgs.log 2>&1
(timeout 400 python3 .work/lux/kr_conv.py > .work/lux/krc.log 2>&1; grep -h "Error" .work/lux/krc.log; grep "items .* with price" .work/lux/krc.log | cut -c1-70) &
(timeout 400 python3 .work/lux/shopkr_conv.py > .work/lux/sk.log 2>&1; grep -h "Error" .work/lux/sk.log; grep "new Counter" .work/lux/sk.log | cut -c1-90) &
(timeout 400 python3 .work/lux/big_conv.py > .work/lux/big.log 2>&1; grep -h "Error" .work/lux/big.log; wc -l < tools/data/catalog/kb.products.jsonl) &
(timeout 400 python3 .work/lux/shopus_conv.py > .work/lux/so.log 2>&1; grep -h "Error" .work/lux/so.log; grep "new Counter" .work/lux/so.log | cut -c1-90) & wait
