#!/bin/bash
# extrait chaque page en deux colonnes (gauche puis droite) -> $2
f=$1; out=$2; n=$(pdfinfo "$f" | awk '/Pages/{print $2}')
: > "$out"
for p in $(seq 1 $n); do
  pdftotext -q -f $p -l $p -x 0 -y 0 -W 297 -H 783 "$f" - >> "$out"
  pdftotext -q -f $p -l $p -x 297 -y 0 -W 297 -H 783 "$f" - >> "$out"
  echo "=== PAGE $p ===" >> "$out"
done
