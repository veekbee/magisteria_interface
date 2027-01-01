#!/usr/bin/env bash
# THE gate. CI runs this file rather than a copy of its steps.
#
# WHY THIS EXISTS. A local check that greps a test runner's output for "OK"
# passes while the engine reports SCRIPT ERROR and exits non-zero -- which is
# how a runtime error reached CI green-locally. CI greps the log AND reads the
# exit code; anything less than both is a weaker gate than the one that
# matters, so this file is the only local invocation worth trusting.
#
# IT USED TO SAY "run exactly what CI runs" AND THAT STOPPED BEING TRUE. CI
# had four steps and this had six: the transport selftest, the tracked-tile
# guard and the compile check existed only here, so three of the gate's own
# checks never ran on a push. A sentence claiming two things are the same is
# not a mechanism for keeping them the same, so `.github/workflows/checks.yml`
# now invokes this script and there is one definition of the gate.
#
# AND IT COULD NOT FAIL. The last line was `[ "$fail" -eq 0 ] && echo ALL
# GREEN || echo FAILED`, whose exit status is the status of whichever `echo`
# ran -- always zero. So this printed FAILED and returned success, and anything
# wiring it into CI or a hook would have got a gate that always passes. It
# ends on `exit "$fail"` now, and the negative control is that CI's own red
# build is what found it.
set -uo pipefail
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
cd "$(dirname "$0")/.."
fail=0

# ⚠⚠ THE HEADER: WHAT TREE THIS RUN IS ABOUT, BECAUSE THE LOG COULD NOT SAY.
#
# MEASURED, AND IT IS WHY THIS EXISTS: gate13's log and gate14's are
# BYTE-IDENTICAL -- 90,779 bytes, one sha256, zero differing lines -- across two
# different commits and two different contract versions. This log carried no
# timestamp, no commit, no version and no digest, so it could not name its own
# subject, and the only thing tying a kept log to a tree was a hand-written
# `.meta` beside it. A digest asserts self-consistency and never provenance;
# an evidence file that is identical for two different trees is that same gap
# one level out.
#
# ⚠ EVERY FIGURE IS READ HERE, AT RUN TIME, AND NONE IS PASSED IN. A header
# whose values arrive as arguments records what the caller believed, which is
# the defect it would exist to fix.
#
# ⚠⚠ IT GATES NOTHING AND HAS NO CONTROL, DELIBERATELY. `fail` is untouched
# below. A control proves that a guard DISCRIMINATES, and there is nothing here
# to discriminate: a wrong figure shows up as a figure that does not match the
# tree, which is visible to the reader rather than absorbed. Adding a selftest
# would assert that `git rev-parse` works.
#
# ⚠ "massing PIN file" IS THE ARTEFACT PIN AND NOT THE CHECK-COUNT PIN. A kept
# log's `.meta` already carries a "pin sha", and that one is
# `tests/check_counts.json`. Two different files, both called a pin in this
# tree, so each is named by its file here rather than by the word alone.
#
# ⚠ AND IT NAMES NO HOST AND NO PATH OUTSIDE THIS REPO. The host variable is
# not even mentioned: a gate log is grepped for that name to prove a run was not
# host-starved, and a header that printed it would make every green log answer
# that grep. The same reason keeps `-- ` off these lines: it is the failure
# prefix the log is counted on.
echo "== this run =="
if git rev-parse --git-dir >/dev/null 2>&1; then
  echo "  tip:              $(git rev-parse HEAD)"
  if [ -z "$(git status --porcelain)" ]; then
    echo "  working tree:     clean"
  else
    echo "  working tree:     DIRTY, so the tip above does not describe what ran"
  fi
else
  echo "  tip:              not a git checkout, so no commit can be named"
  echo "  working tree:     unknown"
fi
echo "  massing PIN file: $(python3 - <<'PIN_SHA'
import hashlib, pathlib
p = pathlib.Path("assets/dressing_massing/PIN")
print(hashlib.sha256(p.read_bytes()).hexdigest() if p.is_file() else "absent")
PIN_SHA
)"
echo "  contract:         $(python3 - <<'CONTRACT_V'
import json, pathlib
p = pathlib.Path("assets/dressing_massing/massing_contract.json")
if not p.is_file():
    print("absent -- a clone may lack a fetched artefact and a gate may not")
else:
    try:
        print("version %s" % json.loads(p.read_text())["version"])
    except Exception as e:
        print("unreadable (%s)" % type(e).__name__)
CONTRACT_V
)"

# ⚠⚠ PRE-FLIGHT: REFUSE AT SECOND ZERO FOR WHAT IS KNOWABLE AT SECOND ZERO.
#
# The transport step below makes twenty `fetch_artefacts.py --require` calls,
# every one of which refuses when `MAGISTERIA_ARTEFACT_HOST` is unset. They are
# cheap and they are early, but the suite runs LAST and nothing stops it, so an
# unset variable is discovered in the first minute and then paid for with a full
# suite pass before `FAILED` is printed. MEASURED: one gate cost 620 s to report
# a variable that was already unset when it started.
#
# ⚠ AND THE REASON THIS IS A REFUSAL RATHER THAN A NOTE WRITTEN DOWN SOMEWHERE.
# The recurrence is the author's: a shell does not carry an export between tool
# calls, and that was recorded -- with this exact fix, and with the words "it
# will recur" -- before it recurred. A hazard in a document only works if the
# document is read at the moment of the action. A refusal IS that reading.
#
# ⚠⚠ ITS CONTROL TESTS THE FUNCTION'S ARGUMENT AND NEVER THE LIVE VARIABLE.
# A control that read the real value would prove nothing on a run where the real
# value happens to be set -- which is every run this guard is not needed on, so
# the control would pass exactly when it was useless. Both directions are
# asserted, because "refuses an empty host" alone would be satisfied by a
# function that refuses everything.
host_is_set() {
  [ -n "${1:-}" ]
}
if host_is_set "" || ! host_is_set "file:///control"; then
  echo "-- the host pre-flight does not discriminate, so its verdict below means nothing"
  fail=1
else
  echo "  host pre-flight selftest: an empty host is refused and a set one is not"
fi
if ! host_is_set "${MAGISTERIA_ARTEFACT_HOST:-}"; then
  echo "REFUSED before any step: MAGISTERIA_ARTEFACT_HOST is unset."
  echo "  Every pin's \`host_base\` reads it, so all twenty --require calls below would"
  echo "  refuse and this gate would spend a full suite pass to tell you so."
  echo "  Set it to the base your artefact host serves from, WITH NO TRAILING SLASH"
  echo "  (a local host is a \`file://\` URL), in the SAME command as this script --"
  echo "  a shell does not carry an export between invocations:"
  echo "    export MAGISTERIA_ARTEFACT_HOST=<base> && bash tools/verify.sh"
  echo "  It is an environment value and belongs in no committed file."
  exit 2
