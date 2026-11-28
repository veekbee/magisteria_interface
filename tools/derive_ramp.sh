#!/bin/bash
# GA-4 item 3e's MEASURED RAMP: the whole-city derivation, year by year, timed,
# with a hard stop.
#
# ⚠ THE FIRST RUN IS UNMEASURED (the dispatch says so), so this does not run the
# whole city and hope. It runs the years in increasing size -- 1890, 1940, 1990,
# 2039, each about six times the last -- and PROJECTS the next from the measured
# last. If the projection exceeds the budget it stops and reports the
# measurement, because a measured partial beats an unmeasured whole and the
# machine is shared with the sim and humans lanes.
#
# ⚠ AND THE EXIT CODE IS THE GODOT RUN'S, NOT A LATER COMMAND'S. This lane has
# now been bitten four ways by a launcher reporting the wrong status: a subshell
# reporting an `echo`'s, a trailing `date`'s, an empty `${PIPESTATUS[0]}` under
# zsh (where it is `$pipestatus` and 1-indexed), and a `tail`'s through a pipe.
# So the run is NOT PIPED AT ALL -- output to a log, status captured on the very
# next line, log printed afterwards. That removes the whole class rather than
# spelling one member of it correctly.
#
# ⚠ AND THE FIFTH SHAPE WAS CAUGHT HERE, IN THIS FILE, BEFORE IT RAN. The first
# draft used `${pipestatus[1]:-${PIPESTATUS[1]:-0}}` to cover both shells. In
# bash `pipestatus` is unset and `PIPESTATUS` is ZERO-INDEXED, so `[1]` read the
# status of the `grep` at the end of the pipe, not the Godot run: a control that
# exits 7 reported 1, and a control that exits 0 ALSO reported 1, because
# `grep -v` with nothing to print exits 1. Both readings were wrong and the
# failing one looked right. It was caught only because the check used a command
# that GENUINELY FAILS -- the first attempt used `/bin/false`, which does not
# exist on this machine, so it proved nothing while appearing to.
set -u
# ⚠ THE REPO ROOT IS DERIVED FROM THIS SCRIPT'S OWN LOCATION, never written
# absolutely. An absolute path here named the owner's home directory in a
# public repository. Not `git rev-parse --show-toplevel`: that would add a
# git dependency to a script that needs none, and would fail inside a plain
# export of the tree.
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" || exit 99
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
BUDGET_S="${BUDGET_S:-1800}"          # 30 minutes, the manager's budget
YEARS="${YEARS:-1890 1940 1990 2039}"
LOG="${LOG:-/tmp/derive_ramp}"

# The derived-tile counts this lane derived BEFORE the run, from its own
# verified fold, summed over the three cities. They are the projection's basis
# and they are THIS LANE'S OWN NUMBERS -- the reference's are not read until the
# comparison, so the projection is honest about whose arithmetic it uses.
# ⚠ A FUNCTION AND NOT AN ASSOCIATIVE ARRAY. The first draft used `declare -A`,
# which THIS MACHINE'S bash (3.2) does not have: it printed
# `declare: -A: invalid option` on every run and PRODUCED THE RIGHT ANSWERS
# ANYWAY, because `EXPECT[1890]=291` on a failed -A makes an INDEXED array and
# the keys here are numeric, so index 1890 held 291 and every projection was
# correct. An error message ignored because the output looked right -- the same
# family as a control that cannot fire. A `case` needs no array at all.
expect_tiles() {
  case "$1" in
    1890) echo 291 ;;
    1940) echo 3251 ;;
    1990) echo 20168 ;;
    2039) echo 33775 ;;
    *)    echo 0 ;;
  esac
}

echo "=== DERIVE RAMP START $(date '+%H:%M:%S %Z') -- budget ${BUDGET_S}s per year ==="
prev_year=""
prev_s=""
for y in $YEARS; do
  if [ -n "$prev_s" ] && [ -n "$prev_year" ]; then
    # PROJECT THIS YEAR FROM THE LAST MEASURED ONE, by derived-tile ratio.
    a=$(expect_tiles "$prev_year"); b=$(expect_tiles "$y")
    proj=$(awk -v p="$prev_s" -v a="$a" -v b="$b" \
           'BEGIN { if (a > 0) printf "%.0f", p * b / a; else print 0 }')
    echo "-- projection for $y: ${proj}s (from ${prev_year}'s ${prev_s}s, $a -> $b tiles)"
    if [ "$proj" -gt "$BUDGET_S" ]; then
      echo "=== HARD STOP before $y: projected ${proj}s exceeds the ${BUDGET_S}s budget."
      echo "    Reporting the measurement rather than spending the machine. The years run"
      echo "    so far are the result; $y is affordable only with a faster derivation or a"
      echo "    bigger budget, and that is the manager's call and not this script's."
      break
    fi
  fi
  echo "-- YEAR $y START $(date '+%H:%M:%S')"
  t0=$(date +%s)
  # NO PIPE, SO `$?` IS THE GODOT RUN'S AND NOTHING ELSE'S. Output goes to a log
  # and is printed afterwards; the status is captured on the very next line.
  "$GODOT" --headless --script res://tools/derive_city.gd -- "$y" > "$LOG.$y" 2>&1
  rc=$?
  grep -v '^$' "$LOG.$y" || true
  t1=$(date +%s)
  secs=$((t1 - t0))
  echo "-- YEAR $y END $(date '+%H:%M:%S')  ELAPSED=${secs}s  GODOT-EXIT=$rc"
  if [ "$rc" -ne 0 ]; then
    echo "=== RAMP STOPPED: year $y exited $rc. Nothing further runs."
    exit "$rc"
  fi
  prev_year="$y"
  prev_s="$secs"
done
echo "=== DERIVE RAMP END $(date '+%H:%M:%S %Z') ==="
