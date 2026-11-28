#!/usr/bin/env python3
"""
check_format_specifiers.py -- the format characters GDScript does not have.

THE DEFECT THIS EXISTS FOR. GDScript's `%` operator supports only
`%s %c %d %o %x %X %f %%`. An `%e` or a `%g` is accepted by the PARSER and
FAILS AT RUNTIME: the substitution is abandoned, the raw format string is
printed with its placeholders intact, and the engine raises

    ERROR: String formatting error: unsupported format character.

Nothing in a test's own output inspects that, so a suite can report every check
passing while a line prints "%.2e m" to a log. In this tree it has been caught
only by `tools/verify.sh`'s engine-error filter, and only after the whole suite
had run.

IT HAS HAPPENED FOUR TIMES, with the remedy already written down in four
places -- `src/fixture/burn_edge.gd`, `src/ui/probe_panel.gd`,
`src/bench/seam_score.gd`, and a comment in `tests/run_headless.gd` written
after the second occurrence, about four hundred lines above the fourth. A fifth
written copy would be a fifth thing to not read in time. `CLAUDE.md`: care is
not the remedy. So this is a check.

THE REMEDY IT POINTS AT: `String.num_scientific(x)` for scientific notation,
or `%f`/`%s`.

WHY IT READS STRING LITERALS AND NOT LINES. The first cut of this scan, written
by hand at GA-4 item 4, put a SPACE in the flag character class and matched
ordinary prose -- "100% efficient" and worse -- so it reported noise and was
abandoned. And this file's own PROSE is full of `%e` and `%g`, as is every
comment that records the scar: a line-based grep would flag all of them. So the
scan extracts string LITERALS, tracking quotes and escapes, and looks only
inside those. Comments and code are not scanned at all.

A string literal that merely NAMES the specifier -- a message explaining this
defect -- is a false positive by construction. Those are listed in ALLOW below,
by exact file and line content, and the list is deliberately tiny: the point is
that there is almost never a reason for `%e` to appear inside a GDScript string.
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

DIRS = ["src", "tools", "tests"]

# `%` then GDScript-shaped flags/width/precision then an unsupported character.
# NO SPACE IN THE FLAG CLASS -- that is what ruined the hand-written first cut.
SPEC = re.compile(r"%[-+0]*[0-9]*(?:\.[0-9]+)?[eg]")

# Exact literal texts that may contain the specifier because they are ABOUT it.
ALLOW: set[str] = set()


def literals(text: str):
    """Yield (line_number, literal_text) for every string literal.

    Tracks `"`, `'` and triple quotes, and backslash escapes. Comments are
    skipped, which is the whole reason this is a parser and not a grep.
    """
    i, line, n = 0, 1, len(text)
    while i < n:
        c = text[i]
        if c == "\n":
            line += 1
            i += 1
            continue
        if c == "#":
            while i < n and text[i] != "\n":
                i += 1
            continue
        if c in "\"'":
            triple = text[i:i + 3] in ('"""', "'''")
            q = text[i:i + 3] if triple else c
            start_line = line
            i += len(q)
            buf = []
            while i < n:
                if text[i] == "\\" and i + 1 < n:
                    buf.append(text[i:i + 2])
                    if text[i + 1] == "\n":
                        line += 1
                    i += 2
                    continue
                if text.startswith(q, i):
                    i += len(q)
                    break
                if text[i] == "\n":
                    line += 1
                buf.append(text[i])
                i += 1
            yield start_line, "".join(buf)
            continue
        i += 1


def scan(root: Path) -> list[tuple[str, int, str]]:
    out = []
    for d in DIRS:
        for p in sorted((root / d).rglob("*.gd")):
            try:
                text = p.read_text(encoding="utf-8")
            except (OSError, UnicodeDecodeError):
                continue
            for ln, lit in literals(text):
                if lit in ALLOW:
                    continue
                m = SPEC.search(lit)
                if m:
                    out.append((str(p.relative_to(root)), ln, m.group(0)))
    return out


def selftest() -> int:
    """A POSITIVE CONTROL AND A NEGATIVE ONE. A scan that finds nothing proves
    nothing until it is shown finding something, and this one's whole risk is
    over-permissiveness -- so the negative control is the half that matters."""
    problems = []
    must_find = [
        ('print("%.2e m" % x)', "%.2e"),
        ('print("%e" % x)', "%e"),
        ('print("%g" % x)', "%g"),
        ('print("value %-10.3e done" % x)', "%-10.3e"),
    ]
    for src, want in must_find:
        hits = [SPEC.search(l).group(0) for _, l in literals(src) if SPEC.search(l)]
        if want not in hits:
            problems.append("did NOT find %s in %r (found %s)" % (want, src, hits))
    must_not = [
        '# a comment naming %e and %.2e and %g',          # comments are skipped
        'print("100% efficient")',                        # a space after % is not a flag
        'print("%d of %d" % [a, b])',                     # supported specifiers
        'print("%s %c %o %x %X %f %%" % v)',              # every supported one
        'print("grew 5% every year")',
        '## `String.num_scientific`, not `%g`',           # the remedy's own note
    ]
    for src in must_not:
        hits = [SPEC.search(l).group(0) for _, l in literals(src) if SPEC.search(l)]
        if hits:
            problems.append("FALSELY found %s in %r" % (hits, src))
    # the literal parser itself: a `#` inside a string is not a comment
    got = [l for _, l in literals('print("a # b %e")')]
    if got != ["a # b %e"]:
        problems.append("the literal parser mishandled a `#` inside a string: %r" % got)
    for p in problems:
        print("  format selftest: %s" % p)
    print("  format selftest: %s" % ("FAILED" if problems
                                     else "finds %e, %g and a flagged form; "
                                          "refuses comments, prose percentages and every "
                                          "supported specifier; a `#` inside a string stays "
                                          "in the string"))
    return 1 if problems else 0


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    if "--selftest" in sys.argv:
        return selftest()
    hits = scan(root)
    if not hits:
        print("ok -- no GDScript string literal carries %e or %g")
        return 0
    print("-- a GDScript string literal carries a format character the engine does not")
    print("   support. It parses, then FAILS AT RUNTIME and prints the placeholder:")
    for path, ln, spec in hits:
        print("     %s:%d  %s" % (path, ln, spec))
    print("   Use String.num_scientific(x), or %f, or %s.")
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
