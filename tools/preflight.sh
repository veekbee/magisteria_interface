#!/bin/bash
# Every cheap pre-flight, each gated on ITS OWN PROCESS EXIT.
#
# Usage:  bash tools/preflight.sh && git commit ...
#         bash tools/preflight.sh --selftest
#
# ⚠⚠ THIS EXISTS BECAUSE A WRITTEN-DOWN RULE FAILED TWICE IN ONE WINDOW. Both
# times I ran a check and then committed on a NEW LINE, so the commit did not
# depend on the check's exit. `e1ad30c` shipped a `%.3e` the format checker had
# already caught, and `501ec2f` fixed it with the commands chained on `&&` and
# the lesson spelled out; then `0cd2e06` shipped a parse error compile_check had
# just reported, and `39dd1dd` fixed that. Written down both times, and it still
# failed the second time. A rule that must be RECALLED at the moment of use will
# sometimes fail, so the remedy is a form that makes the wrong one impossible
# rather than a note saying not to use it.
#
# ⚠ AND IT READS EACH PROCESS'S EXIT, NOT ITS NARRATION. The first repair gated on
# `compile_check | grep -qF "all N scripts load"`, which is GREP's exit and is
# only right while that sentinel prints on success alone — if compile_check ever
# printed it on a partial failure the gate would go blind. compile_check's own
# exit was measured instead of assumed: 0 with every script loading, 1 with one
# broken.
#
# ⚠ THE REPO ROOT COMES FROM THIS SCRIPT'S OWN LOCATION, never written
# absolutely. The scratchpad draft of this file hardcoded a path under the
# owner's home directory, which is exactly what must never reach a public
# repository — `emit_settlement_gate.sh` carries the same warning because an
# absolute path there once did.
set -u
cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" || exit 99
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
# ⚠⚠ ONE LOG PER CHECK, AND THE DIRECTORY SURVIVES A FAILURE. This was a single
# shared file that every check overwrote, with `trap rm EXIT` on top -- so the
# only diagnosis that ever reached the operator was the ONE `last line:` below,
# for every failure including the last, because the trap deleted the file before
# anyone could read it. The script does not stop at the first failure, so check
# N+1 destroyed check N's output as well. A pre-flight whose whole purpose is to
# be read at the moment of committing cannot also be the thing that throws the
# reason away: re-running the underlying tool by hand was the only way to see
# what it had said.
LOGDIR="$(mktemp -d -t preflight)"
# A pre-flight that cannot write its logs must not silently run without them:
# with LOGDIR empty, every `>"$log"` would aim at /NN-slug.log and each check
# would fail for a reason that has nothing to do with what it checks.
[ -n "$LOGDIR" ] && [ -d "$LOGDIR" ] || {
  printf 'PRE-FLIGHT FAILED: could not create a log directory.\n'; exit 98; }
# ⚠ KEPT ONLY ON FAILURE, so a clean run leaves nothing behind. `PREFLIGHT_KEEP=0`
# forces removal and is what `--selftest` passes to its deliberately-failing
# child, which would otherwise litter a directory on every selftest.
_preflight_cleanup() {
  if [ "${fails:-0}" -ne 0 ] && [ "${PREFLIGHT_KEEP:-1}" = "1" ]; then
    printf '  the failing checks'"'"' full output is kept at %s\n' "$LOGDIR"
  else
    rm -rf "$LOGDIR"
  fi
}
trap _preflight_cleanup EXIT
fails=0
checks=0

skip() { # skip <label> <why>; NOT counted, because it checked nothing
  printf '  [skip] %s -- %s\n' "$1" "$2"
}

run() {   # run <label> <command...>
  local label="$1"; shift
  checks=$((checks + 1))
  # The index keeps the files in run order; the slug makes them identifiable
  # without opening them. Both are derived from what ran, never passed in.
  local slug log
  slug=$(printf '%s' "$label" | tr -cs 'a-zA-Z0-9' '-' | cut -c1-40)
  log="$LOGDIR/$(printf '%02d' "$checks")-${slug}.log"
  "$@" >"$log" 2>&1
  local rc=$?
  if [ "$rc" -eq 0 ]; then
    printf '  [ok %d] %s\n' "$rc" "$label"
  else
    printf '  [FAIL %d] %s -- last line: %s\n' "$rc" "$label" "$(tail -1 "$log")"
    printf '           full output: %s\n' "$log"
    fails=$((fails + 1))
  fi
}

# ⚠ THE SELFTEST IS THE CONTROL, AND IT SHIPS WITH THE TOOL rather than being a
# thing someone ran once. It points `GODOT` at a path that cannot exist, so the
# compile check must fail and this script must exit NON-ZERO. A pre-flight that
# cannot fail is the defect it was written to prevent, one level up.
if [ "${1:-}" = "--selftest" ]; then
  out=$(GODOT=/nonexistent/godot-does-not-exist PREFLIGHT_KEEP=0 \
        bash "${BASH_SOURCE[0]}" 2>&1)
  rc=$?
  if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -qF "PRE-FLIGHT FAILED"; then
    echo "preflight --selftest: ok -- an unusable GODOT makes this script exit $rc"
    exit 0
  fi
  echo "preflight --selftest: FAILED -- with an unusable GODOT it exited $rc and said:"
  printf '%s\n' "$out"
  exit 1
fi

run "format specifiers" python3 -I tools/check_format_specifiers.py
run "compile (all scripts load, control caught)" \
    "$GODOT" --headless --script res://tools/compile_check.gd
run "contract" python3 -I tools/check_contract.py
run "recut digests" python3 -I tools/recut_forbidden.py

# ⚠ THESE TWO RAN ONLY IN THE GATE, WHICH IS THE WHOLE DEFECT THIS SCRIPT EXISTS
# TO PREVENT, ONE LEVEL UP. `tools/verify.sh` has run both for months (its
# `--selftest` and `--check` pairs); this script ran neither, so a staled
# declaration or a provenance declaration pointing at nothing was caught only
# by a ~12m20s suite -- a cost high enough that the check effectively did not
# exist at the moment of committing, which is the moment it is for. Both cost
# well under a second. MEASURED: they do not duplicate the four above, which
# read format specifiers, script loading, the artefact contract and the leak
# digests, and none of which reads a declaration.
run "declared sources" python3 -I tools/check_declared_sources.py --check
run "provenance" python3 -I tools/check_provenance.py --check

# THE STAGED BYTES AGAINST THE PINNED DIGESTS -- the same comparison a fetch
# makes, which until now only a ~12m20s gate showed. Under a second, so it can
# run at the moment of committing.
#
# ⚠ IT RUNS ONLY WHERE A HOST IS CONFIGURED, AND THE SKIP IS LOUD. A clone with
# no `MAGISTERIA_ARTEFACT_HOST` is a valid state and must still be able to
# commit, but a silent skip is the absence-read-as-a-pass shape this tree keeps
# meeting -- so it prints what it did not check, and it is NOT counted among
# the checks, because it checked nothing.
if [ -n "${MAGISTERIA_ARTEFACT_HOST:-}" ]; then
  run "staged bytes vs pinned digests" \
      python3 -I tools/fetch_artefacts.py --verify-hosts --quiet
else
  skip "staged bytes vs pinned digests" \
       "MAGISTERIA_ARTEFACT_HOST is unset, so no staged byte was compared"
fi

if [ "$fails" -ne 0 ]; then
  echo "PRE-FLIGHT FAILED: $fails check(s). Nothing should be committed."
  exit 1
fi
echo "PRE-FLIGHT CLEAN: $checks checks, each gated on its own process exit."
