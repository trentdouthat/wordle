#!/bin/bash
for n in {a..z}{a..z}; do
  pcount=$(grep -c $n words.txt)
  echo $pcount $n
done
