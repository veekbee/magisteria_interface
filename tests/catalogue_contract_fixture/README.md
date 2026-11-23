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
