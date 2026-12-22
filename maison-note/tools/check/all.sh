#!/usr/bin/env bash
# Every fast test at once (about a minute and a half). Needs tools/setup.sh serve. Logs: .work/t_<name>.log
cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 1
W=.work; mkdir -p $W/shots; U=http://127.0.0.1:8765/web/index.html; names=(content smoke reg1 reg2 features state imports glyphs)
run() { local n=$1; shift; ( s=$(date +%s); timeout 170 "$@" > $W/t_$n.log 2>&1; c=$?; echo "$c" > $W/t_$n.code; echo "exit $c after $(( $(date +%s) - s )) s" >> $W/t_$n.log ) & }
run content node tools/test/content.cjs; run smoke node tools/test/smoke.cjs $U $W/shots
run reg1 node tools/test/regressions.cjs $U 1/2; run reg2 node tools/test/regressions.cjs $U 2/2
run features node tools/test/features.cjs $U; run state node tools/test/state.cjs $U
run imports node tools/test/imports.mjs; run glyphs python3 -I tools/test/glyphs.py
wait; bad=0
for n in "${names[@]}"; do echo "== $n: $(tail -1 $W/t_$n.log)"; grep -h "FAIL\|SCRIPT\|passed\|PASS \|ERRORS\|missing from\|problems" $W/t_$n.log | cut -c1-220 | tail -4; [[ "$(cat $W/t_$n.code)" == 0 ]] || bad=1; done
exit $bad
