#!/bin/zsh
cd ${0:A:h}/../game; godot --headless --path . -s ../tools/check.gd 2>&1 | grep -A1 -E "Parse Error|Compile Error" | grep -v -E "^--|not found: (Data|Save|Snd|Words)|Identifier (not found|\"(Data|Save|Snd|Words))" | head -${1:-30}