fi

echo "== contract pin =="
# THE SELFTEST FIRST, because the comparison it guards agrees on every artefact
# in the tree: a green content-digest check and one that cannot fire print the
# same line.
python3 tools/check_contract.py --selftest || fail=1
python3 tools/check_contract.py || fail=1

echo "== the explorer's file path (G-8) =="
# THE PYTHON HALF IS GATED, NOT MERELY PRESENT. `rewrite_pins.py` exists because
# no value may reach a Godot float parse: at EPSG:5070 magnitudes a coordinate
# parses one ulp low in all three of this engine's text-to-double paths. Its
# selftest witnesses the coordinate the engine gets WRONG, with the one it gets
# right as the control -- a selftest on the control alone would pass while the
# case was displaced.
python3 tools/rewrite_pins.py --selftest || fail=1

echo "== transport (decision 948/972) =="
python3 tools/fetch_artefacts.py --selftest || fail=1
# AND THEN ACTUALLY FETCH, which is the step whose absence made CI red for
# thirty commits. `fce9bd8` moved the 28 MB fixture binary out of the tree and
# onto a release asset; nothing taught either gate to bring it back, so every
# run since has been decoding an artefact that was not there. 38 failing
# checks, all of them one missing file.
#
# A no-op when the bytes are present, and it is `--require`d for the fixture
# alone. The tile pyramid is genuinely optional -- 141 MB of near-field
# detail, hosted locally, and the checks that need it skip and say so. The
# fixture binary is not optional in the same way: it is the artefact this
# client exists to display, and 1,526 of the suite's checks read it. A gate
# that let those skip would go green having run half of itself.
python3 tools/fetch_artefacts.py --quiet --require assets/fixture/PIN || fail=1
# GA-4 ITEM 5: THE PUBLISHED SETTLEMENT GATE MUST BE PRESENT IN A GATE.
# `measurements/settlement_gate.json` is COMMITTED, not fetched, so there is no
# PIN to --require. Its test SKIPS AND SAYS SO when it is absent, which is right
# for a clone and useless here: the gate would go green having checked the
# reference's own walk input against nothing. Refused by name instead.
if [ ! -f measurements/settlement_gate.json ]; then
  echo "-- measurements/settlement_gate.json is absent, and it is the file the"
  echo "   reference vendors and pins (decision 2170). Its test skips without it,"
  echo "   so a gate that allowed the skip would prove nothing about item 5."
  fail=1
fi
# `measurements/band_ga-1503010406_2039.json` IS THE SAME SHAPE OF PROBLEM. That
# city-year costs 502 s to build against the other three together in about 10, so
# it is DECLARED once and read. Its test skips and says so when the file is
# absent, which is right for a clone and useless here: the gate would go green
# having checked the largest city-year's band against nothing. Refused by name,
# which is the half that stops the skip reading as a pass.
if [ ! -f measurements/band_ga-1503010406_2039.json ]; then
  echo "-- measurements/band_ga-1503010406_2039.json is absent. The band at that"
  echo "   city-year is declared rather than built because it costs 502 s, and its"
  echo "   test SKIPS without it -- so a gate that allowed the skip would prove"
  echo "   nothing about the largest city-year, condition 2's seam field included."
  fail=1
fi
# THE DRESSING IS REQUIRED TOO, and for the fixture's reason rather than the
# pyramid's. G-9's identity check is the whole of window 1: if the bytes are
# absent it SKIPS AND SAYS SO, which is correct behaviour for a clone and
# useless in a gate -- the gate would go green having never recomputed a
# digest. 7.6 MB off a local host, so requiring it costs a fraction of a second.
python3 tools/fetch_artefacts.py --quiet --require assets/dressing/da6-compact/PIN || fail=1
# AND 730's REFERENCE, for the same reason: W2's comparison is the whole of that
# window, and if the reference is absent it SKIPS AND SAYS SO -- right for a
# clone, useless in a gate, which would then go green having compared nothing.
python3 tools/fetch_artefacts.py --quiet --require assets/dressing_renders/da6-compact/PIN \
  || fail=1
