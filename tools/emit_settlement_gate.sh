#!/bin/bash
# GA-4 item 5: emit the client's settlement-gate declaration.
#
# ⚠ THE COMMIT IS MEASURED HERE AND NOT TYPED. `measured_at_commit` means where
# the measurement was taken, so it is read from the working tree with
# `git rev-parse --short HEAD`. §23.1104: this field and a vendoring pin's own
# `commit` -- where the BYTES came to rest -- are two different notions, and
# conflating them once put a wrong sha in a pin that then propagated
# consistently and passed the internal-consistency test.
#
# ⚠ AND IT REFUSES ON A DIRTY TREE, because a measurement labelled with a commit
# it was not taken at is the same defect in a new coat: the sha would name bytes
# that are not the ones that ran.
#
# ⚠ NO PIPE, SO `$?` IS THE GODOT RUN'S AND NOTHING ELSE'S. This lane has lost
# an exit code five ways -- a subshell's `echo`, a trailing `date`, an empty
# `${PIPESTATUS[0]}` under zsh (there it is `$pipestatus`, 1-indexed), a `tail`'s
# through a pipe, and `PIPESTATUS[1]` reading grep instead of the run.
set -u
# ⚠ THE REPO ROOT IS DERIVED FROM THIS SCRIPT'S OWN LOCATION, never written
# absolutely. An absolute path here named the owner's home directory in a
# public repository. Not `git rev-parse --show-toplevel`: that would add a
# git dependency to a script that needs none, and would fail inside a plain
# export of the tree.
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" || exit 99
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
LOG="${1:-/tmp/emit_settlement_gate.log}"

# ⚠ SCOPED TO WHAT THIS RUN ACTUALLY READS, and the scope is the whole point.
# `measured_at_commit` must name the bytes that PRODUCED the measurement: the
# emitter, the classes under src/ and the artefacts under assets/. It must NOT
# cover tests/ or verify.sh, which do not execute during an emit -- a first cut
# of this check listed `tools` and `tests` wholesale and would have refused the
# emit over an uncommitted test, while the sha it was protecting was already
# honest. A guard wider than its reason refuses correct work.
dirty=$(git status --porcelain -- src assets \
        tools/emit_settlement_gate.gd tools/emit_settlement_gate.sh)
if [ -n "$dirty" ]; then
  echo "REFUSED: the emitter, src/ or assets/ is dirty, so measured_at_commit"
  echo "would name bytes that are not the ones that ran:"
  echo "$dirty"
  exit 4
fi

SHA=$(git rev-parse --short HEAD)
echo "=== EMIT START $(date '+%H:%M:%S %Z') -- measured_at_commit $SHA ==="
"$GODOT" --headless --script res://tools/emit_settlement_gate.gd -- "$SHA" > "$LOG" 2>&1
rc=$?
cat "$LOG"
echo "=== EMIT END $(date '+%H:%M:%S %Z')  GODOT-EXIT=$rc ==="
exit "$rc"
