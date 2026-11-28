# magisteria_interface

The Godot client for the **magisteria** Colorado River Basin world simulation. Code, scenes and
build machinery live here. **The design corpus does not.**

## Layout

```
contract/     the vendored artefact and its pin
src/          GDScript — contract loader, terrain, fixture, UI
src/percept/    the bundle: what one observer is given about one moment, and the
                producer that stands in for the simulation by handing over the
                fixture unchanged
src/transducer/ everything that consumes a bundle and reads no artefact behind
                one. Membership is the path, the gate scans it, and
                src/transducer/transducer.gd says what is outside it and why
src/probe/      development instruments — the instance probe and the percept
                readout. A view of data this client holds whole, exempt by that
                context; against a live wire they are absent by construction
scenes/       Godot scenes
assets/       the vendored artefacts and M5's families; see assets/README.md for what commits
measurements/ numbers measured here rather than vendored — see measurements/README.md
tools/        the contract check, the vendoring tools, and the Blender, benchmark and
              screenshot machinery — see tools/screenshot.sh, which photographs the running
              app because the headless suite cannot see the screen, tools/audit.sh,
              which takes one named shot per milestone claim, and
              tools/measure_scatter.sh, which prices M5's scatter in the scene that draws
              it, and tools/measure_bands.sh, which prices distance-banded density schedules
tests/        headless GDScript tests, no framework
```

## Fetched artefacts, and the one variable you must set

Large artefacts are not committed (decision 948); they arrive through
`tools/fetch_artefacts.py`, which reads each `PIN` and verifies the bytes
against the sha256 the pin records. A clone without them is a working clone.

Each pin's `fetched.host_base` is **environment-derived**:

```
export MAGISTERIA_ARTEFACT_HOST=file:///path/to/artefact_host   # no trailing slash
python3 tools/fetch_artefacts.py --quiet --require assets/fixture/PIN
```

`MAGISTERIA_ARTEFACT_HOST` is the base your host serves from, **with no
trailing slash**; a local host is a `file://` URL. The pin appends its own
subdirectory and each row's key.

**If it is unset, the fetcher refuses and names it.** It does not fall back to
a default, because a default would be a guess at where you keep your artefacts:
it would fetch from the wrong place, or find nothing and report nothing
missing. The host is not authoritative in any case — the sha256 in the pin is
the whole of the check, so moving your host is this one setting and changes no
digest and no contract (decision 972).

`tools/verify.sh` refuses any committed file carrying an absolute path under an
account's home directory, which is why this is a variable and not a path in a
pin.

## License

MIT — see `LICENSE`. Permissive by intent: this is a transducer, and the project's interest is in
as many of them existing as possible.

## No addons, of any kind

No third-party terrain plugins — a plugin's asset pipeline fights the ruled export formats. No
test framework either: `godot --headless --script` with hand-rolled asserts covers the loader and
the inspector. Revisit only if the test surface grows enough to justify the version coupling.
