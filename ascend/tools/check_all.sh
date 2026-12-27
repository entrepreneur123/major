#!/usr/bin/env bash
# Every automatic check of the rules, four at a time (about six minutes on four cores).
#   [GODOT=/path/to/godot] ascend/tools/check_all.sh
# One line per check; the last line says how many failed. (gfx_*: looks at the drawn screen, needs xvfb-run.
# own_*: writes the account, so it gets a home folder of its own.)
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT="$(mktemp -d)"
export HERE OUT
OLD="chain ninja pirate mage archer knight"
NEW="axe medic hacker driver batter cook boxer fireman fisher carp magic tamer"     # a new job goes here; it brings src/test/<id>_check.gd
one() {
  local name="$1"; shift
  local log="$OUT/$name.log" mode=--headless
  if [ "${name#gfx_}" != "$name" ]; then
    mode=--gfx
    command -v xvfb-run > /dev/null || { echo "skip  $name   (no xvfb-run on this machine)"; return; }
  fi
  if [ "${name#own_}" != "$name" ]; then       # it writes the account: a home of its own
    XDG_DATA_HOME="$(mktemp -d)" "$HERE/run.sh" 400 "$mode" -- --play --savetest "$@" > "$log" 2>&1
  else
    "$HERE/run.sh" 400 "$mode" -- --play --nosave "$@" > "$log" 2>&1
  fi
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
  echo "hands --tool=hand_probe --hp-runs=300 --hp-quiet"
  echo "gfx_hands --tool=hand_pics --stage=5 --job=mage"
  for j in $OLD $NEW; do
    echo "cards_$j --tool=cards_check --stage=5 --job=$j"
    echo "prisms_$j --tool=prisms_check --stage=5 --job=$j"
    echo "combo_$j --tool=jobs_check --fixed --seed=1 --stage=5 --job=$j --jc=combo --jc-jobs=$j"
  done
  echo "formations --tool=hp_table"
  for r in table save from13 gate end; do echo "own_land_$r --tool=land_check --fixed --fast=8 --seed=1 --stage=2 --job=chain --dc-only=$r"; done
  echo "limit --tool=limit_check --fixed --fast=8 --seed=1 --stage=14 --job=chain"
  echo "foe_rules --tool=foe_rules_check --fixed --fast=4 --seed=1 --stage=5 --job=chain"
  echo "detail_hand --tool=detail_probe --fixed --seed=1 --stage=5 --job=chain --detail-host=hand --detail-all --detail-quit"
  echo "detail_pause --tool=detail_probe --fixed --seed=1 --stage=6 --job=tamer --detail-host=pause --detail-all --detail-quit"
  echo "motion_a --tool=motion_check --fixed --seed=1 --stage=12 --job=chain --mc-sec=7 --mc=slime,grunt,gnat,slinger,charger,pigeon,bomber,sneezer,shield,frog"
  echo "motion_b --tool=motion_check --fixed --seed=1 --stage=12 --job=chain --mc-sec=7 --mc=roller,splitter,mite,hen,chick,shaman,crab,drummer,sniper"
  echo "motion_c --tool=motion_check --fixed --seed=1 --stage=12 --job=chain --mc-sec=7 --mc=thief,stalker,cactus,roly,mortar,mole,bannerman,cloud,brute"
  echo "motion_d --tool=motion_check --fixed --seed=1 --stage=12 --job=chain --mc-sec=7 --mc=squid,healer,pinwheel,bulb,sumo,train,eye,monkey,band"
  echo "pets --tool=pets_check --fixed --seed=1 --stage=5 --job=tamer"
  echo "skins --tool=skins_check --fixed --seed=1 --stage=5 --job=chain"
  echo "stack_ninja --tool=stack_check --stage=5 --job=ninja"
  echo "stack_chain --tool=stack_check --stage=5 --job=chain"
  echo "job_chain --tool=traits_a_check --stage=5 --job=chain"
  echo "job_ninja --tool=traits_a_check --stage=5 --job=ninja"
  echo "job_pirate --tool=traits_b_check --fixed --stage=5 --job=pirate"
  for f in fire ice bolt; do echo "job_mage_$f --tool=traits_b_check --fixed --stage=5 --job=mage --form=$f"; done
  for j in archer knight $NEW; do echo "job_$j --tool=${j}_check --fixed --seed=1 --stage=5 --job=$j"; done
} | xargs -P 4 -L 1 bash -c 'one "$@"' _ | tee "$OUT/all.txt"
bad="$(grep -c '^FAIL' "$OUT/all.txt")"
echo "$(wc -l < "$OUT/all.txt") checks, $bad failed"
[ "$bad" = 0 ]
