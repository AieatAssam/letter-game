#!/bin/zsh
# batch.sh file : each line  name|prompt|ref,ref   ; runs 5 at a time, skips finished
cd ${0:A:h}/..
KEY="Flat solid pure magenta #FF00FF background (nothing in the subject is magenta or hot pink), no cast shadows on the background, generous empty gaps between separate items so none touch, every item complete and uncropped, no text, no labels, no border."
while IFS='|' read -r n p r; do
  [[ -z $n || $n == \#* || -f art/raw/$n.png ]] && continue
  while (( $(jobs -r | wc -l) >= 5 )); do sleep 1; done
  tools/gen.sh $n "${p//@KEY/$KEY}" ${(s:,:)r} &
done < $1
wait; echo batch done
