#!/bin/zsh
# play.sh size secs args.. : the robot plays; prints its log
cd ${0:A:h}/../game; r=$1; s=$2; shift 2
godot --path . --disable-vsync --fixed-fps 60 --resolution $r --audio-driver Dummy -- --bot "$@" > ../captures/play.$$.log 2>&1 & p=$!
( sleep $s; kill $p 2>/dev/null ) & w=$!
wait $p 2>/dev/null; pkill -P $w 2>/dev/null; kill $w 2>/dev/null
grep -E "BOT|SCRIPT ERROR|at: |Invalid|ERROR" ../captures/play.$$.log | grep -v -E "ObjectDB|cleanup|resources still|clear \(" | head -${LINES_MAX:-60}; rm -f ../captures/play.$$.log
