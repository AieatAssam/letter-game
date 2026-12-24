#!/bin/zsh
# run.sh WxH maxsecs args... : run the game, print only errors, always stop after maxsecs
cd ${0:A:h}/../game; r=$1; s=$2; shift 2
godot --path . --disable-vsync --fixed-fps 60 --resolution $r --quit-after ${QUIT:-100000} -- "$@" > ../captures/run.$$.log 2>&1 & p=$!
( sleep $s; kill $p 2>/dev/null ) & w=$!
wait $p 2>/dev/null; pkill -P $w 2>/dev/null; kill $w 2>/dev/null
grep -v -E "ObjectDB|cleanup \(core|resources still|clear \(core|^$|^Godot|^Metal|^Vulkan" ../captures/run.$$.log | head -${LINES_MAX:-14}; rm -f ../captures/run.$$.log
