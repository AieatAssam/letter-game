#!/bin/zsh
cd ${0:A:h}/../game; godot --headless --import . 2>&1 | grep -A2 -E "SCRIPT ERROR|SHADER ERROR|^ERROR" | head -${1:-24}
