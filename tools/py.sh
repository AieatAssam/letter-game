#!/bin/zsh
# Python 3 with numpy, scipy and Pillow: set PYTHON, or put its path in .python
exec ${PYTHON:-$(cat ${0:A:h}/../.python 2>/dev/null || echo python3)} -B "$@"
