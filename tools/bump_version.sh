#!/bin/sh
# Stamp the game with version YYYY.M.D.N, where N restarts at 1 each day.
# With no argument the next N comes from game/project.godot config/version; CI passes the release version instead.
# Apple allows at most three integers per field, so iOS gets YYYY.M.D plus build YYMMDDNN, which caps at 99 builds a day.
set -eu
cd "$(dirname "$0")/.."
if [ $# -gt 0 ]; then
    full=$1
else
    today=$(date +%Y.%-m.%-d)
    last=$(sed -n 's/^config\/version="\(.*\)"/\1/p' game/project.godot)
    n=1
    [ "${last%.*}" = "$today" ] && n=$((${last##*.} + 1))
    full="$today.$n"
fi
echo "$full" | grep -Eq '^20[0-9]{2}\.([1-9]|1[0-2])\.([1-9]|[12][0-9]|3[01])\.([1-9]|[1-9][0-9])$' || { echo "bad version: $full" >&2; exit 1; }
IFS=. read -r y m d n <<EOF
$full
EOF
today="$y.$m.$d" code=$(printf '%02d%02d%02d%02d' $((y - 2000)) "$m" "$d" "$n")
export today n full code
perl -pi -e 's/^config\/version=.*/config\/version="$ENV{full}"/' game/project.godot
perl -pi -e '
  s/^application\/short_version=.*/application\/short_version="$ENV{today}"/;
  s/^application\/version=.*/application\/version="$ENV{code}"/;
' game/export_presets.cfg
echo "$full"
