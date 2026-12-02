class_name CitySelection
extends RefCounted

## §25 backlog 813 — WHICH SETTLEMENT AND WHICH YEAR, for both scenes.
##
## 813 asks that the 3D view choose the settlement and the year "as the explorer
## chooses them". `explorer.tscn` and `main.tscn` are SEPARATE SCENES -- the
## explorer is not a node inside the 3D scene -- so that cannot mean reading the
## explorer's state. It has to mean sharing the rule rather than copying it, and
## the manager ruled (E) that way.
##
## ⚠⚠ THE TWO RULES LIVE HERE AND THE STATE DOES NOT. Each scene keeps its own
## session, its own span and its own year; what they share is the CLAMP and the
## MANIFEST CHECK. Had the 3D view re-read the manifest itself, that would be a
## second copy of the one rule this item exists to stop copying -- just at a
## different level than the arrays.
##
## ⚠ THE EXPLORER'S BEHAVIOUR DOES NOT CHANGE, which is the condition this was
## ruled under. Both functions are the explorer's own lines moved, not rewritten:
## the clamp is `clampi(y, lo, hi)` and the refusal keeps its wording to the
## letter, because that sentence is what a person reads when their clone and
## their session disagree.


## The chosen pair, for a holder that wants one. Neither field is authoritative
## over a scene's own: this is a value, not a controller.
var dressing_id := ""
var year := 0
var refusal := ""


## THE CLAMP. The span is the caller's, because it is not the same question in
## the two scenes: the explorer's runs to the session's current year and grows
## and shrinks with it (`_span_lo`/`_span_hi`), while a view of a committed
## dressing has the committed span. Taking the span as an argument is what lets
## one clamp serve both without either knowing about the other's session.
static func clamp_year(y: int, lo: int, hi: int) -> int:
    return clampi(y, lo, hi)


## THE MANIFEST CHECK, returning the refusal or "" for none.
##
## ⚠ AN EMPTY `fetched` IS NOT A MISMATCH. A clone that has fetched no manifest
## field has nothing to disagree with, and treating absence as disagreement would
## refuse every tree that has not run `tools/fetch_artefacts.py` -- which is a
## different failure with a different message. The explorer's `want != ""` guard
## said this and it is kept.
static func mismatch_refusal(session_dressing_id: String, fetched: String) -> String:
    if fetched == "" or session_dressing_id == fetched:
        return ""
    return ("This session was opened against dressing %s and this clone has fetched "
            + "%s. A tile is an index into a lattice, so drawing one city's tiles at "
            + "another's centres would place a city that never existed.")\
            % [session_dressing_id, fetched]


## Choose, applying both rules. False means refused, and `refusal` says why.
func choose(session_dressing_id: String, fetched: String, y: int, lo: int, hi: int) -> bool:
    refusal = mismatch_refusal(session_dressing_id, fetched)
    if refusal != "":
        return false
    # ⚠ THE DRESSING IS THE SESSION'S AND NOT THE MANIFEST'S. They agree by the
    # line above, so either would do today -- and if the guard is ever relaxed,
    # the session is the thing the pins and folds were written against.
    dressing_id = session_dressing_id
    year = clamp_year(y, lo, hi)
    return true


func is_refused() -> bool:
    return refusal != ""