# AND THE PIN FILE, the third of the three artefacts. W3's binding test needs
# it; absent, that test skips and says so, which is right for a clone and
# useless in a gate.
python3 tools/fetch_artefacts.py --quiet --require assets/dressing_pins/PIN || fail=1
# GA-4's FIVE, ALL REQUIRED, AND THE RULE IS THE ONE THE THREE ABOVE ESTABLISH:
# a fetched artefact that is absent makes its tests SKIP AND SAY SO, which is
# right for a clone and useless in a gate. The manager's ruling for this window
# is that an absent artefact REFUSES rather than skips, and THIS IS WHERE THE
# REFUSAL LIVES -- in the gate, not in the test. A test that refused outright
# would turn every valid clone red, which is the precedent `da6-compact` set
# and the reason it is followed here rather than re-decided.
#
# THE CATALOGUE CONTRACT IS REQUIRED EVEN THOUGH IT IS 26 KB. Size is not the
# question: §25 backlog 765's digest binding is the whole of this window's
# first item, and absent bytes would let that test skip while the gate went
# green having bound nothing -- which is precisely the state 765 was left in.
python3 tools/fetch_artefacts.py --quiet --require assets/dressing/PIN || fail=1
python3 tools/fetch_artefacts.py --quiet --require assets/dressing/ga-1503010406/PIN || fail=1
# THE TOWN'S DRESSING, REQUIRED. Condition 3 derives over EVERY tile, so a settlement whose
# dressing is absent cannot be derived at all -- and the failure mode is the silent one: its
# tests would skip and the gate would go green having derived nothing for it.
python3 tools/fetch_artefacts.py --quiet --require assets/dressing/ga-1504000507/PIN || fail=1
# THE MASSING FOUR ARE REQUIRED BEFORE ANY TEST READS THEM, deliberately. No
# check in this window consults them: the slice is GA-4 item 3. Requiring them
# now is what proves the transport end to end for four pins written this
# window -- a wrong digest, a wrong host path or a missing staging step is
# caught here, where it costs a local copy, instead of at the top of item 3
# where it would look like a defect in the slice.
python3 tools/fetch_artefacts.py --quiet --require assets/dressing_massing/PIN || fail=1
python3 tools/fetch_artefacts.py --quiet --require assets/dressing_massing/ga-1503010406/PIN || fail=1
python3 tools/fetch_artefacts.py --quiet --require assets/dressing_massing/ga-1504000507/PIN || fail=1
python3 tools/fetch_artefacts.py --quiet --require assets/dressing_massing/da6-compact/PIN || fail=1
# 794's CENTRES, REQUIRED. The positions the slice's `gx`/`gy` are derived from
# live here, and without them item 3b's fold cannot place a tile at all -- its
# tests would skip and the gate would go green having derived nothing. The ga
# city's are required for that reason; the second city's because its check tiles
# are exercised too and a pin nobody fetches is a pin nobody checks.
python3 tools/fetch_artefacts.py --quiet --require assets/dressing_renders/ga-1503010406/PIN || fail=1
python3 tools/fetch_artefacts.py --quiet --require assets/dressing_renders/ga-1504000507/PIN || fail=1
# THE MASSING READOUTS, REQUIRED -- decision 2170's condition 3 is an EQUALITY
# against these, so a missing one must be a refusal and never a skip. A skipped
# comparison here is the worst shape this repo knows: the gate would go green
# having compared the client's whole-city derivation against NOTHING, and the
# condition that reads zero on both sides would read zero because nothing ran.
# All three are required even though only two cities' dressings are fetched: a
# pin nobody fetches is a pin nobody checks, which is the second city's reason
# at the centres above.
python3 tools/fetch_artefacts.py --quiet --require assets/dressing_readout/ga-1503010406/PIN || fail=1
python3 tools/fetch_artefacts.py --quiet --require assets/dressing_readout/ga-1504000507/PIN || fail=1
python3 tools/fetch_artefacts.py --quiet --require assets/dressing_readout/da6-compact/PIN || fail=1
# THE SETTLEMENT DEM CLIPS, REQUIRED. The surface is the interpolant OF these
# heights, so a missing clip is a surface derived from nothing -- and the
# failure mode is the silent one: the grade tests would skip and the gate would
# go green having sampled no ground at all.
python3 tools/fetch_artefacts.py --quiet --require assets/dressing_dem/city/PIN || fail=1
python3 tools/fetch_artefacts.py --quiet --require assets/dressing_dem/ga-1504000507/PIN || fail=1
# THE WAR'S AND THE AFTERMATH'S ROWS, REQUIRED. Both, and for the reason the DEM
# clips are: the failure mode is the silent one. `damage`, `damage_year`, `decay`
# and `occupied` were in `MassingFold.DERIVED_NOT_EXERCISED` for four months
# because NO ROW IN REACH COULD MOVE THEM, and the constancy test that guarded
# them passes most loudly when the rows are absent -- four fields, each constant,
# green. A gate that allowed these to be missing would re-create exactly the
# state the rows exist to end, and would report it as a pass.
python3 tools/fetch_artefacts.py --quiet --require assets/war/PIN || fail=1
python3 tools/fetch_artefacts.py --quiet --require assets/aftermath/PIN || fail=1
# THE BYTES MUST NOT BE COMMITTABLE BY ACCIDENT. 141 MB of tile pyramid and
# 437 MB of derived layers sit under assets/terrain/ once fetched, against a
# ~10 MB threshold. The .gitignore keeps them out; this is the check that the
# .gitignore still does, because a rule nobody verifies is a rule that survives
# exactly until someone adds a negation to it -- and the layers arrived by
# adding three negations to it.
#
# AND DA-6's DRESSING JOINS THEM UNDER A DIFFERENT RULE. Its four files are
# 7.6 MB in total and UNDER the threshold, so the size argument above does not
# reach them: they are fetched because decision 2129 answered decision 973's
# question that way (owner ruling 2130). Same guard, because the reason bytes
# must not be committable by accident does not depend on why they are fetched.
# AND THE CATALOGUE CONTRACT JOINS THEM AT `assets/dressing/` ITSELF, one level
# ABOVE the per-dressing directories, because ONE contract serves every dressing
# (§25 backlog 765, decision 2177 (c): fetched, verified against the digest in
# the manifest, and never committed -- a second copy has no digest binding it to
# a dressing and is the copy this suite would pass against). So the allow-list
# gains `dressing` with no sub-directory, which permits exactly the same three
# names there as everywhere else: the PIN, a README and a .gdignore. The control
# below is extended in the same breath, because widening an allow-list without
# widening its control is how a guard goes quiet.
# AND GA-4 ADDS A SECOND CITY AND A SECOND CONTRACT-PLUS-ORACLE FAMILY. The
# ground arc's dressing joins `da6-compact` under `dressing/`; and
# `dressing_massing/` repeats the shape `dressing/` already has -- the massing
# contract as ONE file at the directory itself (one contract serves every
# dressing), with the per-dressing check tiles in their own directories below
# it. So both branches gain an optional sub-directory alternation rather than a
# second pattern, and the three names are spelled out rather than globbed: a
# `[^/]+` there would permit any directory anyone created under those two
# parents, which is an allow-list that grows by itself.
# AND GA-4 ITEM 3e ADDS THE TOWN'S DRESSING AND A READOUT FAMILY, and BOTH
# halves of this guard had to move for it -- which is the whole lesson of the
# two paragraphs above, met in practice:
#
#   (a) `ga-1504000507` JOINS THE `dressing` ALTERNATION. Until 3e only the
#       town's CHECK TILES were in this tree, not its dressing, so its pin had
#       never existed. The guard reported `assets/dressing/ga-1504000507/PIN`
#       and `.gdignore` as fetched bytes tracked by git and FAILED THE GATE,
#       correctly: a tracked file inside a fetched directory is exactly what it
#       is for, and it does not know which ones I meant.
#
#   (b) ⚠⚠ `dressing_readout` WAS NOT IN THE `git ls-files` LIST AT ALL, so the
#       three readout pins were never scanned -- and neither would a data file
#       committed beside them have been. The pattern and the file list are two
#       separate things and I had updated NEITHER. A new fetched directory needs
#       THREE edits, not one: the .gitignore rule, this pattern, and this file
#       list. The .gitignore rule was the only one I wrote, and the guard that
#       exists to catch a .gitignore mistake was not looking at the directory.
#       That is a guard going quiet by omission rather than by widening.
# ⚠ GA-6/GA-7 ONCE ADDED TWO DIRECTORIES KEYED BY CHAIN, AND 2369 (e) TOOK THAT
# KEY BACK OUT. The rows now sit directly in `assets/war/` and
# `assets/aftermath/`, so these two branches name no id at all. The note that
# stood here argued the chain id had to be SPELLED OUT, because a `[^/]+` in its
# place would permit any directory anyone created under those parents -- an
# allow-list that grows by itself. That hazard is GONE RATHER THAN SOLVED: with
# no directory level left to key on, `war` and `aftermath` permit only a PIN, a
# README and a .gdignore sitting DIRECTLY in the parent, and nothing at any
# depth beneath it. These two branches got NARROWER, not wider. All four
# halves of this guard move together for them -- this pattern, the file list
# below, and BOTH control lists -- because the lesson recorded above is that the
# pattern and the file list are two separate things and a widening without a
# control is a guard gone quiet.
allow='^assets/(terrain/(tiles|layers)|dressing(/(da6-compact|ga-1503010406|ga-1504000507))?|dressing_massing(/(da6-compact|ga-1503010406|ga-1504000507))?|dressing_renders/(da6-compact|ga-1503010406|ga-1504000507)|dressing_readout/(da6-compact|ga-1503010406|ga-1504000507)|dressing_dem/(city|ga-1504000507)|war|aftermath|dressing_pins)/(PIN|README\.md|\.gdignore)$'
tracked=$(git ls-files assets/terrain/tiles assets/terrain/layers assets/dressing \
  assets/dressing_massing assets/dressing_renders assets/dressing_readout \
  assets/dressing_dem assets/war assets/aftermath assets/dressing_pins \
  | grep -vE "$allow" || true)
