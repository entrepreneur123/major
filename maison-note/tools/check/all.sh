#!/usr/bin/env bash
# Every fast test at once (about four minutes; tens of thousands of item pages are looked at one by one). Needs tools/setup.sh serve. Logs: .work/t_<name>.log
cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 1
W=.work; mkdir -p $W/shots; U=http://127.0.0.1:8765/web/index.html; names=(con1 con2 con3 con4 smoke reg1 reg2 features state imports data prices glyphs public)
run() { local n=$1; shift; ( s=$(date +%s); timeout 400 "$@" > $W/t_$n.log 2>&1; c=$?; echo "$c" > $W/t_$n.code; echo "exit $c after $(( $(date +%s) - s )) s" >> $W/t_$n.log ) & }
run imports node tools/test/imports.mjs; run data node tools/test/data.mjs; run prices node tools/test/prices.mjs; run glyphs python3 -I tools/test/glyphs.py
wait # with nearly a hundred thousand items the browser tests below run out of time beside these
run smoke node tools/test/smoke.cjs $U $W/shots
run reg1 node tools/test/regressions.cjs $U 1/2; run reg2 node tools/test/regressions.cjs $U 2/2
run state node tools/test/state.cjs $U
wait # then every screen of every item, in four shares: they need all processors
for k in 1 2 3 4; do run con$k node tools/test/content.cjs $U $k/4; done
wait; run features node tools/test/features.cjs $U # by itself: it times how soon screens answer
wait; run public node tools/test/public.cjs # makes and serves its own copy of the app; three pages at once are enough for it
wait; bad=0
for n in "${names[@]}"; do echo "== $n: $(tail -1 $W/t_$n.log)"; grep -h "FAIL\|SCRIPT\|passed\|PASS \|ERRORS\|missing from\|problems" $W/t_$n.log | cut -c1-220 | tail -4; [[ "$(cat $W/t_$n.code)" == 0 ]] || bad=1; done
exit $bad
