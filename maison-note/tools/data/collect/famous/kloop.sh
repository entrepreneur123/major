cd /home/user/major/maison-note
python3 .work/lux/norm.py
python3 .work/lux/prune.py
for i in 1 2 3 4 5;do ERRORS=2000 node tools/data/catalog.cjs build > .work/build.log; n=$(grep -c "stands under" <(grep ERROR .work/build.log)); echo "round $i errors $(grep -c ERROR .work/build.log) kinds $n"; [ "$n" = 0 ] && break; python3 .work/lux/autokind.py | cut -c1-120; done
grep "ERROR" .work/build.log | cut -c1-260 | head -30