# A FILTER THAT CANNOT FIRE IS NOT A FILTER -- the lesson the engine-error awk
# below already learned. If the allow-list ever widens to swallow a data file,
# this guard goes silent and reports the swallowing as a pass, so the pattern is
# asserted against a path it MUST report and one it must NOT.
ctl_bad=$(printf 'assets/dressing/da6-compact/tiles.jsonl\nassets/dressing_renders/da6-compact/fold_1890.json\nassets/dressing_pins/pins.json\nassets/dressing/catalogue_contract.json\nassets/dressing/ga-1503010406/tiles.jsonl\nassets/dressing_massing/massing_contract.json\nassets/dressing_massing/ga-1503010406/massing_check.json\nassets/dressing_renders/ga-1503010406/centres.json\nassets/dressing/ga-1504000507/tiles.jsonl\nassets/dressing_readout/ga-1503010406/massing_readout.json\nassets/dressing_dem/city/dem_clip.npz\nassets/dressing_dem/city/z.f32\nassets/war/war.json\nassets/war/tiles.ga-1503010406.jsonl\nassets/aftermath/tiles.ga-1503010406.jsonl\n' \
  | grep -vE "$allow" | tr '\n' ' ')
ctl_ok=$(printf 'assets/dressing/da6-compact/PIN\nassets/dressing_renders/da6-compact/PIN\nassets/dressing_pins/PIN\nassets/dressing/PIN\nassets/dressing/ga-1503010406/PIN\nassets/dressing/ga-1503010406/.gdignore\nassets/dressing_massing/PIN\nassets/dressing_massing/ga-1503010406/PIN\nassets/dressing_massing/ga-1504000507/PIN\nassets/dressing_massing/da6-compact/PIN\nassets/dressing/ga-1504000507/PIN\nassets/dressing/ga-1504000507/.gdignore\nassets/dressing_readout/ga-1503010406/PIN\nassets/dressing_readout/ga-1504000507/PIN\nassets/dressing_readout/da6-compact/PIN\nassets/dressing_dem/city/PIN\nassets/dressing_dem/city/.gdignore\nassets/dressing_dem/ga-1504000507/PIN\nassets/war/PIN\nassets/war/.gdignore\nassets/aftermath/PIN\nassets/aftermath/.gdignore\n' \
  | grep -vE "$allow" || true)
# ⚠ THE FOURTH BAD PATH IS THE CONTRACT ITSELF, AND IT IS THE POINT OF THE
# WIDENING ABOVE BEING NARROW. `dressing(/da6-compact)?` must still report
# `assets/dressing/catalogue_contract.json` -- the file decision 2177 (c) rules
# must never be committed -- while permitting `assets/dressing/PIN` beside it.
# ⚠ AND GA-4's THREE NEW BAD PATHS ARE THE SAME TEST ONE LEVEL OUT. The two
# optional alternations added above are each capable of swallowing a data file:
# `dressing(/(da6-compact|ga-1503010406))?` must still report the new city's
# `tiles.jsonl`, and `dressing_massing(/(...))?` must report BOTH the massing
# contract sitting at the directory itself -- the `catalogue_contract.json` case
# again, which is the one a directory-level alternation hides most easily -- and
# a check file one level down. All three are listed, because the comment above
# is only true if the control grew with the list.
# ⚠ THE TWO NEW BAD PATHS ARE 3e's OWN ALTERNATIONS TESTED AGAINST THEMSELVES:
# `dressing(/(...|ga-1504000507))?` must still report the TOWN's `tiles.jsonl`,
# and the new `dressing_readout/(...)` branch must report a readout's own data
# file -- the file condition 3 is compared against, and the one whose commitment
# would put the answer in the tree beside the test that must reach it
# independently. An allow-list widened without its control is a guard gone
# quiet, and 3e widened it twice.
# ⚠ AND GA-6/GA-7's THREE BAD PATHS TEST THOSE TWO BRANCHES AGAINST
# THEMSELVES, at the paths 2369 (e) left them. `war` must still report
# `war.json` --
# the file carrying 1,079 contest values, 30 parameters and two prose strings
# citing register numbers, so the one whose commitment would be worst -- AND a
# tile file beside it, because a branch that reported only the document would
# hide the rows. `aftermath` is tested the same way. Three
# paths for two branches, because the war's directory holds two KINDS of file
# and a control that exercised one would say nothing about the other.
want_bad='assets/dressing/da6-compact/tiles.jsonl assets/dressing_renders/da6-compact/fold_1890.json assets/dressing_pins/pins.json assets/dressing/catalogue_contract.json assets/dressing/ga-1503010406/tiles.jsonl assets/dressing_massing/massing_contract.json assets/dressing_massing/ga-1503010406/massing_check.json assets/dressing_renders/ga-1503010406/centres.json assets/dressing/ga-1504000507/tiles.jsonl assets/dressing_readout/ga-1503010406/massing_readout.json assets/dressing_dem/city/dem_clip.npz assets/dressing_dem/city/z.f32 assets/war/war.json assets/war/tiles.ga-1503010406.jsonl assets/aftermath/tiles.ga-1503010406.jsonl '
if [ "$ctl_bad" != "$want_bad" ] || [ -n "$ctl_ok" ]; then
  echo "-- the tracked-bytes allow-list does not discriminate: a fetched data file"
  echo "   was reported as [$ctl_bad] and the pin as [$ctl_ok]"; fail=1
