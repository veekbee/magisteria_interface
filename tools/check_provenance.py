#!/usr/bin/env python3
"""Every declaration's `measured_at_commit` must still name a commit this
repository can reach, and this file is the only definition of that rule.

WHY THIS EXISTS, AND IT IS NOT HYPOTHETICAL. Decision 23.1104 recorded that
"where the measurement was taken" and "where these bytes came to rest" are
different notions, that they were conflated once, that the wrong one was copied
into a pin, and that the error then propagated CONSISTENTLY into a derived
artefact and passed the internal-consistency test: nothing built was wrong, the
provenance record was. That lesson was written into a comment in
`tools/emit_settlement_gate.gd` and no mechanism was ever built from it. A
sentence recording a lesson is not a mechanism for keeping it. The only check on
the field anywhere in the repository was `length() >= 7`, which "0000000"
passes, and which a commit that no longer exists also passes.

WHAT IT FOUND ON ITS FIRST RUN, which is why the baseline below is long. Nine of
thirteen declarations already named commits reachable from no ref at all --
September commits orphaned by an earlier history rewrite, still resolving only
because `gc.auto` is 0 and both reflog expiries are set to `never`. Nothing had
noticed for three months. They are declared as the baseline they are, so that a
TENTH shows up as a red line instead of joining them silently.

WHY THE RULE IS REACHABILITY AND NOT "DOES IT RESOLVE". In this repository
nothing prunes, so an orphaned commit resolves forever. A check that asked only
whether the object could be found would print "every declaration resolves" and
mean "nothing was looked at" -- the shape of a filter that cannot fire, which
`compile_check.gd` and `fetch_artefacts.py --selftest` both had to learn. So the
question asked here is whether anything still POINTS at the commit, and the
answer is one of five named classes rather than a yes or a no:

  ancestor      on the current branch. The only fully healthy state.
  on_a_ref      not on the branch, but some other ref (a tag, another branch)
                reaches it, so the tree is locatable and durable.
  object_only    resolves, and NO ref reaches it. It survives only because
                nothing in this repository prunes. This is the dead-pointer
                state, and it is the one the nine are in.
  unresolvable  git cannot find the object. The provenance is gone.
  undecided     git answered with an error rather than with yes or no.

`undecided` exists because `merge-base --is-ancestor` returns 1 for "no" and 128
for "I could not tell", and reading 128 as "no" would be a check whose failure
mode is a wrong answer rather than a refusal.

⚠ THE SWEEP CANNOT CONTAIN THIS FILE, AND THAT IS CHECKED RATHER THAN ASSUMED.
A probe is in what it probes: the candidate set is narrowed by searching
committed files for the field, so a tool that mentions the field name would
enter its own candidate set. Two things keep that from happening and the second
is the one with teeth: the pathspec admits only `*.json`, so this `.py` cannot
be a candidate; and `--selftest` asserts the declaration's own path is not in
the candidate set, because that is the occurrence a pathspec would not stop.

⚠ AND THE NARROWING MATCHES THE KEY'S SHAPE, NOT THE PHRASE. 43 MB of JSON is
committed here and parsing all of it on every gate run would make a one-second
guard a slow one, so a search narrows the set first. It matches the field name
followed by a colon -- the shape of a JSON key -- so prose that merely names the
field does not enter the set. Every candidate is then PARSED and the key looked
for as a key, so the narrowing can only ever be a superset: a file the search
admits and the parse does not find the key in is reported, not skipped.
"""

import json
import subprocess
import sys

DECLARATION = "tests/provenance_reach.json"
FIELD = "measured_at_commit"
NULL_SHA = "0" * 40

# A commit that resolves and is NOT on the branch, used as the `on_a_ref`
# control. It is named by a ref committed to this repository rather than by a
# literal sha, so it cannot rot into a sha that stops resolving.
ON_A_REF_CONTROL = "backup/pre-reword-813"

HEALTHY = ("ancestor", "on_a_ref")
# Classes no declaration may be in, declared baseline or not. A baseline can
# record that a commit has fallen off the branch; it cannot make a sha that git
# has lost into provenance.
NEVER_PERMITTED = ("unresolvable", "absent", "undecided")


def git(*args):
    return subprocess.run(("git",) + args, capture_output=True, text=True)


