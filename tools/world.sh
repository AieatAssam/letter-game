#!/bin/zsh
# world.sh name : cut every sheet of one world into game/assets/name
cd ${0:A:h}/..; w=$1; o=game/assets/$w; mkdir -p $o
c() { tools/py.sh tools/cut.py art/raw/$1_$2.png $o ${@:3} | grep WARN; }
tools/chars.sh $w | grep WARN; tools/py.sh tools/extras.py $w | grep -E "extras"
c $w trees tree_a tree_b tree_c; c $w cliffs cliff_a cliff_b; c $w plants p1 p2 p3 p4 p5 p6 p7 p8 p9; c $w hills hill_a hill_b hill_c
c $w waves wave_a wave_b wave_c wave_d; c $w obstacles ob_low_a ob_low_b ob_ball ob_tall ob_hang ob_over; c $w creatures cr_0 cr_1 cr_2 cr_3; c $w boss boss
tools/py.sh tools/tile.py art/raw/${w}_path.png $o/path.png 1024 .8; tools/py.sh tools/tile.py art/raw/${w}_side.png $o/side.png 1024 .8
cp art/raw/${w}_backdrop.png $o/backdrop.png; cp art/raw/${w}_arena.png $o/arena.png
