#!/usr/bin/env python3
"""Which declarations name a SOURCE file's digest, and whether any has moved.

WHY THIS EXISTS. Gate 58 went red at 12m17s on exactly two checks, both "the
declared 2039 band is STALE: 2 of 20 digests have moved". The two were
`src/dressing/dressing_centres.gd` and `src/dressing/dressing_fold.gd`, edited
in that window for good reasons. The gate was never going to pass, and the fact
was derivable in about a second. This is that second, so a cleared gate slot --
a shared machine, twelve minutes -- is never spent again learning it.

IT ENUMERATES RATHER THAN CARRYING A LIST, deliberately. A hand-kept list of
"declarations that name source files" is a second source of truth that goes
stale the first time someone adds a declaration, and it would go stale silently,
which is the defect class this repository keeps meeting. So step one is always
the walk.

⚠⚠ AND THE MATCH IS A DIGEST KEY, NOT A PATH IN THE TEXT. The first cut of this
check grepped declarations for `src/` paths and reported THREE stale, two of
them false: `assets/dressing_renders/ga-150*/PIN` matched prose written the same
day -- "`dressing_centres.gd` binds `centres.json` against the dressing's
RECOMPUTED identity" -- four mentions, zero digests. A check that cries wolf on
two files out of three gets ignored, and then the real one goes unread, so a
false positive here is not a milder failure than the original miss. What makes a
path a DECLARATION is that it is a KEY whose VALUE is a sha256. Prose is prose.
"""
import argparse, glob, hashlib, json, os, re, sys, tempfile

SHA_RE = re.compile(r'^(?:sha256:)?[0-9a-f]{64}$')
ROOTS = ("measurements/**/*.json", "tests/**/*.json", "assets/**/PIN")


def digest_keys(obj):
    """Every key whose value is a sha256, as {key: declared_value}."""
    found = {}

    def walk(o):
        if isinstance(o, dict):
            for k, v in o.items():
                if isinstance(v, str) and SHA_RE.match(v):
                    found[str(k)] = v
                else:
                    walk(v)
        elif isinstance(o, list):
            for v in o:
                walk(v)

    walk(obj)
    return found


def declarations(roots=ROOTS):
    """STEP ONE, ALWAYS: enumerate. Never a carried list."""
    paths = set()
    for pat in roots:
        paths |= set(glob.glob(pat, recursive=True))
    out = {}
    for p in sorted(paths):
        try:
            with open(p, encoding="utf-8") as fh:
                obj = json.load(fh)
        except Exception:
            continue                      # not a declaration we can read
        srcs = {k: v for k, v in digest_keys(obj).items() if "src/" in k}
        if srcs:
            out[p] = srcs
    return out


def _norm(v):
    return v if v.startswith("sha256:") else "sha256:" + v


# ⚠ THERE IS DELIBERATELY NO `git diff` HERE, THOUGH THAT IS HOW I FOUND THE BUG.
# Intersecting the declared paths with the EDITED ones answers "did I just break
# a declaration"; comparing the declared DIGEST against the bytes answers "is
# this declaration true", which is strictly stronger -- it also catches a file
# that moved and was committed, where a diff against HEAD sees nothing. The
# weaker question was the one I asked first, and it would have gone quiet the
# moment the work was committed, which is exactly when step 4 needs the answer.


def moved_in(decl):
    """Declared source digests that disagree with the bytes on disk."""
    out = []
    for key, declared in sorted(decl.items()):
        rel = key.replace("res://", "")
        if not os.path.exists(rel):
            continue
        got = "sha256:" + hashlib.sha256(open(rel, "rb").read()).hexdigest()
        if got != _norm(declared):
            out.append(rel)
    return out


def check(quiet=False):
    decls = declarations()
    if not decls:
        # A WALK THAT MATCHES NOTHING MUST NOT PASS AS "CLEAN". There is at
        # least one such declaration in this repository; zero means the walk
        # broke, not that the tree is tidy.
        print("-- no declaration names a source digest at all, which cannot be "
              "right: the walk found nothing and that is a defect in the walk")
        return 1
    bad = 0
    for path, decl in decls.items():
        moved = moved_in(decl)
        if not quiet:
            print("  %s: %d declared source digest(s)%s"
                  % (path, len(decl), ", %d MOVED" % len(moved) if moved else ""))
        for m in moved:
            print("     MOVED: %s" % m)
        if moved:
            bad = 1
    if bad:
        print("-- a declaration is stale: no gate can be green until it is re-emitted,")
        print("   and a re-emit needs a CLEAN tree, so the work is committed first")
    elif not quiet:
        print("ok -- every declared source digest matches the bytes on disk")
    return bad


def selftest():
    """Both directions, and the PROSE case is here because it is the one I got wrong."""
    with tempfile.TemporaryDirectory() as d:
        cwd = os.getcwd()
        os.chdir(d)
        try:
            os.makedirs("measurements", exist_ok=True)
            os.makedirs("src/dressing", exist_ok=True)
            with open("src/dressing/thing.gd", "w") as fh:
                fh.write("const A := 1\n")
            real = "sha256:" + hashlib.sha256(
                open("src/dressing/thing.gd", "rb").read()).hexdigest()

            # (1) A PLANTED HIT: a digest that cannot match.
            json.dump({"digests": {"res://src/dressing/thing.gd": "sha256:" + "0" * 64}},
                      open("measurements/planted.json", "w"))
            decls = declarations()
            assert "measurements/planted.json" in decls, "the walk missed a real declaration"
            assert moved_in(decls["measurements/planted.json"]) == ["src/dressing/thing.gd"], \
                "a mutated digest was not reported"

            # (2) THE SAME FILE, DECLARED CORRECTLY: must report nothing.
            json.dump({"digests": {"res://src/dressing/thing.gd": real}},
                      open("measurements/planted.json", "w"))
            assert moved_in(declarations()["measurements/planted.json"]) == [], \
                "a correct digest was reported as moved, so the check cries wolf"

            # (3) THE PROSE CASE -- THE FAILURE THIS TOOL WAS REWRITTEN FOR.
            # A path named in a NOTE, with no digest, is not a declaration.
            json.dump({"_note": "res://src/dressing/thing.gd binds the centres",
                       "artefact": "src/dressing/thing.gd is mentioned here too"},
                      open("measurements/prose.json", "w"))
            assert "measurements/prose.json" not in declarations(), \
                "a PROSE mention was read as a declaration; this is the false positive " \
                "that made the first cut of this tool worse than useless"

            # (4) A sha256-shaped value under a NON-path key is not a source digest.
            json.dump({"digests": {"lattice": "sha256:" + "a" * 64}},
                      open("measurements/nonpath.json", "w"))
            assert "measurements/nonpath.json" not in declarations(), \
                "a non-path key was counted as a source digest"
        finally:
            os.chdir(cwd)
    print("ok -- selftest: planted hit caught, correct digest quiet, prose ignored, "
          "non-path ignored")
    return 0


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--selftest", action="store_true")
    ap.add_argument("--quiet", action="store_true")
    a = ap.parse_args()
    if a.selftest:
        sys.exit(selftest())
    sys.exit(check(quiet=a.quiet))
