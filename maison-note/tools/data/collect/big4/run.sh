for s in mk.py pick2.py spec2.py fin.py final2.py;do python3 -W ignore .work/oy/py/$s > .work/oy/log_${s%%.*}.txt 2>&1 || { echo FAIL $s; tail -3 .work/oy/log_${s%%.*}.txt; break; };done