fi
if [ -n "$tracked" ]; then
  echo "fetched bytes are tracked by git:"; echo "$tracked" | head -5; fail=1
else echo "ok -- only the pins, READMEs and .gdignores are tracked"; fi

echo "== the leak guard's digests (741) =="
# THE WRITER'S SELFTEST, for the reason check_contract.py's runs first: the
# comparison this tool feeds agrees with itself on any set it produced, so a
# rule that forbade nothing and a digest that ignored its name would both make a
# full, plausible, useless list. The selftest asserts the rule discriminates in
# both directions and that the allow side is derived rather than empty.
python3 tools/recut_forbidden.py --selftest || fail=1
# AND THEN THE COMPARISON ITSELF, which needs the artefact. It is run here as
# well as in the suite because this is where a stale list is cheap to see: the
# suite's half re-derives in GDScript and compares counts, and two
# implementations of one rule disagreeing is exactly what this pair catches.
python3 tools/recut_forbidden.py --require-bytes || fail=1
# AND THE ENFORCEMENT HALF OVER EVERY COMMITTED TEXT FILE, which needs no
# artefact and so never skips. The enumeration is `git ls-files` because nothing
# else can answer "committed": the fetched artefacts sit under assets/ beside
# PINs that ARE committed, with the same extension, holding every forbidden name
# by construction. The suite's own half scans src/ and carries the controls --
# the planted name, the ordinary-word negative, the reader's control -- and this
# one carries the breadth. NO --names HERE: this repository is public and so are
# its build logs.
python3 tools/recut_forbidden.py --scan || fail=1

# AND THE SAME RULE OVER THE UNPUSHED COMMIT MESSAGES, which the scan above
# cannot see.
#
# ⚠⚠ NOT HYPOTHETICAL, AND IT IS WHY THIS LINE EXISTS. On 2026-12-02 the scan
# above correctly refused this gate for two forbidden type names in a comment --
# while the SAME NAMES already sat in an earlier unpushed commit MESSAGE. A
# message is not a file, `git ls-files` cannot enumerate one, and so every gate
# passed on it. They would have become public on the next push, permanently: a
# pushed message is repaired only by a public force-push.
#
# THE RANGE IS `origin/main..HEAD` because that is the part still repairable, and
# a base that does not resolve REFUSES rather than skipping -- otherwise it would
# print "nothing forbidden" and mean "nothing looked".
python3 tools/recut_forbidden.py --scan-messages || fail=1

# NO ABSOLUTE HOME PATH IN A COMMITTED FILE (the owner's ruling, 2026-11-27).
#
# ⚠ THE GUARD NAMES NO USERNAME. A guard written against one person's path
# would publish that path in its own source -- the defect wearing the uniform
# of its fix -- and would pass for the next person's. The rule is the general
# one: a committed file may not carry an absolute path under an account's home
# directory. Twenty-one files carried one when this was written: nineteen pins'
# `host_base` and two tool wrappers' `cd`.
#
# ⚠⚠ AND THE PATTERN IS WRITTEN SO IT DOES NOT MATCH ITSELF. The first cut
# spelled the prefix literally, and the guard's own source then carried it: the
# scan reported `tools/verify.sh` and was right to. A bracket round one letter
# makes the pattern match every occurrence except the one that defines it, so
# this file is scanned on the same terms as every other and needs NO
# exclusion -- an allowlist here would be a place for a real occurrence to hide.
#
# A pin's host is now environment-derived and `tools/fetch_artefacts.py`
# REFUSES by name when the variable is unset, so nothing legitimate remains for
# this to permit.
home_paths=$(git grep -lI -e '/Use[r]s/' -- . || true)
if [ -n "$home_paths" ]; then
  echo "-- a committed file carries an absolute home path, which puts a username"
  echo "   into a public repository:"
  echo "$home_paths" | sed 's/^/     /'
  fail=1
fi

echo "== every declaration's provenance still resolves (23.1104) =="
# A DECLARATION THAT NAMES A COMMIT NOBODY CAN REACH, which nothing checked.
#
# ⚠⚠ MEASURED, AND IT IS WHY THIS ROW EXISTS. The only check anywhere on a
# measurement's `measured_at_commit` was `length() >= 7`, in the headless suite.
# "0000000" passes that; so does a commit a reword has rewritten away. On the
# first run of the guard below, NINE of the thirteen declarations already named
# commits reachable from no ref in this repository -- September commits orphaned
# by an earlier history rewrite, resolving still only because `gc.auto` is 0 and
# both reflog expiries are set to `never`. Nothing had noticed for three months.
#
# AND THE RULE CANNOT BE "DOES IT RESOLVE". Nothing here prunes, so an orphaned
# commit resolves for as long as the repository exists: that check would print a
# green line and mean that nothing was looked at. The question is whether
# anything still POINTS at the commit. `tools/check_provenance.py` holds the
# rule, its five classes, its declared baseline and its own controls, and this
# gate calls it rather than restating it -- one definition, as with the rest of
# this file.
#
# IT RUNS HERE, AMONG THE CHEAP GUARDS, because it is git plumbing over the
# committed declarations and costs 0.4 s -- measured, three runs, not rounded.
# A guard that can refuse the tree before the engine starts belongs before the
# engine starts.
python3 tools/check_provenance.py --selftest || fail=1
python3 tools/check_provenance.py --check || fail=1

echo "== every declared SOURCE digest still matches the bytes (gate 58's red) =="
# ⚠ THIS ROW IS HERE BECAUSE A GATE SLOT WAS WASTED. Gate 58 ran the full 12m17s
# and failed on exactly two checks, both "the declared 2039 band is STALE: 2 of
# 20 digests have moved" -- `dressing_centres.gd` and `dressing_fold.gd`, edited
# that window for good reasons. The red was derivable in about a second before
# the engine ever started, and nothing asked the question.
#
# ⚠ IT ENUMERATES AND DOES NOT CARRY A LIST. A hand-kept list of declarations
# that name source files is a second source of truth, and it would go stale
# silently the first time one was added.
#
# ⚠ AND IT MATCHES A DIGEST KEY, NOT A PATH IN THE TEXT -- the first cut of this
# check reported THREE stale declarations and two were prose written the same
# day. Its `--selftest` plants that exact false positive and requires silence on
# it, because a check that cries wolf gets ignored and then the real one goes
# unread.
#
# DELIBERATELY REDUNDANT WITH THE 2039 BAND'S OWN STALENESS CHECK, which is
# further down and specific to that band. This one is generic, so a declaration
# added later is covered the day it lands rather than the day someone remembers.
# When both fire they are naming one cause; when this one fires alone, a
# declaration exists that nothing else is watching.
python3 tools/check_declared_sources.py --selftest || fail=1
python3 tools/check_declared_sources.py --check || fail=1

