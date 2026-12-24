#!/bin/sh
# The robot plays all five worlds and their bosses without drawing anything, in a few minutes.
# Fails on a script error or a world it cannot finish. Logs go to captures/.
set -u
cd "$(dirname "$0")/../game"
mkdir -p ../captures
for w in paper ink thread glass rift; do
	perl -e 'alarm 900; exec @ARGV' "${GODOT:-godot}" --headless --audio-driver Dummy --fixed-fps 60 -- --bot --verify --fresh --fixed --go=run --world=$w --unlocked=4 --wolf=2 --seed=21 > "../captures/verify_$w.log" 2>&1 &
done
wait
bad=0
for w in paper ink thread glass rift; do
	log="../captures/verify_$w.log"
	if grep -qE "^FINISH|ENDING REACHED" "$log" && ! grep -qE "SCRIPT ERROR|Parse Error|SHADER ERROR| MISSING" "$log"; then echo "$w: finished"
	else echo "$w: FAILED"; tail -30 "$log"; bad=1; fi
done
exit $bad