def classify(sha):
    """One of the five classes. Takes the sha as written in the declaration."""
    if not isinstance(sha, str) or len(sha.strip()) < 7:
        return "absent"
    sha = sha.strip()
    if git("cat-file", "-e", sha + "^{commit}").returncode != 0:
        return "unresolvable"
    anc = git("merge-base", "--is-ancestor", sha, "HEAD")
    if anc.returncode == 0:
        return "ancestor"
    if anc.returncode != 1:
        # 128 and friends mean git could not answer. Reading that as "no" would
        # turn an error into a verdict.
        return "undecided"
    refs = git("for-each-ref", "--contains", sha, "--format=%(refname)")
    if refs.returncode == 0 and refs.stdout.strip():
        return "on_a_ref"
    return "object_only"


def _shas_in(obj, trail=""):
    """Every place the field appears as a KEY, with where it appeared."""
    out = []
    if isinstance(obj, dict):
        for key, value in obj.items():
            here = trail + "/" + str(key)
            if key == FIELD and isinstance(value, str):
                out.append((trail or "/", value))
            else:
                out.extend(_shas_in(value, here))
    elif isinstance(obj, list):
        for i, value in enumerate(obj):
            out.extend(_shas_in(value, trail + "/" + str(i)))
    return out


def candidates():
    """Committed JSON whose text carries the field in the shape of a key."""
    found = git("grep", "-lIE", '"' + FIELD + '"[[:space:]]*:', "--", "*.json")
    if found.returncode not in (0, 1):
        raise SystemExit("-- the candidate search failed: " + found.stderr.strip())
    return sorted(p for p in found.stdout.splitlines() if p.strip())


def derive():
    """path -> {sha, reach}, plus the complaints the sweep itself raises."""
    table, notes = {}, []
    paths = candidates()
    if not paths:
        notes.append("the candidate search found no declaration at all, which "
                     "means the sweep looked at nothing rather than that "
                     "nothing is wrong")
    for path in paths:
        if path == DECLARATION:
            notes.append("%s is in its own candidate set: the declaration has "
                         "started carrying the field as a key, and the sweep "
                         "would then be measuring itself" % path)
            continue
        try:
            with open(path, "r", encoding="utf-8") as handle:
                doc = json.load(handle)
        except (OSError, ValueError) as exc:
            notes.append("%s was admitted by the search and could not be "
                         "parsed: %s" % (path, exc))
            continue
        hits = _shas_in(doc)
        if not hits:
            notes.append("%s was admitted by the search and carries no %s key: "
                         "the narrowing is a superset, and this file is "
                         "reported rather than skipped" % (path, FIELD))
            continue
        values = sorted({sha.strip() for _, sha in hits})
        if len(values) > 1:
            notes.append("%s carries %d different values for %s (%s): one file "
                         "cannot have been measured at two commits"
                         % (path, len(values), FIELD, ", ".join(values)))
        sha = hits[0][1].strip()
        table[path] = {"sha": sha, "reach": classify(sha)}
    return table, notes


def compare(derived, declared):
    """The lines a reader needs. Empty means the tree matches its declaration."""
    lines = []
    for path in sorted(set(derived) | set(declared)):
        live, said = derived.get(path), declared.get(path)
        if said is None:
            lines.append("  + %s  %s  %s   -- a declaration the baseline does "
                         "not name" % (path, live["sha"], live["reach"]))
        elif live is None:
            lines.append("  - %s  %s  %s   -- the baseline names a declaration "
                         "that is gone" % (path, said.get("sha"), said.get("reach")))
        elif live["sha"] != said.get("sha"):
            lines.append("  ~ %s  %s -> %s   -- the measurement moved"
                         % (path, said.get("sha"), live["sha"]))
        elif live["reach"] != said.get("reach"):
            lines.append("  ~ %s  %s  %s -> %s   -- the provenance moved"
                         % (path, live["sha"], said.get("reach"), live["reach"]))
    return lines


