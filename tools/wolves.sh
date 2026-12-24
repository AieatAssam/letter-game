#!/bin/zsh
# wolves.sh out.jpg [world] : the three wolves running and ducking, side by side
a=(); for w in 0 1 2; do for d in "" "--duck"; do a+=("w$w$d|900x900|--go=run --world=${2:-paper} --unlocked=4 --wolf=$w $d --from=60"); done; done
W=440 $(dirname $0)/shots.sh $1 3 $a