echo "== no addons =="
[ -d addons ] && { echo "addons/ exists"; fail=1; } || echo "ok"

echo "== project imports =="
"$GODOT" --headless --import 2>&1 | tee /tmp/import.log >/dev/null
if grep -qE "SCRIPT ERROR|Parse Error|Failed to load" /tmp/import.log; then
  echo "import produced script or parse errors"; grep -E "SCRIPT ERROR|Parse Error" /tmp/import.log | head -5; fail=1
else echo "ok"; fi

echo "== every script compiles =="
# A SCRIPT THAT FAILS TO COMPILE DOES NOT SAY SO WHERE YOU LOOK. `--import` does
# not compile GDScript, and a broken `class_name` script resolves at runtime to
# a bare GDScript with none of its statics -- so the symptom is "Nonexistent
# function 'load_from' in base 'GDScript'" a thousand lines into a test log,
# pointing at the caller rather than at the file with the error in it. Measured:
# a single inferred-Variant warning in `detail_field.gd` took four runs to
# locate that way. Loading every script names the file and the line.
"$GODOT" --headless --script res://tools/compile_check.gd 2>&1 | tee /tmp/compile.log
grep -q "^compile: all " /tmp/compile.log || { echo "-- not every script compiles"; fail=1; }

echo "== format characters the engine does not have =="
# GDScript's `%` has only `%s %c %d %o %x %X %f %%`. An `%e` or `%g` PARSES and
# fails AT RUNTIME: the substitution is abandoned, the raw format string prints
# with its placeholders, and the engine raises "unsupported format character".
#
# ⚠ BEFORE THE SUITE, DELIBERATELY. This has been caught four times, every time
# by the engine-error filter below -- which means after ten minutes of running,
# with a green "OK -- N checks passed" line above it. A `%e` now fails in
# seconds with a file and a line.
#
# ⚠⚠ AND IT IS A CHECK RATHER THAN A FIFTH WRITTEN WARNING. The remedy was
# already recorded in four places -- burn_edge.gd, probe_panel.gd,
# seam_score.gd, and a comment in run_headless.gd written after the second
# occurrence, four hundred lines above the fourth. CLAUDE.md: care is not the
# remedy.
#
# The selftest is the half that matters, because this scan's whole risk is
# over-permissiveness: a hand-written first cut at item 4 put a SPACE in the
# flag class and matched ordinary prose. It carries a positive control AND a
# negative one, and it reads string LITERALS rather than lines -- every comment
# recording this defect contains the specifier it forbids.
python3 tools/check_format_specifiers.py --selftest || fail=1
python3 tools/check_format_specifiers.py || fail=1

echo "== the pin run's verdict (W2) =="
# THE RE-PIN USED TO BE GREEN BY CONSTRUCTION. `run_headless.gd:_finish()` wrote
# the pin and quit 0 under `--pin-counts` before reaching its failure block, so a
# re-pin over a red suite exited 0, printed no `FAIL:` line, and had already
# written the broken counts as the new baseline -- the declaration-by-diff
# mechanism recording the damage as its own expectation.
#
# BOTH DIRECTIONS ARE ASSERTED, because one of them is not a control: a fix that
# refused to write unconditionally would pass a failure-only check while breaking
# re-pinning entirely. So a planted failure must refuse and exit non-zero, AND a
# clean run must still write.
#
# The two runs skip the suite (that is what the control flags do), so this costs
# about a second rather than two eight-minute runs. The clean run necessarily
# overwrites tests/check_counts.json with a near-empty pin, so it is backed up
# and restored, and the restore is itself asserted. If this script is killed
# between the two, `git checkout tests/check_counts.json` puts it back.
cp tests/check_counts.json /tmp/check_counts.backup.json
before=$(shasum -a 256 tests/check_counts.json | awk '{print $1}')
"$GODOT" --headless --script res://tests/run_headless.gd -- --pin-counts --control-plant-failure \
  > /tmp/pin_verdict_fail.log 2>&1
rc_fail=$?
after_fail=$(shasum -a 256 tests/check_counts.json | awk '{print $1}')
"$GODOT" --headless --script res://tests/run_headless.gd -- --pin-counts --control-no-failure \
  > /tmp/pin_verdict_pass.log 2>&1
rc_pass=$?
after_pass=$(shasum -a 256 tests/check_counts.json | awk '{print $1}')
cp /tmp/check_counts.backup.json tests/check_counts.json
restored=$(shasum -a 256 tests/check_counts.json | awk '{print $1}')
# A PARSE FAILURE IS NOT A VERDICT FAILURE, AND MUST NOT BE REPORTED AS ONE.
# This step first ran BEFORE `== project imports ==`, where a newly added
# `class_name` is not yet a registered global -- so both runs failed to parse
# the test script, executed nothing, and GODOT STILL EXITED 0. The control duly
# reported all three of its assertions failing and blamed the verdict, sending
# a reader to the wrong file. Godot's exit code does not see a parse error,
# which is why this script greps logs rather than trusting exits; this control
# has to do the same, and name the real cause.
probs=""
for lg in /tmp/pin_verdict_fail.log /tmp/pin_verdict_pass.log; do
  if grep -qE "SCRIPT ERROR|Parse Error" "$lg"; then
    echo "-- a control run did not execute: $lg carries a script or parse error, so the"
    echo "   assertions below would measure nothing. First error:"
    grep -m1 -E "SCRIPT ERROR|Parse Error" "$lg" | sed 's/^/     /'
    probs="$probs CONTROL-RUN-DID-NOT-EXECUTE"
  fi
done
[ "$rc_fail" -eq 0 ] && probs="$probs exited-0-over-a-failure"
grep -q "^FAIL: the planted control failure" /tmp/pin_verdict_fail.log \
  || probs="$probs did-not-name-the-failing-check"
