#!/bin/bash
# §25 817 landing 2: emit the band's declaration for ga-1503010406 2039.
#
# ⚠ THE SHAPE IS `emit_settlement_gate.sh`'s, COPIED AND NOT SHARED, and the
# reason is not laziness. NOTHING RUNS THAT SCRIPT -- not tools/verify.sh, not the
# suite; its only references are a comment in run_headless.gd and
# measure_two_grounds.sh. So refactoring it to share a guard would be an
# unguarded change to the producer of a file the reference VENDORS AND PINS, and
# no gate would say if it broke. Its own guard comment is the second reason: "A
# guard wider than its reason refuses correct work" -- a shared guard has to take
# its file list as an argument, which is the first reason again.
#
# ⚠ THE COMMIT IS MEASURED HERE AND NOT TYPED, as there: `measured_at_commit`
# means where the measurement was TAKEN, so it is read with
# `git rev-parse --short HEAD`. §23.1104 -- that notion and a vendoring pin's own
# `commit`, where the BYTES came to rest, are different, and conflating them once
# put a wrong sha in a pin that propagated consistently and passed its own
# internal-consistency test.
#
# ⚠ NO PIPE, SO `$?` IS THE GODOT RUN'S AND NOTHING ELSE'S, and `exit "$rc"` at
# the end. The settlement emitter's comment lists FIVE ways this lane has lost an
# exit code -- a subshell's `echo`, a trailing `date`, an empty `${PIPESTATUS[0]}`
# under zsh, a `tail`'s through a pipe, and `PIPESTATUS[1]` reading grep. MY OWN
# GATE LAUNCHER IN THIS WINDOW WAS A SIXTH, the same shape as the first: `wait`
# captured into a variable and then a trailing `echo` becoming the status. The
# discipline is copied because I supplied the counter-example, not because the
# comment was persuasive.
set -u
# ⚠ THE REPO ROOT FROM THIS SCRIPT'S OWN LOCATION, never written absolutely. An
# absolute path here once named the owner's home directory in a public
# repository. Not `git rev-parse --show-toplevel`: that adds a git dependency to
# a script that needs none and fails inside a plain export of the tree.
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" || exit 99
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
LOG="${1:-/tmp/emit_band_2039.log}"

# ⚠ SCOPED TO WHAT THIS RUN ACTUALLY READS. `measured_at_commit` must name the
# bytes that PRODUCED the measurement: this emitter, the classes under src/ and
# the artefacts under assets/. It must NOT cover tests/ or verify.sh, which do
# not execute during an emit -- a guard wider than its reason refuses correct
# work, and the settlement emitter's first cut listed tools/ and tests/
# wholesale and would have refused an emit over an uncommitted test while the
# sha it protected was already honest.
dirty=$(git status --porcelain -- src assets \
        tools/emit_band_2039.gd tools/emit_band_2039.sh)
if [ -n "$dirty" ]; then
  echo "REFUSED: the emitter, src/ or assets/ is dirty, so measured_at_commit"
  echo "would name bytes that are not the ones that ran:"
  echo "$dirty"
  exit 4
fi

SHA=$(git rev-parse --short HEAD)
echo "=== EMIT START $(date '+%H:%M:%S %Z') -- measured_at_commit $SHA ==="
"$GODOT" --headless --script res://tools/emit_band_2039.gd -- "$SHA" > "$LOG" 2>&1
rc=$?
cat "$LOG"
echo "=== EMIT END $(date '+%H:%M:%S %Z')  GODOT-EXIT=$rc ==="
exit "$rc"
