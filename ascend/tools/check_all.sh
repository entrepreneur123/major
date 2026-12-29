#!/usr/bin/env bash
# Every automatic check of the rules, four at a time (about six minutes on four cores).
#   [GODOT=/path/to/godot] [ONLY=regex of names] [PAR=4] ascend/tools/check_all.sh
# One line per check; the last line says how many failed. (gfx_*: looks at the drawn screen, needs xvfb-run.
# save_*: leaves a run and takes it up again. own_*: writes the account. Both get a home folder of their own.)
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="$(mktemp -d)"
export HERE OUT
OLD="chain ninja pirate mage archer knight"
NEW="axe medic hacker driver batter cook boxer fireman fisher carp magic tamer"     # a new job goes here; it brings src/test/<id>_check.gd
one() {
  local name="$1"; shift
  local log="$OUT/$name.log" mode=--headless how="--play --nosave"
  if [ "${name#gfx_}" != "$name" ]; then
    mode=--gfx
    command -v xvfb-run > /dev/null || { echo "skip  $name   (no xvfb-run on this machine)"; return; }
  fi
  if [ "${name#save_}" != "$name" ]; then             # these write a save: into a home of their own, never into the player's
    how="--bot --savetest"
    [ "$name" = save_lost ] && how=""                 # (it plays by itself)
    export HOME="$OUT/home_$name"
    unset XDG_DATA_HOME
    mkdir -p "$HOME"
  elif [ "${name#own_}" != "$name" ]; then
    how="--play --savetest"
    export XDG_DATA_HOME="$OUT/home_$name"
    mkdir -p "$XDG_DATA_HOME"
  fi
  "$HERE/run.sh" 400 "$mode" -- $how "$@" > "$log" 2>&1
  local sum err
  sum="$(grep -E '^(CHECK_SUM|JOBS_SUM|PARSE_ALL [0-9]|HAND_SUM runs)' "$log" | tail -1)"
  err="$(grep -c 'SCRIPT ERROR\|Parse Error' "$log")"
  if [ -n "$sum" ] && [ "$err" = 0 ] && echo "$sum" | grep -qE 'fail=0|, 0 failed|bad=0'; then
    echo "ok    $name   $sum"
  else
    echo "FAIL  $name   ${sum:-no result} errors=$err   ($log)"
  fi
}
export -f one
{
  echo "parse --tool=parse_all"
  echo "hands --tool=hand_probe --hp-runs=100 --hp-quiet"
  echo "gfx_hands --tool=hand_pics --stage=5 --job=mage"
  for j in $OLD $NEW; do
    echo "cards_$j --tool=cards_check --stage=5 --job=$j"
    echo "prisms_$j --tool=prisms_check --stage=5 --job=$j"
    echo "combo_$j --tool=jobs_check --fixed --seed=1 --stage=5 --job=$j --jc=combo --jc-jobs=$j"
    echo "facts_$j --tool=facts_check --fixed --fast=4 --seed=1 --stage=5 --job=$j"
  done
  for t in 0 1 2; do echo "codex_$t --tool=codex_probe --fixed --codex-met --codex-tab=$t --codex-walk"; done
  echo "formations --tool=hp_table"
  for r in table save from13 gate end; do echo "own_land_$r --tool=land_check --fixed --fast=8 --seed=1 --stage=2 --job=chain --dc-only=$r"; done
  # the account: what it keeps and pays, its pages, the shop, the server's side (with a stand-in for the server)
  for p in doc money days once pages; do echo "own_meta_$p --tool=meta_check --fixed --seed=1 --mc=$p"; done
  for p in fight paid over slots; do echo "save_meta_$p --tool=meta_check --fixed --seed=1 --mc=$p"; done
  for p in rules pages billing ads econ; do echo "own_store_$p --tool=store_check --fixed --seed=1 --sc=$p"; done
  for p in revive revive2; do echo "own_store_$p --tool=store_check --fixed --fast=4 --seed=1 --stage=5 --job=knight --sc=$p"; done
  echo "own_net --tool=net_check --fixed"
  echo "net_pages --tool=net_pages --fixed"
  echo "arena --tool=arena_check --fixed --seed=1 --stage=5 --job=knight"
  echo "gfx_arena_1 --tool=arena_check --fixed --bot --invincible --land=1 --stage=23 --job=knight --seed=3 --ac-only=seen --ac-sec=7"
  echo "gfx_arena_2 --tool=arena_check --fixed --bot --invincible --land=2 --stage=30 --job=pirate --seed=3 --ac-only=seen --ac-sec=8"
  echo "limit --tool=limit_check --fixed --fast=8 --seed=1 --stage=14 --job=chain"
  echo "foe_rules --tool=foe_rules_check --fixed --fast=4 --seed=1 --stage=5 --job=chain"
  echo "pad --tool=pad_check --stage=5 --job=chain --autopick=0.4 --seed=1"
  echo "detail_hand --tool=detail_probe --fixed --seed=1 --stage=5 --job=chain --detail-host=hand --detail-all --detail-quit"
  echo "detail_pause --tool=detail_probe --fixed --seed=1 --stage=6 --job=tamer --detail-host=pause --detail-all --detail-quit"
  echo "motion_a --tool=motion_check --fixed --seed=1 --stage=12 --job=chain --mc-sec=7 --mc=slime,grunt,gnat,slinger,charger,pigeon,bomber,sneezer,shield,frog"
  echo "motion_b --tool=motion_check --fixed --seed=1 --stage=12 --job=chain --mc-sec=7 --mc=roller,splitter,mite,hen,chick,shaman,crab,drummer,sniper"
  echo "motion_c --tool=motion_check --fixed --seed=1 --stage=12 --job=chain --mc-sec=7 --mc=thief,stalker,cactus,roly,mortar,mole,bannerman,cloud,brute"
  echo "motion_d --tool=motion_check --fixed --seed=1 --stage=12 --job=chain --mc-sec=7 --mc=squid,healer,pinwheel,bulb,sumo,train,eye,monkey,band"
  echo "motion_e --tool=motion_check --fixed --seed=1 --stage=12 --job=chain --mc-sec=7 --mc=drum,mop,copycat,tape,porcupine,beaver,spider,fox"
  # the enemies against somebody who only keeps moving; what stands in his way; every wind-up goes on after a break
  R="--bot --noui --fixed --seed=1 --stage=5 --job=knight --tool=runner_check"
  echo "runner_law $R --rn=law"
  echo "runner_rounds $R --rn=rounds"
  for n in 0 9 18 27 36; do echo "runner_reach_$n $R --rn=reach --rn-from=$n --rn-n=9"; echo "runner_leave_$n $R --rn=leave --rn-from=$n --rn-n=9"; done
  echo "snag --tool=snag_check --fixed --seed=1 --stage=5 --job=chain"
  for n in 0 10 20 30 40; do echo "save_winds_$n --tool=resume_check --fixed --seed=1 --stage=8 --job=knight --rc=winds --rc-from=$n --rc-n=10"; done
  # what an augment is worth in real fights (luck is in it: a failure means "look at that card")
  for b in stat prism; do echo "band_$b --tool=cards_meter --bot --botui --fixed --fast=64 --stage=5 --job=chain --cm-band=$b"; done
  echo "pets --tool=pets_check --fixed --seed=1 --stage=5 --job=tamer"
  for part in between pause old twice; do echo "save_$part --tool=resume_check --fixed --seed=1 --stage=8 --job=knight --rc=$part"; done
  for js in $(echo $OLD $NEW | tr ' ' '\n' | paste -d, - - -); do echo "save_${js%%,*} --tool=resume_check --fixed --seed=1 --stage=8 --job=knight --rc=jobs --rc-jobs=$js"; done
  for n in 0 10 20 30 40; do echo "save_foes_$n --tool=resume_check --fixed --seed=1 --stage=8 --job=knight --rc=foes --rc-from=$n --rc-n=10"; done
  T="--tool=tally_check --play --fixed --invincible --autopick=0.05 --seed=1 --stage=14 --job=knight"
  echo "save_tally $T --tc-only=names,hand,resume,strip"
  for n in 0 9 18 27 36 45; do echo "save_tally_$n $T --tc-only=runs --tc-from=$n --tc-n=9"; done
  echo "save_slot --tool=resume_check --fixed --seed=1 --stage=8 --job=knight --rc=slot"
  echo "save_lost --tool=lost_check --play --seed=1 --stage=9 --job=knight"
  echo "skins --tool=skins_check --fixed --seed=1 --stage=5 --job=chain"
  echo "gfx_skins --tool=skins_check --seed=1 --stage=5 --job=chain --sc-only=draw,look"
  echo "stack_ninja --tool=stack_check --stage=5 --job=ninja"
  echo "stack_chain --tool=stack_check --stage=5 --job=chain"
  echo "job_chain --tool=traits_a_check --stage=5 --job=chain"
  echo "job_ninja --tool=traits_a_check --stage=5 --job=ninja"
  echo "job_pirate --tool=traits_b_check --fixed --stage=5 --job=pirate"
  for f in fire ice bolt; do echo "job_mage_$f --tool=traits_b_check --fixed --stage=5 --job=mage --form=$f"; done
  for j in archer knight $NEW; do echo "job_$j --tool=${j}_check --fixed --seed=1 --stage=5 --job=$j"; done
} | grep -E "^(${ONLY:-.*}) " | xargs -P "${PAR:-4}" -L 1 bash -c 'one "$@"' _ | tee "$OUT/all.txt"
bad="$(grep -c '^FAIL' "$OUT/all.txt")"
echo "$(wc -l < "$OUT/all.txt") checks, $bad failed"
[ -s "$OUT/all.txt" ] || { echo "(no check has that name: ONLY must match a whole name, as in ONLY='own_.*|save_.*')"; exit 1; }
[ "$bad" = 0 ]
