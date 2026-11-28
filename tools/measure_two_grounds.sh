#!/usr/bin/env bash
# The two grounds, measured, for ONE declared year. Writes
# measurements/two_grounds_<year>.json.
#
#   bash tools/measure_two_grounds.sh 1890
#   bash tools/measure_two_grounds.sh 2039
#
# ⚠⚠ THIS WRAPPER EXISTS FOR `measured_at_commit` AND FOR NOTHING ELSE. The .gd
# published a `measured_at_utc` only, and a timestamp names no bytes -- while
# these figures were quoted in a design record. So the commit is MEASURED HERE
# from the working tree and passed in; the tool refuses if it is absent, because
# a provenance field a tool fills in for itself names whatever is checked out.
#
# ⚠ AND IT REFUSES A DIRTY TREE, in the scope this run actually READS: src/,
# assets/ and this pair of files. Not the whole tree -- a guard wider than its
# reason refuses correct work, which `emit_settlement_gate.sh`'s header records
# after a first cut of it would have blocked an emit over an uncommitted test
# while the sha it was protecting was already honest.
#
# ⚠ NO PIPE, SO `$?` IS THE GODOT RUN'S. This lane has lost an exit code six
# ways, the latest being `--check-only` exiting 0 while printing three parse
# errors. Under zsh `PIPESTATUS` is `$pipestatus` and 1-indexed; the safe form is
# no pipe at all.
set -u
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" || exit 99
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"

if [ "$#" -lt 1 ]; then
  echo "REFUSED: a year is required -- 1890 or 2039, the years this tool emits."
  exit 2
fi
YEAR="$1"

dirty=$(git status --porcelain -- src assets \
        tools/measure_two_grounds.gd tools/measure_two_grounds.sh)
if [ -n "$dirty" ]; then
  echo "REFUSED: src/, assets/ or this tool is dirty, so measured_at_commit would"
  echo "name bytes that are not the ones that ran:"
  echo "$dirty"
  exit 4
fi

SHA=$(git rev-parse --short HEAD)
echo "=== TWO-GROUNDS START $(date '+%H:%M:%S %Z') -- year $YEAR, measured_at_commit $SHA ==="
"$GODOT" --headless --path . --script res://tools/measure_two_grounds.gd -- "$YEAR" "$SHA"
rc=$?
echo "=== TWO-GROUNDS END   $(date '+%H:%M:%S %Z')  GODOT-EXIT=$rc ==="
exit "$rc"
