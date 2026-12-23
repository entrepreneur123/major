python3 .work/ox/prep.py >.work/ox/log_prep.txt
for s in "mk.py" "pick2.py" "spec2.py" "fin.py" "final2.py" "ohfix.py";do python3 -W ignore .work/ox/py/$s 2>&1 | grep -v Warning > .work/ox/log_${s%%.*}.txt || true;done
tail -4 .work/ox/log_final2.txt | cut -c1-900
tail -2 .work/ox/log_ohfix.txt | cut -c1-900
python3 .work/ox/py/post.py; python3 .work/gpatch.py
python3 .work/oldn/drop.py