def emit():
    table, notes = derive()
    for note in notes:
        print("-- " + note)
    doc = {
        "_what": ("what every declaration's provenance field pointed at when "
                  "this was taken, and whether anything still points at that "
                  "commit. Re-emit with `python3 tools/check_provenance.py "
                  "--emit` and READ THE DIFF: a line here is the declaration."),
        "_reach_is": ("ancestor: on the branch. on_a_ref: another ref reaches "
                      "it. object_only: resolves, and no ref reaches it -- it "
                      "survives only because nothing here prunes. The nine "
                      "object_only rows are September commits orphaned by an "
                      "earlier history rewrite; they are a declared row, not a "
                      "permission for a tenth."),
        "files": table,
    }
    with open(DECLARATION, "w", encoding="utf-8") as handle:
        json.dump(doc, handle, indent=2, sort_keys=True)
        handle.write("\n")
    print("wrote %s: %d declaration(s)" % (DECLARATION, len(table)))
    for path in sorted(table):
        print("  %-45s %-10s %s" % (path, table[path]["sha"], table[path]["reach"]))
    return 1 if notes else 0


def check():
    bad = 0
    try:
        with open(DECLARATION, "r", encoding="utf-8") as handle:
            declared = json.load(handle).get("files", {})
    except (OSError, ValueError) as exc:
        print("-- %s could not be read, so there is nothing to check against: "
              "%s" % (DECLARATION, exc))
        return 1
    derived, notes = derive()
    for note in notes:
        print("-- " + note)
        bad = 1
    for path in sorted(derived):
        reach = derived[path]["reach"]
        if reach in NEVER_PERMITTED:
            print("-- %s names %s as %s, and git cannot reach it: the "
                  "provenance record points at nothing"
                  % (path, derived[path]["sha"], reach))
            bad = 1
    lines = compare(derived, declared)
    if lines:
        print("-- the provenance of the declarations is not what %s says:"
              % DECLARATION)
        for line in lines:
            print(line)
        print("   Re-emit with `python3 tools/check_provenance.py --emit` only "
              "when the move is one you meant.")
        bad = 1
    if not bad:
        healthy = sum(1 for p in derived if derived[p]["reach"] in HEALTHY)
        print("ok -- %d declaration(s), %d reachable from a ref, %d declared "
              "object_only" % (len(derived), healthy, len(derived) - healthy))
    return bad


def selftest():
    bad = 0

    def control(name, got, want):
        nonlocal bad
        if got != want:
            print("-- the %s control reported %r, not %r" % (name, got, want))
            bad = 1

    control("unresolvable", classify(NULL_SHA), "unresolvable")
    control("absent", classify("abc"), "absent")
    control("ancestor", classify(git("rev-parse", "HEAD").stdout.strip()), "ancestor")

    ref = git("rev-parse", ON_A_REF_CONTROL)
    if ref.returncode != 0:
        print("-- the on_a_ref control names %s, which does not resolve, so "
              "the on_a_ref branch of the classifier is not exercised at all"
              % ON_A_REF_CONTROL)
        bad = 1
    else:
        control("on_a_ref", classify(ref.stdout.strip()), "on_a_ref")

    # THE COMPARATOR MUST BE ABLE TO FAIL. A diff that always comes back empty
    # is the whole defect this guard exists to stop, one level out.
    sample = {"a.json": {"sha": "1234567", "reach": "ancestor"}}
    if not compare(sample, {"a.json": {"sha": "7654321", "reach": "ancestor"}}):
        print("-- the comparator did not report a moved sha")
        bad = 1
    if not compare(sample, {"a.json": {"sha": "1234567", "reach": "object_only"}}):
        print("-- the comparator did not report a moved reach")
        bad = 1
    if not compare(sample, {}):
        print("-- the comparator did not report an undeclared declaration")
        bad = 1
    if not compare({}, sample):
        print("-- the comparator did not report a vanished declaration")
        bad = 1
    if compare(sample, sample):
        print("-- the comparator reported a difference between a table and itself")
        bad = 1

    # AND THE SWEEP MUST NOT BE EMPTY, for the same reason.
    found = candidates()
    if not found:
        print("-- the candidate search found nothing, so --check would pass by "
              "looking at no files")
        bad = 1
    if DECLARATION in found:
        print("-- %s is in its own candidate set" % DECLARATION)
        bad = 1

    if not bad:
        print("ok -- the classifier separates five classes, the comparator can "
              "fail, and the sweep sees %d candidate(s)" % len(found))
    return bad


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else ""
    if mode == "--emit":
        sys.exit(emit())
    if mode == "--check":
        sys.exit(check())
    if mode == "--selftest":
        sys.exit(selftest())
    print(__doc__.strip().splitlines()[0])
    print("usage: check_provenance.py --check | --emit | --selftest")
    sys.exit(2)
