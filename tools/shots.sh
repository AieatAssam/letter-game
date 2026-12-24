#!/bin/zsh
# shots.sh out.jpg cols "name|WxH|args" ... : render several scenes at once (4 at a time) and make one sheet
cd ${0:A:h}/..; P=$PWD/captures; out=$1; cols=$2; shift 2; rm -f $P/s_*.png(N)
for j in "$@"; do IFS='|' read -r n r a <<< "$j"
 while (( $(jobs -r | wc -l) >= 4 )); do sleep .3; done
 ( LINES_MAX=${LINES_MAX:-6} tools/run.sh $r ${SECS:-60} --fresh --fixed --seed=${SEED:-3} --shot=$P/s_$n ${=a} | sed "s/^/$n: /" ) &
done; wait; tools/py.sh tools/sheet.py $out $cols ${W:-400} $(ls $P/s_*.png)
