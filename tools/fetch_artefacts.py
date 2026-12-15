#!/usr/bin/env python3
"""
fetch_artefacts.py -- bring in the artefacts too large to commit (decision 948).

**This is the only sanctioned way those bytes arrive.** Not a browser download,
not a second helper, not a hand-placed file. One path, so there is no second one
to drift from it -- and so that "where did this file come from" has exactly one
answer in a repo whose whole discipline is that a vendored artefact carries a
claim about itself.

WHAT IS AUTHORITATIVE, AND IT IS NOT THE HOST.
Each PIN already carries `files: {name: sha256}`. A PIN's `fetched` block marks
which of those are not committed and records a `host` for each. **The digest is
the whole of the check.** A move of hosting is a one-field edit in the PIN that
changes no digest and therefore no contract, so this tool:

  * never derives a destination path from a URL -- the path is the PIN's key;
  * never reports "fetched from the expected host" as any part of a pass;
  * writes nothing until the bytes it holds hash to the claimed digest.

That last one is why the download goes to a temporary file first. A partial or
wrong download that lands on the destination has replaced a known-absent file
with an unknown-present one, which is strictly worse than not running: absent is
a state the checker understands and reports, and wrong is the only state that
fails.

ABSENT IS VALID, AND `--require` IS WHERE IT STOPS BEING VALID. A clone with
none of these files is a working clone; the checks that need them skip and say
so. Running this tool is therefore optional, and it is a no-op when everything
is present and matching.

But a GATE is not a clone. `--require <pin>` says that after this run every
fetched row of that pin must be on disk, and exits non-zero otherwise --
because the alternative is a green build that ran half of itself. The two
artefacts here are not alike in this: the tile pyramid is 141 MB of near-field
detail whose checks skip and say so, and the fixture binary is the artefact the
client exists to display, read by 1,526 of the suite's checks. Absence of the
first is a clone; absence of the second is a gate that did not run.

WHAT MADE THIS NECESSARY. Decision 948 moved the fixture binary out of the tree
and onto a release asset, and neither gate learned to bring it back. CI was red
for thirty commits over four days on 38 failing checks that were one missing
file, and the failure did not name the file where anyone was looking -- it
named `band.bare_fraction gave 0 values` thirty-eight times.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path
from typing import Optional, Sequence

ROOT = Path(__file__).resolve().parents[1]
PINS = ("contract/PIN", "assets/fixture/PIN", "assets/terrain/PIN",
        "assets/terrain/tiles/PIN", "assets/terrain/layers/PIN",
        "assets/contours/PIN", "assets/detail/PIN",
        "assets/dressing/PIN",
        "assets/dressing/da6-compact/PIN",
        "assets/dressing/ga-1503010406/PIN",
        "assets/dressing/ga-1504000507/PIN",
        "assets/dressing_massing/PIN",
        "assets/dressing_massing/ga-1503010406/PIN",
        "assets/dressing_massing/ga-1504000507/PIN",
        "assets/dressing_massing/da6-compact/PIN",
        "assets/dressing_renders/da6-compact/PIN",
        "assets/dressing_renders/ga-1503010406/PIN",
        "assets/dressing_renders/ga-1504000507/PIN",
        "assets/dressing_readout/ga-1503010406/PIN",
        "assets/dressing_readout/ga-1504000507/PIN",
        "assets/dressing_readout/da6-compact/PIN",
        "assets/dressing_dem/city/PIN",
        "assets/dressing_dem/ga-1504000507/PIN",
        "assets/war/4c9fa8d461174ddf/PIN",
        "assets/aftermath/4c9fa8d461174ddf/PIN",
        "assets/dressing_pins/PIN")
#: ⚠ THE WAR'S AND THE AFTERMATH'S PINS ARE THE EIGHTH EDIT A NEW FETCHED
#: DIRECTORY NEEDS, AND `unlisted_pins()` IS WHAT SAID SO. `tools/verify.sh`'s
#: own comment records GA-4 item 3e's finding as "THREE edits, not one"; this
#: window counted seven -- the .gitignore rule, verify.sh's allow pattern, its
#: `ls-files` list, BOTH of its control lists, its `--require` call, and the pin
#: itself -- and STILL missed this list. The fetch refused both pins by name on
#: the first attempt, which is the whole reason that guard exists: a pin the
#: transport does not name fetches nothing and no other step would have said so.
#: The count is recorded here because the next author will also believe their
#: list is complete.
#:
#: KEYED BY CHAIN AND NOT BY DRESSING, unlike every entry above: the war is run
#: over a ground chain, and its four basin-wide files belong to no dressing. The
#: two directories are separate because the two generators are, and because both
#: emit `tiles.<dressing_id>.jsonl` -- so one directory could hold only one of
#: each pair unless staging renamed a file it was also pinning.
#: `assets/dressing/PIN` IS THE CATALOGUE CONTRACT'S, one level above the
#: per-dressing directories because one contract serves every dressing (§25
#: backlog 765, decision 2177).
#:
#: ⚠ IT FETCHES SOMETHING NOW, AND THE SENTENCE HERE USED TO SAY IT DID NOT.
#: It read: *"It is listed here while it still fetches NOTHING: the file is not
#: emitted at this base, so the pin carries no `files` row and no `fetched`
#: block, exactly as `assets/detail/PIN` does."* That stopped being true at
#: GA-4 item 1, when the contract was staged and the pin gained its row. The
#: correction is left visible rather than deleted, because the paragraph below
#: predicted exactly this moment -- *the day a `fetched` block is added to a
#: pin nobody listed is the day an artefact goes missing in silence* -- and
#: this is the day arriving without incident, in a pin that was listed early
#: for that reason. That is the whole return on having listed it.
#:
#: `assets/dressing_massing/PIN` IS THE MASSING CONTRACT'S, on the same footing
#: and one level above its own per-dressing directories, which hold the check
#: tiles that judge the slice. The three check pins are SEPARATE from the three
#: dressings' pins on purpose: a reference that can travel with the thing it
#: checks is a control that cannot fail, which is why `dressing_renders` is a
#: separate pin from `dressing` and why these are separate too. Note that
#: `assets/dressing_massing/ga-1504000507/PIN` has NO dressing pinned beside it
#: anywhere in this tree -- its check tiles are self-contained, so the slice can
#: be exercised against them, and a whole-city derivation cannot.
#: `assets/detail/PIN` WAS MISSING FROM THE TUPLE UNTIL `unlisted_pins` BELOW
#: WENT LOOKING. It declares no `fetched` block -- its three files are
#: committed -- so it yields no rows and its absence changed nothing that ran.
#: It is listed anyway, because the tuple is meant to be the inventory of this
#: repo's pins and not of the fetched ones: the day a `fetched` block is added
#: to a pin nobody listed is the day an artefact goes missing in silence, and
#: that day would have arrived with no check to meet it.


def unlisted_pins(root: Path) -> list:
    """Every file named `PIN` in the tree that `PINS` above does not name.

    WHY THIS EXISTS. `PINS` IS HAND-WRITTEN, AND A PIN THAT IS NOT IN IT IS
    NOT MERELY UNFETCHED -- IT IS SILENTLY UNFETCHED. `main` walks `PINS` and
    nothing else, so an artefact whose pin was added to the tree without being
    added to this tuple produces no row, no fetch and no error; and when the
    tuple's rows are all present, the run prints a tally and exits 0. The
    failure mode is a clone that is missing an entire artefact while the
    transport reports success, which is the same shape of defect as the
    `no fetched artefacts declared` line below: AN ABSENCE READ AS A PASS.

    Measured: adding `assets/dressing/da6-compact/PIN` for decision 2129 was
    one tuple entry away from exactly that, and nothing in the gate would have
    said so -- which is why this function is called unconditionally rather
    than behind a flag.
    """
    found = sorted(str(q.relative_to(root)) for q in root.rglob("PIN")
                   if q.is_file() and ".git" not in q.parts)
    return [q for q in found if q not in PINS]


def sha256_file(p: Path) -> str:
    h = hashlib.sha256()
    with p.open("rb") as fh:
        for chunk in iter(lambda: fh.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


_ENV_IN_HOST = re.compile(r"\$\{([A-Za-z_][A-Za-z0-9_]*)\}")


def expand_host(value, pin_path: Path, field: str):
    """Substitute `${VAR}` in a host string from the environment.

    WHY NO ABSOLUTE PATH IS WRITTEN IN A PIN ANY MORE. A `host_base` naming a
    path under someone's home directory put that person's username into a
    PUBLIC repository -- in nineteen pins, and in every commit that carried
    them. Decision 972 already holds that the host is not authoritative, the
    sha256 being the whole of the check, so the host is precisely the field
    that may move; this is that one-field edit and it changes no digest.

    ⚠ IT REFUSES BY NAME RATHER THAN DEFAULTING. A default would be a guess
    at where someone keeps their artefacts: it would fetch from the wrong place
    or, worse, find nothing and report nothing missing -- the
    absence-read-as-a-pass shape this repository keeps meeting. An unset
    variable is a refusal naming the variable and the pin.
    """
    if not value:
        return value
    missing = sorted({m.group(1) for m in _ENV_IN_HOST.finditer(value)
                      if not os.environ.get(m.group(1))})
    if missing:
        raise SystemExit(
            "%s: `%s` reads %s from the environment and %s unset. Set it to the "
            "base your artefact host serves from, WITH NO TRAILING SLASH (a "
            "local host is a `file://` URL). Nothing is guessed: a default "
            "would fetch from the wrong place, or find nothing and report "
            "nothing missing."
            % (pin_path, field, ", ".join(missing),
               "it is" if len(missing) == 1 else "they are"))
    return _ENV_IN_HOST.sub(lambda m: os.environ[m.group(1)], value)


def wanted(pin_path: Path) -> list[dict]:
    """The fetched rows of one PIN, with everything needed to act on them.

    DECISION 972 -- `host_base`. A `fetched` block may carry a prefix that each
    row's key appends to; a row's own `host` wins where present; neither is
    still `no-host`, which is a valid clone rather than a failure.

    It exists because the one-field edit does not survive a multi-file
    artefact. Decision 948 rules that a move of hosting is a one-field edit
    changing no digest and therefore no contract -- and that was written
    against a one-file case. This function reads `host` per ROW, so an artefact
    of 496 files carries 496 absolute URLs and a host move costs 496 edits, at
    which point 948's ruled property does not weaken, it silently stops
    holding.

    THIS DOES NOT REOPEN WHERE `path` COMES FROM. The destination is still the
    pin's key and never the URL, and joining a prefix to the same key to build
    a URL is the opposite direction: one string produces the address, the key
    produces the file, and neither is derived from the other.
    """
    if not pin_path.exists():
        return []
    pin = json.loads(pin_path.read_text())
    digests = pin.get("files", {})
    fetched = pin.get("fetched") or {}
    block = fetched.get("files", {})
    base = expand_host(fetched.get("host_base"), pin_path, "host_base")
    out = []
    for name, meta in block.items():
        if name not in digests:
            # A fetched row with no digest is unactionable: there would be
            # nothing to verify the bytes against, and fetching unverifiable
            # bytes is the one thing this tool must not do.
            raise SystemExit(
                f"{pin_path}: `fetched` names {name} but `files` carries no sha256 "
                f"for it. The digest is the whole of the check, so a row without one "
                f"cannot be fetched at all.")
        host = expand_host(meta.get("host"), pin_path,
                           "fetched.files.%s.host" % name)
        if not host and base:
            host = base + name
        out.append({"pin": pin_path, "name": name,
                    "path": pin_path.parent / name,
                    "sha256": digests[name],
                    "bytes": meta.get("bytes"),
                    "host": host,
                    "host_from": ("row" if meta.get("host")
                                  else ("host_base" if base else None))})
    return out


def host_state(path: Path, want: str) -> str:
    """One row's staged bytes against its pinned digest: equal, MISMATCH or absent.

    THE WHOLE OF `--verify-hosts`, FACTORED OUT SO ITS CONTROL RUNS THE SAME
    CODE. A comparator exercised only by the thing it serves is a comparator
    nobody has seen fail.
    """
    if not path.is_file():
        return "absent"
    return "equal" if sha256_file(path) == want else "MISMATCH"


def git_tracked(path: Path) -> str:
    """"tracked", "untracked" or "unknown" -- AND UNKNOWN IS NOT UNTRACKED.

    ⚠ THE THREE-WAY ANSWER IS THE WHOLE POINT. `--refresh` overwrites a staged
    file, so the question it rests on is "does the repository hold a copy of
    these bytes". Reading an answer git did not give as "no" would make every
    environment where git cannot answer -- a plain export of the tree, a broken
    index, git absent from PATH -- into one where this tool silently overwrites
    files. 128 means COULD NOT TELL and is treated as tracked, which refuses.

    Exit 1 from `ls-files --error-unmatch` is specifically "no such path in the
    index". Outside a repository git exits 128 and a bad option 129, so 1 is a
    narrow enough signal to read as untracked and everything else is not.
    """
    try:
        done = subprocess.run(
            ("git", "-C", str(ROOT), "ls-files", "--error-unmatch", "--", str(path)),
            capture_output=True, text=True, timeout=30)
    except (OSError, subprocess.SubprocessError):
        return "unknown"
    if done.returncode == 0:
        return "tracked"
    if done.returncode == 1:
        return "untracked"
    return "unknown"


def refreshable(path: Path, enabled: bool) -> tuple:
    """(may_replace, the reason) -- the entire policy behind `--refresh`.

    ITS OWN FUNCTION SO IT CAN HAVE A CONTROL, and because the reason is
    printed either way: a refusal that does not say which of the three cases it
    is leaves the operator to guess between "I forgot the flag" and "git says
    the repo owns this file".

    ⚠ IT IS NOT CALLED UNLESS A ROW ACTUALLY MISMATCHES. Without that, a run
    over the 496-row artefact would invoke git 496 times to answer a question
    no row had raised -- and an ordinary run of this tool would start shelling
    out to git, which until this flag it never did.
    """
    if not enabled:
        return False, ("--refresh was not given, and a mismatch is reported "
                       "rather than repaired by default")
    state = git_tracked(path)
    if state == "tracked":
        return False, ("git tracks this path, so the REPOSITORY is the authority "
                       "for its bytes and a fetch must not overwrite it -- that "
                       "is a history question, not a fetching one")
    if state == "unknown":
        return False, ("git could not say whether this path is tracked, and an "
                       "answer git did not give is not permission to overwrite")
    return True, ("untracked, so under decision 948 the host is the only "
                  "authority for these bytes and the PIN says what they must "
                  "hash to")


def verify_hosts(rows: list, quiet: bool) -> int:
    """Compare every locally-hosted staged file with its pinned digest. Never writes.

    WHY THIS IS WORTH A SECOND. It is the same comparison a fetch makes, and
    until now only a ~12m20s gate showed it: `--require` proves the bytes the
    host is serving still hash to what the pins claim, but only as part of a
    full suite. Taken directly it costs under a second, so it can run at the
    moment of committing. It is the restage-in-place check and NOTHING MORE: it
    says the host still serves the bytes these pins were written against, and
    says nothing about whether a NEWER artefact exists upstream -- a successor
    arrives under a new filename and no digest here would move.

    ⚠ ABSENT IS NOT A FAILURE, matching this tool's own ruling: a clone with
    nothing fetched is valid, and `--require` is where absence stops being
    valid. Only a MISMATCH fails, because only a MISMATCH means the host and
    the pins disagree about bytes that exist.

    ⚠⚠ NO RESOLVED HOST PATH IS EVER PRINTED. A `host_base` under a home
    directory once put a username into this public repository, in nineteen
    pins; a log line does the same to anyone who pastes it. The pin and the key
    identify a row without the address, so that is all this prints.
    """
    tally = {"equal": 0, "MISMATCH": 0, "absent": 0}
    outside = []
    for r in rows:
        host = r.get("host") or ""
        if not host.startswith("file://"):
            outside.append((r["pin"].relative_to(ROOT).as_posix(), r["name"],
                            "no host" if not host else "host is not file://"))
            continue
        local = Path(urllib.parse.unquote(urllib.parse.urlparse(host).path))
        state = host_state(local, r["sha256"])
        tally[state] += 1
        if state == "MISMATCH":
            print("  MISMATCH %s :: %s -- the host serves bytes these pins were not "
                  "written against" % (r["pin"].relative_to(ROOT).as_posix(), r["name"]))
        elif state == "absent" and not quiet:
            print("  absent   %s :: %s (valid for a clone; --require is where it is not)"
                  % (r["pin"].relative_to(ROOT).as_posix(), r["name"]))
    print("staged bytes vs the PINNED digests (restage in place; NOT a check against "
          "upstream): %d equal, %d MISMATCH, %d absent"
          % (tally["equal"], tally["MISMATCH"], tally["absent"]))
    if outside:
        pins = sorted({o[0] for o in outside})
        print("  outside the check (%d row(s) in %d pin(s), fetched from elsewhere): %s"
              % (len(outside), len(pins), ", ".join(pins)))
    if tally["MISMATCH"]:
        return 1
    return 0


def fetch_one(row: dict, timeout: float, may_replace: bool = False) -> str:
    """Returns a one-word outcome; raises SystemExit on a verifiable failure.

    `may_replace` is the whole of what `--refresh` grants, and the CALLER
    decides it per row -- see `refreshable`. Defaulting it to False keeps every
    existing caller, including this file's own selftest, at the old behaviour.

    ⚠⚠ A REPLACEMENT NEVER DELETES THE DESTINATION FIRST, AND THAT MAKES THIS
    STRICTLY SAFER THAN THE MANUAL STEP IT REPLACES. The instruction this flag
    automates was "delete it and re-run", which has a window where the file is
    gone and the re-run can then fail -- an unreachable host, a wrong digest --
    leaving nothing at all. Here the bytes go to a temporary file, must hash to
    the PIN before anything moves, and then REPLACE the destination in one
    step. A refresh that fails for any reason leaves the mismatching file
    exactly as it was, which is a state the checker understands and reports.
    """
    dest, want = row["path"], row["sha256"]
    replacing = False
    if dest.exists():
        if sha256_file(dest) == want:
            return "matches"
        if not may_replace:
            return "MISMATCH"
        replacing = True
    if not row["host"]:
        return "no-host"
    # A destination three directories deep does not exist in a fresh clone.
    # Created here rather than by the caller: the path is the pin's key, so
    # the key is the only thing that decides which directories are made.
    dest.parent.mkdir(parents=True, exist_ok=True)
    tmp = None
    try:
        with urllib.request.urlopen(row["host"], timeout=timeout) as resp:
            fd, tmpname = tempfile.mkstemp(dir=str(dest.parent), prefix=".fetch-")
            tmp = Path(tmpname)
            with os.fdopen(fd, "wb") as out:
                while True:
                    chunk = resp.read(1 << 20)
                    if not chunk:
                        break
                    out.write(chunk)
    except (urllib.error.URLError, OSError) as exc:
        if tmp and tmp.exists():
            tmp.unlink()
        return f"unreachable ({exc.__class__.__name__})"
    got = sha256_file(tmp)
    if got != want:
        tmp.unlink()
        raise SystemExit(
            f"{row['name']}: the bytes at the host do not match the PIN.\n"
            f"    PIN claims  {want}\n"
            f"    downloaded  {got}\n"
            f"Nothing was written. The digest is authoritative and the host is not, "
            f"so this is the host being wrong rather than the PIN.")
    tmp.replace(dest)
    return "refreshed" if replacing else "fetched"


def missing_required(rows: list[dict], required: set) -> list[dict]:
    """Required rows whose bytes are not on disk.

    ITS OWN FUNCTION SO THAT IT CAN HAVE A CONTROL. Three cases and two of
    them are silent when wrong: a required row that is absent and not
    reported is the gate this whole flag exists to prevent, and a row that is
    reported when nobody required it turns every valid clone red.
    """
    return [r for r in rows
            if r["pin"].resolve() in required and not r["path"].exists()]


def selftest() -> int:
    """Exercise `host_base` against a pin that exists only for this check.

    IT IS A CHECK WITH A NEGATIVE CONTROL, not a demonstration. Decision 972's
    rule has three branches -- a row's own host wins, otherwise the base and
    the key, otherwise `no-host` -- and two of those are silent when wrong: a
    base that quietly loses to nothing fetches nothing, and a base that quietly
    beats a row's host fetches the wrong file and is caught only by the digest.
    So all three are asserted, and so is the property that no URL anywhere
    decides a destination path.
    """
    import tempfile as _tf
    problems = []
    with _tf.TemporaryDirectory() as d:
        pin = Path(d) / "PIN"
        pin.write_text(json.dumps({
            "files": {"a/one.png": "aa" * 32, "b/two.png": "bb" * 32,
                      "c/three.png": "cc" * 32},
            "fetched": {
                "host_base": "https://example.invalid/rel-1/",
                "files": {"a/one.png": {}, "b/two.png": {"host": "https://elsewhere/x.png"},
                          "c/three.png": {}},
            },
        }))
        rows = {r["name"]: r for r in wanted(pin)}
        if rows["a/one.png"]["host"] != "https://example.invalid/rel-1/a/one.png":
            problems.append("host_base did not join the key: %s" % rows["a/one.png"]["host"])
        if rows["b/two.png"]["host"] != "https://elsewhere/x.png":
            problems.append("a row's own host did not win over host_base")
        if rows["b/two.png"]["host_from"] != "row":
            problems.append("the row's host is not reported as the row's")
        # THE PATH IS THE KEY AND NEVER THE URL. `b/two.png` is hosted at
        # `x.png` under another origin; if a URL ever decided a destination
        # this is the row that would land in the wrong place.
        if rows["b/two.png"]["path"] != pin.parent / "b/two.png":
            problems.append("a destination was derived from a URL: %s"
                            % rows["b/two.png"]["path"])

        pin.write_text(json.dumps({"files": {"a/one.png": "aa" * 32},
                                   "fetched": {"files": {"a/one.png": {}}}}))
        rows = {r["name"]: r for r in wanted(pin)}
        if rows["a/one.png"]["host"]:
            problems.append("a pin with no host_base and no row host produced a URL anyway")
        if fetch_one(rows["a/one.png"], 1.0) != "no-host":
            problems.append("no host is not reported as no-host")

        # `--require`'S THREE CASES, against a pin whose files do not exist.
        here = pin.parent.resolve()
        rows_list = wanted(pin)
        if missing_required(rows_list, {here / "PIN"}):
            pass
        else:
            problems.append("a required row that is absent was not reported missing")
        if missing_required(rows_list, set()):
            problems.append("a row nobody required was reported missing, so every valid "
                            "clone would fail")
        (pin.parent / "a").mkdir(parents=True, exist_ok=True)
        (pin.parent / "a" / "one.png").write_bytes(b"")
        if missing_required(rows_list, {here / "PIN"}):
            problems.append("a required row that is PRESENT was reported missing")

        # `--refresh`'S THREE CASES, AND THE MIDDLE ONE IS THE WHOLE REASON THE
        # POLICY IS A FUNCTION. A file is planted that exists and does NOT hash
        # to its pin -- the exact state the flag exists for.
        #
        # ⚠ TWO OF THESE THREE ARE SILENT WHEN WRONG. A policy that wrongly
        # permits overwrites a file nobody asked it to touch and the only trace
        # is bytes that now match; a policy that wrongly refuses just leaves the
        # old instruction working. Only the refusals are visible, so the
        # PERMITTING case is asserted too, in both directions.
        planted = pin.parent / "a" / "one.png"      # exists, empty; the pin wants "aa"*32
        if fetch_one(rows["a/one.png"], 1.0) != "MISMATCH":
            problems.append("a planted file that does not hash to its pin was not "
                            "reported MISMATCH, so the flag's whole premise is wrong")
        if refreshable(planted, False)[0]:
            problems.append("a replacement was permitted with --refresh OFF, so the "
                            "default would silently overwrite")
        # UNKNOWN: this path is outside the repository, so git cannot answer for
        # it. The answer must be a refusal and NOT a permission.
        if refreshable(planted, True)[0]:
            problems.append("git could not answer for a path outside the repository and "
                            "that was read as PERMISSION to overwrite -- an unknown "
                            "answer must refuse")
        if git_tracked(planted) != "unknown":
            problems.append("a path outside the repository was classified %r rather than "
                            "unknown" % git_tracked(planted))
        # TRACKED: this very file. Must refuse, because the repository holds it.
        if refreshable(ROOT / "tools" / "fetch_artefacts.py", True)[0]:
            problems.append("a TRACKED path was permitted for replacement, so a fetch "
                            "could overwrite a file the repository is the authority for")
        if git_tracked(ROOT / "tools" / "fetch_artefacts.py") != "tracked":
            problems.append("this file is not classified as tracked, so the tracked "
                            "branch is never exercised and the check above proves nothing")
        # UNTRACKED: a path inside the repository that git does not know. Nothing
        # is created for this -- the policy does not ask whether a file exists,
        # which is `fetch_one`'s question, so a name suffices.
        probe = ROOT / ".fetch-artefacts-selftest-untracked-probe"
        if git_tracked(probe) != "untracked":
            problems.append("an untracked path inside the repository was classified %r, "
                            "so the only PERMITTING branch is never reached and every "
                            "refusal above would pass vacuously" % git_tracked(probe))
        if not refreshable(probe, True)[0]:
            problems.append("an untracked path was REFUSED, so --refresh could never "
                            "repair the one case it exists for")

        # `unlisted_pins` AGAINST A PLANTED PIN, AND ITS CONTROL. A walker that
        # found nothing would pass this check by doing nothing at all, so the
        # positive case is a pin deliberately planted at a path PINS does not
        # name, and the control is a pin at a path it DOES name: the first must
        # be reported and the second must not. One without the other is a
        # check that cannot fail.
        root = Path(d) / "tree"
        (root / "assets" / "planted").mkdir(parents=True, exist_ok=True)
        (root / "assets" / "planted" / "PIN").write_text("{}")
        if "assets/planted/PIN" not in unlisted_pins(root):
            problems.append("a pin at a path PINS does not name was NOT reported, so an "
                            "artefact could be added to the tree and fetched by nothing")
        (root / "contract").mkdir(parents=True, exist_ok=True)
        (root / "contract" / "PIN").write_text("{}")
        listed = unlisted_pins(root)
        if "contract/PIN" in listed:
            problems.append("a pin PINS DOES name was reported unlisted, so every clone "
                            "would fail the check")
        if sorted(listed) != ["assets/planted/PIN"]:
            problems.append("the unlisted walk reported %r, not the planted pin alone"
                            % sorted(listed))

    # THE ONE-BYTE CONTROL FOR `--verify-hosts`. A digest comparison that has
    # never been seen to fail is the shape this repository keeps meeting, so the
    # planted change is ONE BYTE AT THE SAME LENGTH: a different size would also
    # trip a length check, and then the digest would not be what was proved.
    with tempfile.TemporaryDirectory() as td:
        f = Path(td) / "staged.bin"
        f.write_bytes(b"abc")
        good = sha256_file(f)
        if host_state(f, good) != "equal":
            problems.append("host_state did not report equal on identical bytes")
        f.write_bytes(b"abd")
        if host_state(f, good) != "MISMATCH":
            problems.append("host_state did not report MISMATCH on a ONE-BYTE change, so "
                            "--verify-hosts cannot be relied on to notice a restage")
        f.unlink()
        if host_state(f, good) != "absent":
            problems.append("host_state did not report absent for a missing file, so a "
                            "clone would read as a failure")

    for p in problems:
        print(f"  SELFTEST: {p}", file=sys.stderr)
    print("  fetch selftest: %s" % ("FAILED" if problems else "host_base, row override and "
                                    "no-host all behave; no URL decides a path; --require "
                                    "reports an absent required row and only that; an "
                                    "unlisted pin is reported and a listed one is not; the host comparator reports equal, MISMATCH on one byte, and absent; "
                                    "a mismatching file is reported MISMATCH, and --refresh is "
                                    "REFUSED with the flag off, REFUSED for a git-tracked path, "
                                    "REFUSED when git cannot tell, and PERMITTED only for an "
                                    "untracked one"))
    return 1 if problems else 0


def main(argv: Optional[Sequence[str]] = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[1])
    ap.add_argument("--timeout", type=float, default=60.0)
    ap.add_argument("--list", action="store_true",
                    help="report what would be fetched and exit without network")
    ap.add_argument("--selftest", action="store_true",
                    help="check decision 972's three branches against a synthetic pin")
    ap.add_argument("--quiet", action="store_true",
                    help="tally only; a multi-file artefact makes a per-row log unreadable")
    ap.add_argument("--verify-hosts", action="store_true",
                    help="compare every locally-hosted staged file with its pinned "
                         "digest and exit; writes nothing and fetches nothing. The "
                         "restage-in-place check, in under a second.")
    ap.add_argument("--refresh", action="store_true",
                    help="replace a staged file that MISMATCHES its PIN, and ONLY "
                         "where git does not track it. Without this a mismatch is "
                         "reported and nothing is written. Never deletes first: the "
                         "replacement is a verified temporary file moved into place, "
                         "so a failed refresh leaves the old bytes untouched.")
    ap.add_argument("--require", action="append", default=[], metavar="PIN",
                    help="fail unless every fetched row of this pin is present afterwards. "
                         "For a gate, where an absent artefact is a run that did not happen "
                         "rather than a valid clone.")
    a = ap.parse_args(argv)
    if a.selftest:
        return selftest()

    # BEFORE ANY FETCH, because an artefact missing from the tuple cannot be
    # reported by a step that only walks the tuple.
    stray = unlisted_pins(ROOT)
    if stray:
        print("these pins exist in the tree and PINS does not name them, so nothing "
              "fetches them and no other step would have said so:", file=sys.stderr)
        for q in stray:
            print(f"    {q}", file=sys.stderr)
        print("Add each to PINS in this file, or delete the pin.", file=sys.stderr)
        return 1

    required = set()
    for r in a.require:
        # Named by PIN PATH, not by file name, for the same reason a
        # destination is the pin's key: one place decides what belongs to
        # which artefact, and it is the pin.
        pin_path = (ROOT / r).resolve()
        if not pin_path.exists():
            print(f"--require names {r}, which is not a pin in this tree.", file=sys.stderr)
            return 1
        required.add(pin_path)

    rows = [r for p in PINS for r in wanted(ROOT / p)]
    if not rows:
        print("no fetched artefacts declared -- every vendored file is committed. "
              "This is a valid and expected state.")
        return 0

    if a.verify_hosts:
        return verify_hosts(rows, a.quiet)

    failed = False
    tally: dict[str, int] = {}
    for r in rows:
        if a.list:
            state = "present" if r["path"].exists() else "absent"
            if not a.quiet:
                print(f"  {r['name']}  {r['bytes'] or '?'} bytes  {state}  "
                      f"host={r['host_from'] or 'NOT SET'}")
            tally[state] = tally.get(state, 0) + 1
            continue
        outcome = fetch_one(r, a.timeout)
        why = ""
        # ⚠ THE POLICY IS CONSULTED ONLY ONCE A ROW HAS ACTUALLY MISMATCHED, so
        # an ordinary run never shells out to git and a 496-row artefact does
        # not ask a question no row raised. The second `fetch_one` re-hashes
        # the destination, which costs one hash on a path that is already a
        # fault being repaired.
        if outcome == "MISMATCH" and a.refresh:
            may, why = refreshable(r["path"], True)
            if may:
                outcome = fetch_one(r, a.timeout, may_replace=True)
        tally[outcome.split(" ")[0]] = tally.get(outcome.split(" ")[0], 0) + 1
        if not a.quiet or outcome not in ("matches", "fetched"):
            print(f"  {r['name']}: {outcome}")
        if outcome == "MISMATCH":
            failed = True
            print(f"      present but does not match its PIN. Not replaced: "
                  f"{why or 'the refresh policy was not consulted'}.")
            print(f"      Delete it and re-run, or pass --refresh where that is "
                  f"permitted; this tool will not overwrite a file it did not fetch.")
        elif outcome == "no-host":
            print(f"      absent and no host configured in {r['pin'].relative_to(ROOT)}. "
                  f"That is a valid clone -- checks needing it will skip and say so.")
    # A 496-row artefact makes a per-row log unreadable, so the tally is
    # printed whether or not the rows were. It reports OUTCOMES and never
    # hosts: "fetched from the expected host" is not part of any pass.
    print("  %d rows: %s" % (len(rows),
                             ", ".join(f"{n} {k}" for k, n in sorted(tally.items()))))

    # THE REQUIRED HALF, CHECKED AGAINST THE DISK AND NOT AGAINST THE OUTCOME.
    # A row can report `matches` and a row can report `unreachable`; what a
    # gate needs to know is whether the bytes are there now, which is one
    # question with one answer.
    missing = missing_required(rows, required)
    for r in missing:
        print(f"  REQUIRED AND ABSENT: {r['name']} ({r['pin'].relative_to(ROOT)})",
              file=sys.stderr)
    if missing:
        print(f"  {len(missing)} required file(s) could not be brought in. This is a gate "
              f"refusing to certify a tree it could not assemble, not a broken clone: "
              f"without them the checks that read them fail one by one and name the "
              f"symptom rather than the cause.", file=sys.stderr)
        failed = True
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