[ "$before" != "$after_fail" ] && probs="$probs WROTE-THE-PIN-OVER-A-FAILURE"
[ "$rc_pass" -ne 0 ] && probs="$probs refused-a-clean-repin"
[ "$before" = "$after_pass" ] && probs="$probs did-not-write-when-clean"
[ "$before" != "$restored" ] && probs="$probs DID-NOT-RESTORE-THE-PIN"
if [ -n "$probs" ]; then
  echo "-- the pin run's verdict does not hold:$probs"; fail=1
else
  echo "ok -- a failure refuses the write and exits non-zero, naming the check; a clean run writes"
fi

echo "== decimals survive the reader =="
# Godot's decimal-to-double conversion is not correctly rounded, and its own
# JSON writer emits the plain-decimal form its reader is worst at. Decision 985
# turned on a single ulp in a lattice corner, so "the artefact is correct" and
# "the client reads the artefact correctly" are different claims and only one of
# them was ever checked. This checks the other one.
"$GODOT" --headless --script res://tools/decimal_leaves.gd -- /tmp/decimal_leaves.tsv \
  2>&1 | grep -v "Exponent too high" | tee /tmp/decimals_dump.log >/dev/null
grep -q "^decimal_leaves: " /tmp/decimals_dump.log \
  || { echo "-- the leaf dump did not run"; fail=1; }
python3 tools/check_decimals.py /tmp/decimal_leaves.tsv || fail=1

echo "== headless tests =="
"$GODOT" --headless --script res://tests/run_headless.gd 2>&1 | tee /tmp/test.log
rc=${PIPESTATUS[0]}
if grep -qE "SCRIPT ERROR|Parse Error|^FAIL:" /tmp/test.log; then
  echo "-- script errors or failures in the test log"; fail=1
