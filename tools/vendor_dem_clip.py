#!/usr/bin/env python3
"""Vendor a settlement's DEM clip into a form Godot can read.

GA-4 item 4's surface needs the heights decision 2170's surface interpolates,
and the reference publishes them as a NumPy archive. Two things stand in the
way and neither is a matter of taste:

  * GODOT CANNOT READ `.npz`, so the grid has to arrive as something it can:
    a raw little-endian float32 blob plus a small JSON header.
  * `numpy` IS NOT INSTALLED in this lane's Python and no existing vendor tool
    imports it. It is not needed: an `.npz` is a ZIP of `.npy` members, and a
    `.npy` header is a short ASCII dict, so `zipfile` + `struct` suffice.
    ⚠ AND NO PICKLE. An object dtype is the only thing `.npy` needs pickle for,
    and it is REFUSED BY NAME here rather than loaded -- the clip's arrays are
    float32, float64 and uint8, so refusing costs nothing and closes the one
    path by which a data file could execute code.

⚠⚠ THE STAMP IS DROPPED, NOT FILTERED, AND THAT IS THE POINT OF THIS TOOL.
Each clip carries a `stamp` member: 1,429 bytes of JSON provenance naming a
simulation-repo tool path and the generator, source and basin metadata that
produced the clip -- decision 973 content, which may be FETCHED but must never
be committed or republished. (Its keys are not enumerated here: §25 backlog 741
holds at least one of them as a forbidden string.) This tool copies the five numeric facts the sampler
needs and nothing else. A FILTER WOULD HAVE TO BE KEPT CORRECT AS THE STAMP
GREW; AN OMISSION CANNOT GO WRONG. The same argument the manager made for one
list over a shell parser, one layer down.

The header carries NO CRS and NO provenance. The frame is the massing
contract's to state (EPSG:5070 by adding the tile's south-west corner), not
this artefact's, and a second claim about it here would be a second source.
"""
import argparse, ast, hashlib, json, struct, sys, zipfile
from pathlib import Path

NEEDED = ("z", "x0", "y0", "cell_x_m", "cell_y_m")


def read_member(zf: zipfile.ZipFile, name: str) -> dict:
    with zf.open(name) as f:
        if f.read(6) != b"\x93NUMPY":
            raise SystemExit(f"{name}: not a .npy member")
        major, _minor = struct.unpack("<BB", f.read(2))
        n = 2 if major == 1 else 4
        hlen = struct.unpack("<H" if major == 1 else "<I", f.read(n))[0]
        hdr = ast.literal_eval(f.read(hlen).decode("latin1").strip())
        descr = str(hdr["descr"])
        # ⚠ REFUSED BY NAME, not by exception: an object dtype is the only case
        # that would need pickle, and a vendor tool that unpickled a data file
        # would let the artefact run code in this lane.
        if "O" in descr:
            raise SystemExit(f"{name}: object dtype {descr!r} refused -- it would need pickle")
        if bool(hdr["fortran_order"]):
            raise SystemExit(f"{name}: Fortran order refused -- the blob is row-major")
        return {"descr": descr, "shape": tuple(hdr["shape"]), "raw": f.read()}


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("npz", type=Path)
    ap.add_argument("outdir", type=Path)
    a = ap.parse_args()

    src = a.npz.read_bytes()
    zf = zipfile.ZipFile(a.npz)
    members = {n[:-4] if n.endswith(".npy") else n: n for n in zf.namelist()}
    for want in NEEDED:
        if want not in members:
            raise SystemExit(f"the clip carries no `{want}` member: {sorted(members)}")

    z = read_member(zf, members["z"])
    if z["descr"] != "<f4":
        raise SystemExit(f"z is {z['descr']!r} and the blob is little-endian float32")
    if len(z["shape"]) != 2:
        raise SystemExit(f"z has shape {z['shape']} and a grid is two-dimensional")
    rows, cols = int(z["shape"][0]), int(z["shape"][1])
    if len(z["raw"]) != rows * cols * 4:
        raise SystemExit(f"z holds {len(z['raw'])} bytes for a {rows}x{cols} float32 grid")

    scalars = {}
    for name in ("x0", "y0", "cell_x_m", "cell_y_m"):
        m = read_member(zf, members[name])
        if m["descr"] != "<f8" or m["shape"] != ():
            raise SystemExit(f"{name} is {m['descr']!r}{m['shape']} and should be a float64 scalar")
        scalars[name] = struct.unpack("<d", m["raw"])[0]

    a.outdir.mkdir(parents=True, exist_ok=True)
    # THE BLOB: z's own bytes, copied and not re-encoded. ⚠ A re-encode through
    # floats would be a transform that could lose a bit pattern, and a NaN has
    # many: copying the bytes makes the vendored grid byte-equal to the source's,
    # which is what lets the test compare them as BYTES rather than as numbers.
    (a.outdir / "z.f32").write_bytes(z["raw"])
    header = {
        "_what": ("the shape and georeferencing of z.f32, a row-major little-endian float32 "
                  "grid. Carries the five numeric facts a sampler needs and nothing else."),
        "rows": rows,
        "cols": cols,
        "x0": scalars["x0"],
        "y0": scalars["y0"],
        "cell_x_m": scalars["cell_x_m"],
        "cell_y_m": scalars["cell_y_m"],
        "_y0_is_the_north_edge": ("rows run SOUTH from y0, which is why a sampler's row "
                                  "coordinate is (y0 - y) / cell_y_m and not (y - y0)."),
        "_no_crs_here": ("the frame is the massing contract's to state and not this "
                         "artefact's; a second claim about it here would be a second source."),
        "_stamp_dropped": ("the source .npz carries a `stamp` member of JSON provenance "
                           "naming a simulation-repo tool path and its generator. It is "
                           "DROPPED rather than filtered: a filter would have to be kept "
                           "correct as the stamp grew, and an omission cannot go wrong."),
        "source_npz_sha256": "sha256:" + hashlib.sha256(src).hexdigest(),
        "source_npz_bytes": len(src),
    }
    (a.outdir / "clip.json").write_text(json.dumps(header, indent=2, sort_keys=True) + "\n")
    print(f"vendored {a.npz.name}: {rows}x{cols} float32, {len(z['raw'])} bytes of z, "
          f"stamp dropped, source sha256 {header['source_npz_sha256'][7:19]}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
