# A synthetic catalogue contract

`catalogue_contract.json` here is **invented**. Every type name, year, era and damage state in it was
written by hand against [`contract/catalogue_contract_schema.json`](../../contract/catalogue_contract_schema.json).
Nothing in it came from the private repo's catalogue, and nothing in it is a guess at what that
catalogue holds.

**Why a fixture rather than the real file: there is no real file.** At this row's base
(`473a8c3d` in the simulation repo) `data/dressing/catalogue_contract.json` does not exist, and
`tools/dressing_catalogue.py` writes a single file that is not it. Emitting it is the humans lane's
row 10, and it is held until R-FR's launch is tagged, because the file lives under `data/dressing/`
— which R-FR's before-dry read freezes — and its digest moves every manifest. So **row 16's real
values arrive after this row ships**, and this fixture is what the reader is proved against until
then.

**The names are deliberately unmistakable.** `not-a-type-early`, `not-a-class`, `not-an-era-one`,
`not-a-state-one`: the same convention as `tests/session_fixture/unstepped/`, so that no reader of a
failure message can mistake a fixture value for a catalogue value, and so a grep for a real type name
never lands here. The years are 1000–1200, which is nowhere near the basin's arc (1877–2039), for the
same reason.

**What the three rows are for:**

| row | what it exercises |
|---|---|
| `not-a-type-early` | available from 1000, two era variants, the earliest beginning 1000 — the ordinary offered case, and the one that makes the construal check pass rather than skip |
| `not-a-type-late` | available from 1200 — the filtered case; a pin dated 1100 must not be offered it |
| `not-a-type-no-variants` | an **empty** `era_variants` — the construal check must SKIP this row, not fail it, because an absent witness is not a contradiction |

**What this fixture does not and cannot prove.** It proves the reader agrees with the schema. It
cannot prove the schema agrees with the emitter, because the emitter does not exist yet. That is the
exact boundary of a green gate on this row, and it is the same boundary
`tests/session_fixture/recorded/README.md` drew for the session reader — where the predicted bill
duly arrived on 2026-11-19 as §25 backlog 766, a legal session the reader refused. **A case I have
never seen is not a case that does not exist**, so the first emitted contract should be read against
this schema line by line before it is trusted, not merely fetched.

**The negative controls are not in this directory**, and that is on purpose. A contract carrying a
forbidden key, one that names no types, one whose `era_variants` contradict its `available_from` —
each is authored inside the test that needs it and written under `user://`, so that this committed
fixture stays a *valid* contract and cannot drift into being a bag of broken ones. The controls are
in `tests/run_headless.gd`.

## Amended at owner ruling 2317 — a fifth type, sized by rule

**`not-a-type-sized-by-rule` (available_from 1300, `footprint_m` `{"shape": "rule"}`)** is new. It
carries **neither `w_m` nor `l_m`**, because a footprint sized by rule names no rectangle: the client
seats it to the box of its own tiles (owner ruling 2317, §25 backlog 866), and before that branch
existed such a row reached the length guard meant for route classes and drew nothing at all.

⚠ **ITS `shape` IS THE ONE VALUE IN THIS DIRECTORY THAT IS NOT INVENTED, and the departure is the
point.** The other four rows carry `not-a-shape`, and `MassingFold.seat_for_feature` **dispatches on
the literal token `rule`** — so an invented token would exercise the branch's FALSE side only, which
those four rows already do. A vocabulary token the client branches on is not an authored value: no
type name, year, era or state is borrowed here, and the rule above (*a grep for a real type name never
lands here*) is untouched. The departure is recorded in the file itself as well, beside `_what`,
because a later reader tidying the fixture back toward *every value invented* would silently turn this
row's branch off.

⚠ **AND IT IS A FIXTURE, SO IT PROVES THE BRANCH AND NOT THE DATA.** No contract this tree fetches
carries a rule-sized row today, so the real reach of the branch arrives with the catalogue bump
(§25 backlog 877) and not with this row. What the suite can prove now is that such a row **loads**
through the real reader rather than being refused, and that the seat returns the tile box for it —
with the ordinary and the route-class paths unmoved beside it as controls.

## Amended at decision 2177 — a fourth type, and a manifest

**`not-a-type-retired` (available_from 1100, `available_to` 1150)** is new, and it is the only row that
carries a retirement bound. The other three carry `available_to: null` **explicitly**, which is what
every row of a real contract carries today (decision 2177 (b)); writing the null out rather than
omitting it keeps the tests from passing by accident on an absent field, and a separate test covers the
absent case on its own synthetic doc.

⚠ **THE RETIRED ROW EXISTS BECAUSE NO REAL FILE HAS ONE.** The upper bound is a check nothing emitted
can fail, so a fixture is the only place it can be exercised at all. That is a bound on what a green
suite proves here, not a claim about any catalogue — stated in the schema's
`_what_a_green_gate_here_means` as well, because it is the kind of limit that is only ever discovered
by someone who trusted the green.

**`manifest.json` is new, and it is why this fixture may exist at all.** Decision 2177 (c) rules the
contract fetched, verified against the digest in the manifest, and **never committed** — a second copy
would have no digest binding it to a dressing and would be *the copy the client's tests passed
against*. The same ruling allows a fixture **only if its test compares the fixture's digest with a
manifest's**, so `manifest.json` carries that digest in the form a real manifest uses:
`"sha256:<64 hex>"`, the prefix included because a bare-hex compare fails on format while the bytes are
identical.

⚠ **EDITING `catalogue_contract.json` BREAKS THE PAIR, AND THAT IS THE CHECK WORKING.** The digest is
of that file's exact bytes. Any edit must be followed by

```
shasum -a 256 tests/catalogue_contract_fixture/catalogue_contract.json
```

and the new hex written into `manifest.json`'s `contract_digest`, prefix and all. If the digest test
goes red, suspect this pair before suspecting anything else.

**The manifest's key is NOT a prediction.** No published source names the manifest's key for the
contract — heading 4.5 settles that the digest rides *beside the catalogue's*, which fixes the form and
not the spelling. `contract_digest` is this fixture's own label, and `CatalogueContract.digest_problem`
takes a value and looks no key up, so when the emitter names the key, one call site learns it and
nothing here changes.
