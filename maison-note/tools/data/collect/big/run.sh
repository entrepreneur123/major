python3 .work/oh/prep.py >.work/oh/log_prep.txt
for s in "mk.py" "pick2.py" "spec2.py" "fin.py" "final2.py" "ohfix.py";do python3 -W ignore .work/oh/py/$s 2>&1 | grep -v Warning > .work/oh/log_${s%%.*}.txt || true;done
tail -4 .work/oh/log_final2.txt | cut -c1-900
tail -2 .work/oh/log_ohfix.txt | cut -c1-900
