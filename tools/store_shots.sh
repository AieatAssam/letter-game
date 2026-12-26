#!/bin/zsh
# store_shots.sh [out_dir] [moment:format ...] : take the App Store pictures (see tools/store_shots.gd). With no list it takes all of them.
# Three run at once. All of them take about ten minutes, because the robot plays the game up to its moment.
cd ${0:A:h}/..; out=${1:-store/app-store}; [[ $out = /* ]] || out=$PWD/$out; (( $# )) && shift
shots=(01-catch 02-naiad 03-word 04-ink 05-phoenix 06-thread 07-rift 08-glass 09-words 10-shop)
if (( ! $# )); then
	for f in iphone-6.9 iphone-6.3 ipad-13; do for s in $shots; do set -- "$@" $s:$f; done; done
	set -- "$@" header search-results
fi
one() {
	local s=${1%%:*} f=${1#*:} file log=$(mktemp)
	if [[ $1 = *:* ]]; then file=$out/screenshots/$f/$s; else file=$out/creative/$s; f=art; fi
	mkdir -p ${file:h}
	godot --path game --audio-driver Dummy --disable-vsync --fixed-fps 60 -s $PWD/tools/store_shots.gd -- --fresh --fixed --moment=${s#[0-9][0-9]-} --format=$f --out=$file.png ${=EXTRA} > $log 2>&1 & local p=$!
	( sleep ${SECS:-240}; kill $p 2>/dev/null ) & local w=$!
	wait $p 2>/dev/null; pkill -P $w; kill $w 2>/dev/null
	grep -E "SCRIPT ERROR|Parse Error|never came|came out|does not hold" $log | head -3
	[[ -f $file.png ]] || echo "FAILED $1"
	# screenshots are sent as JPEG, the two artworks as PNG
	[[ $f = art || ! -f $file.png ]] || { sips -s format jpeg -s formatOptions 92 $file.png --out $file.jpg > /dev/null && rm $file.png; }
	rm -f $log
}
pids=()
for j in "$@"; do
	while (( ${#pids} >= ${JOBS:-3} )); do sleep .3; for p in $pids; do kill -0 $p 2>/dev/null || pids=(${pids:#$p}); done; done
	one $j & pids+=($!)
done; wait
