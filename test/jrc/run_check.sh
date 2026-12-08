#!/bin/bash
# Usage: test/jrc/run_check.sh /path/to/swatplus-exe   (run from the repo root)
set -u
EXE="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
ROOT="$(cd "$(dirname "$0")" && pwd)"
WORK="${WORK:-$(mktemp -d)}"
status=0
for s in gibbs_CT shorter_NT_A; do
  rm -rf "$WORK/$s"; mkdir -p "$WORK/$s"
  rsync -a --exclude expected "$ROOT/$s/" "$WORK/$s/"
  (cd "$WORK/$s" && "$EXE" > run.log 2>&1) || { echo "$s: run failed"; tail -5 "$WORK/$s/run.log"; status=1; continue; }
  for f in "$ROOT/$s/expected/"*; do
    b=$(basename "$f")
    if cmp -s "$f" <(tail -n +2 "$WORK/$s/$b"); then echo "$s $b: identical"
    else python3 "$ROOT/numdiff.py" "$f" <(tail -n +2 "$WORK/$s/$b") "$s $b" || status=1; fi
  done
done
echo "outputs in $WORK"; exit $status
