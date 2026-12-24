#!/bin/zsh
# usage: gen.sh out_name "prompt" ref1 [ref2...]   -> art/raw/out_name.png  (Codex CLI image generation)
cd ${0:A:h}/..
out="art/raw/$1.png"; p="$2"; shift 2
args=(); for r in "$@"; do args+=(-i "$r"); done
print -r -- "Use your built-in image generation tool to make exactly ONE picture. Attached pictures (if any) are style and character references. Do not draw with code and do not post-process.
$p
Save the resulting PNG as $out (copy it from wherever the tool puts it). Reply with only the path and pixel size." | codex exec --skip-git-repo-check -C "$PWD" "${args[@]}" - > "art/raw/.${out:t}.log" 2>&1
[[ -f $out ]] && sips -g pixelWidth -g pixelHeight $out | tail -2 || { echo "FAILED $out"; tail -8 "art/raw/.${out:t}.log"; }
