#!/bin/zsh
# chars.sh world : cut character sheets
cd ${0:A:h}/..; w=$1
tools/py.sh tools/cut.py art/raw/hero_parts_$w.png game/assets/$w/hero head torso satchel uarm_l farm_l uarm_r farm_r cape thigh_l thigh_r shin_l shin_r sole
tools/py.sh tools/cut.py art/raw/wolf_parts_$w.png game/assets/$w/wolf head body tail hup_l hlo_l hup_r hlo_r fleg_l fleg_r pad scarf ribbon