fi
# AN ERROR THE ENGINE RAISED, AS OPPOSED TO ONE THIS CODE CHOSE TO PRINT.
#
# The greps above look for `SCRIPT ERROR`, and a whole class of fault does not
# say that. Measured: `print("a %s" + "b" % [x])` binds `%` tighter than `+`,
# so the format lands on the tail fragment alone; the engine reports `ERROR:
# String formatting error` and the line prints its own format string. That
# survived every green run since it was written, and CI found it only because
# a different failure made someone read the log.
#
# Failing on `ERROR:` outright does not work here, and that is not an accident:
# this repo uses `push_error` for DESIGNED refusals that tests then assert --
# aspect refusing a scalar read, the console refusing an unprefixed verb. A
# green run emits exactly two, and both are the point.
#
# So the discriminator is the `at:` line, which names the C++ frame that raised
# it. `push_error` and `push_warning` are this code speaking; anything else is
# the engine. A green run leaves zero.
engine_err=$(awk '
  /^ERROR: /            { err = 1; msg = $0; next }
  /^ *at: /             { if (err && $0 !~ /push_error/) print msg; err = 0; next }
                        { err = 0 }' /tmp/test.log)
# AND THE RULE HAS A NEGATIVE CONTROL, because a filter that cannot fire is not
# a filter -- the lesson `compile_check.gd` and `fetch_artefacts.py --selftest`
# both learned the hard way.
control=$(printf 'ERROR: chosen\n   at: push_error (core/variant/variant_utility.cpp:1023)\nERROR: raised\n   at: validated_evaluate (core/variant/variant_op.h:770)\n' | awk '
  /^ERROR: /            { err = 1; msg = $0; next }
  /^ *at: /             { if (err && $0 !~ /push_error/) print msg; err = 0; next }
                        { err = 0 }')
if [ "$control" != "ERROR: raised" ]; then
  echo "-- the engine-error filter does not discriminate: it reported [$control]"; fail=1
fi
if [ -n "$engine_err" ]; then
  echo "-- errors the ENGINE raised, which no grep above looks for:"
  echo "$engine_err" | head -5; fail=1
fi
grep -q "^OK -- " /tmp/test.log || { echo "-- no OK line: the runner did not finish"; fail=1; }
[ "$rc" -ne 0 ] && { echo "-- runner exited $rc"; fail=1; }

echo "== the suite log's anchored zeros =="
# FIVE STRINGS THAT WERE READ BY EYE OUT OF EVERY GATE LOG, now a row that goes
# red on its own. Each marks a fault no other check here catches: a fallen check
# count, a guard that declares itself unenforced, a test that skipped where a
# skip proves nothing, a runtime format fault. They were a STAKE written into a
# continuity note and checked by hand at each landing, which is a check that
# exists only while someone remembers to run it.
#
# ⚠ THE COUNT PRINTS BESIDE THE VERDICT, never a bare pass. A bare verdict
# cannot be re-read from a log afterwards and a bare count cannot be checked, so
# the row prints both and fails on the number.
#
# ⚠⚠ `/tmp/test.log` IS THE SUBJECT, AND IT IS NOT `/tmp/compile.log`. The
# compile log carries six `SCRIPT ERROR` and six `Parse Error` BY DESIGN --
# `compile_check.gd` loading a broken script on purpose -- so a reader who greps
# the wrong log sees twelve violations of an anchored zero that is in fact held.
# The string's presence there is evidence the control fired.
anchored_zeros() {   # anchored_zeros <log>; non-zero if any pattern appears
  local log="$1" bad=0 n pat
  for pat in '^FAIL: ' '^CHECKS FELL: ' '^PIN UNREADABLE: ' 'NOT ENFORCED' ': SKIPPED' \
            'String formatting error'; do
    n=$(grep -cE "$pat" "$log" 2>/dev/null || true)
    printf '   %-26s %s\n' "$pat" "${n:-0}"
    if [ "${n:-0}" -ne 0 ]; then bad=1; fi
  done
  return "$bad"
}
# ⚠⚠ THE SIZE OF THE LIST IS DERIVED, NOT TYPED, AND THAT IS NOT A STYLE CHOICE.
# The absence row below read "all five anchored patterns" for a whole landing
# after §25 883 added the sixth. The mechanism was right the entire time -- all
# six were checked and all six printed -- so nothing went unguarded. The ROW
# LIED ABOUT WHAT IT HAD DONE, which is worse than a row that is merely missing,
# because a reader trusts it and a reader is all it is for. A figure that can be
# derived from the thing it describes is right only by coincidence when typed.
# Derived here, once, and used by BOTH rows below.
zpats=$(declare -f anchored_zeros | sed -n "s/^ *for pat in //p" | tr -d "\\\\" | sed "s/; do//")
eval "set -- $zpats"
znum=$#
# ⚠ THE LITERAL 6 STAYS HERE AND ONLY HERE. It is an assertion, not a label: a
# seventh pattern reds this run and makes whoever added it look at this block.
# That is the opposite job from a count inside a message, which only describes.
if [ "$znum" -ne 6 ]; then
  echo "-- the anchored-zero control read $znum pattern(s) out of the function, not 6"; fail=1
fi
if anchored_zeros /tmp/test.log; then
  echo "   ok -- all $znum anchored patterns absent from the suite log"
else
  echo "-- an anchored zero is non-zero in the suite log, counted above"; fail=1
fi
# AND THE ROW HAS A NEGATIVE CONTROL ON THE SAME CODE PATH, because a row that
# cannot fire is not a row -- the lesson `compile_check.gd` and
# `fetch_artefacts.py --selftest` both learned the hard way.
#
# ⚠⚠ THE CONTROL IS PER PATTERN NOW, AND IT WAS NOT. It planted one of each in a
# SINGLE log and asserted the function returned non-zero -- which it would have
# done on the strength of any one pattern, so a MISTYPED pattern among the
# others was invisible. That is the asymmetric-guard shape: the guard grew a
# sixth pattern for §25 883 and the control would have certified it without ever
# matching it. Each pattern is now planted ALONE and must fire on its own.
#
# ⚠ THE PATTERN LIST IS NOT RETYPED HERE. It is read out of the function above
# by `declare -f`, so the control cannot drift from the guard it controls -- a
# second copy of the list is how the two lists disagree.
# ⚠⚠ AND THE OK ROW BELOW USED TO BE ABLE TO PRINT ON TOP OF ITS OWN FAILURE.
# It was gated on `zn -ne 6`, and `zn` only counted ITERATIONS -- so a pattern
# that failed to discriminate printed its `--` line, set fail=1, and then this
# block still announced "each of the 6 anchored patterns fires on its own".
# The run reds either way, so nothing was ever missed; what was wrong is that
# the log carried a false ok row beside the failure that contradicted it, and a
# reader scanning for ok rows would have found confirmation. Same defect as the
# typed "five" in a different place: a row claiming more than it did. `zbad`
# now records a real failure, and the ok row is withheld on one.
zbad=0
for pat in "$@"; do
  zctl=$(mktemp -t anchored)
  # The pattern is a grep regex; the planted line is it with the anchor removed,
  # so the line it writes is one the pattern must match.
  printf '%s\n' "$(printf '%s' "$pat" | sed 's/^\^//')planted" > "$zctl"
  if anchored_zeros "$zctl" >/dev/null; then
    echo "-- the anchored-zero row does not discriminate on [$pat]: a log carrying only it passed"
    fail=1; zbad=$((zbad + 1))
  fi
  rm -f "$zctl"
done
if [ "$zbad" -eq 0 ]; then
  echo "   ok -- each of the $znum anchored patterns fires on its own, planted alone"
else
  echo "-- $zbad of $znum anchored patterns did not fire when planted alone, named above"
fi
# ⚠ THE LAST ANCHORED ZERO, `^-- `, IS NOT GREPPABLE FROM IN HERE: those lines
# ARE this script's own output and it does not tee itself. Its invariant is that
# every `-- ` line sets `fail=1`, and that is AUDITED STATICALLY rather than
# left as prose.
#
# ⚠⚠ THE COUNT IS DATED AND CARRIES HOW TO RE-DERIVE IT, because it has gone
# stale THREE TIMES by this row's own hand. **18 print sites as of the derived
# anchored-zero count, all of them setting `fail=1`** -- most on the same line,
# several a few lines later, one only through `$probs`, which reaches `fail=1`
# at the pin-verdict row, and now one through a COUNTER.
# Re-derive rather than trust: every line matching `echo "-- ` must have
# `fail=1` in its branch, and the audit is to read each one, NOT to grep for
# adjacency -- three of the eighteen now set it at a distance, so a
# window-based check reports them as gaps and a reader who trusts the window
# will "fix" something that is not broken. That happened during the §25 883
# edit.
#
# ⚠⚠ DO NOT RE-DERIVE THIS WITH A BARE `grep -c 'echo "-- '`. That count
# includes the comment lines that QUOTE the pattern in order to describe it --
# this block is itself written in the language it counts, so it counts itself.
# I wrote "the grep returns 19" here and it returned 20 before the edit was
# finished, because saying so added another quoting line. The figure moved as I
# described it. Grep the EXECUTABLE lines, which is stable:
#     grep -nE 'echo "-- ' tools/verify.sh | grep -vE ':[[:space:]]*#' | grep -c .
# That gives 18. The lesson generalises past this file: a count of a pattern,
# taken over text that discusses the pattern, measures the discussion too.
#
# ⚠ THE EIGHTEENTH IS REACHED THROUGH `zbad`, NOT THROUGH AN ADJACENT
# ASSIGNMENT. It prints only when `zbad` is non-zero, and `zbad` is incremented
# on the same line as `fail=1` inside the per-pattern loop above -- so the
# invariant holds, but it holds through a counter set on an earlier iteration
# rather than in this branch. It is the furthest-removed of the eighteen and the
# only one whose `fail=1` may sit in a different loop pass entirely.
#
# IT WAS WRITTEN AS 14, AUDITED AT 14 AND COMMITTED AT 14 while two branches
# above added the fifteenth and sixteenth in the same edit; §25 883 then added
# the seventeenth, and deriving the anchored-zero count added the eighteenth.
# A hand-typed count describing the file it sits in is stale the moment that
# file grows, which is the defect this row mechanises one level down. Corrected
# forward each time rather than amended, because a number silently rewritten is
# a number nobody can date.
#
# ⚠ AND `^-- ` IS NO LONGER "THE SIXTH". The pattern loop above carries six
# patterns since §25 883 added `^PIN UNREADABLE: `, so this one is the seventh
# anchored zero. The ordinal was wrong the instant that pattern landed, which is
# the same class of staleness as the count below it -- named here rather than
# quietly renumbered. ⚠ This ordinal is now the LAST hand-typed figure in this
# block: the list's size is derived above and printed from `$znum`. If a seventh
# pattern is ever added, the `-ne 6` assertion reds the run and this sentence is
# the other place to correct.

echo
[ "$fail" -eq 0 ] && echo "ALL GREEN" || echo "FAILED"
# THE EXIT CODE IS THE POINT AND THE WORD IS NOT. See the header: this line
# was missing and the script returned success while printing FAILED.
exit "$fail"
exit $fail
