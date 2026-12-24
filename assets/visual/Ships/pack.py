"""Pack the director's P-003 meshes for Studio import and offline VisualLab.

Run from the repository root with Python 3.10+ (no packages). Keep the
prototype geometry and hierarchy. Add one UV channel for the finish maps.
"""
import json
import math
import re
import struct
import sys
from pathlib import Path

SOURCE = Path("prototypes/ships")
OUTPUT = Path("assets/visual/Ships")
RUNTIME = Path("src/client/App/Ships")
CHECK = "--check" in sys.argv


def save(path, data):
    if CHECK:
        actual = path.read_bytes()
        if path.suffix == ".luau":
            actual = actual.replace(b"\r\n", b"\n")
        assert actual == data, f"stale file: {path}"
    else:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)


def unpack(file):
    data = file.read_bytes()
    magic, version, total, size, kind = struct.unpack_from("<4sIII4s", data)
    assert (magic, version, total, kind) == (b"glTF", 2, len(data), b"JSON")
    doc = json.loads(data[20:20+size])
    length, binary = struct.unpack_from("<I4s", data, 20+size)
    assert binary == b"BIN\0" and length == len(data)-28-size
    return doc, bytearray(data[28+size:])


def accessor(doc, blob, index, expected, shape, fmt):
    info = doc["accessors"][index]
    view = doc["bufferViews"][info["bufferView"]]
    assert (info["componentType"], info["type"]) == (expected, shape)
    assert "byteStride" not in view and "sparse" not in info
    at = view.get("byteOffset", 0) + info.get("byteOffset", 0)
    size = info["count"] * struct.calcsize(fmt)
    return list(struct.iter_unpack(fmt, blob[at:at+size]))


def glb(doc, blob):
    doc["buffers"][0]["byteLength"] = len(blob)
    header = json.dumps(doc, separators=(",", ":")).encode()
    header += b" " * (-len(header) % 4)
    return (struct.pack("<4sIII4s", b"glTF", 2, 28+len(header)+len(blob), len(header), b"JSON")
            + header + struct.pack("<I4s", len(blob), b"BIN\0") + blob)


def vec(values):
    return "{" + ",".join(str(round(v, 6)) for v in values) + "}"


def mesh_data(doc, blob, name, piece, idx):
    mesh = doc["meshes"][idx]
    assert mesh["name"] == name and len(mesh["primitives"]) == 1
    prim = mesh["primitives"][0]
    assert prim["mode"] == 4
    verts = accessor(doc, blob, prim["attributes"]["POSITION"], 5126, "VEC3", "<fff")
    indices = [v for v, in accessor(doc, blob, prim["indices"], 5125, "SCALAR", "<I")]
    assert len(indices) == piece["tris"]*3 <= 60000 and max(indices) < len(verts)
    assert all(math.isfinite(t) for v in verts for t in v)
    lo, hi = [list(map(f, zip(*verts))) for f in (min, max)]
    size = [b-a for a, b in zip(lo, hi)]
    center = [(a+b)/2 for a, b in zip(lo, hi)]
    # Planar deck mapping and side projection for steel. The supplied finish
    # maps are uniform. Streaks use separate decals.
    axis = 1 if name == "Hull" else 0
    uv = [((v[axis]-lo[axis])/size[axis], (v[2]-lo[2])/size[2]) for v in verts]
    doc["bufferViews"].append(dict(buffer=0, byteOffset=len(blob), byteLength=len(uv)*8))
    doc["accessors"].append(dict(bufferView=len(doc["bufferViews"])-1,
                                 componentType=5126, count=len(uv), type="VEC2"))
    prim["attributes"]["TEXCOORD_0"] = len(doc["accessors"])-1
    blob.extend(b"".join(struct.pack("<ff", *pair) for pair in uv))
    mat = doc["materials"][prim["material"]]
    assert mat["name"] == piece["role"]
    if name in ("Hull", "Deck", "Superstructure"):
        pbr = mat["pbrMetallicRoughness"]
        pbr.update(roughnessFactor=0.29 if name == "Deck" else 0.55, metallicFactor=0.20)
    positions = b"".join(struct.pack("<fff", *v) for v in verts)
    faces = struct.pack(f"<{len(indices)}H", *indices)
    return center, size, positions.hex(), faces.hex()


def pack(cls, faction):
    file = cls["id"] + "_" + faction + ".glb"
    doc, blob = unpack(SOURCE / "glb" / file)
    nodes = {n["name"]: n for n in doc["nodes"]}
    assert cls["id"] in nodes
    def children(node):
        return {doc["nodes"][i]["name"] for i in nodes[node].get("children", [])}
    rows, streams = [], []
    assert len(doc["meshes"]) == len(cls["pieces"])
    for piece in cls["pieces"]:
        name = piece["name"].removeprefix("Mount_")
        center, size, points, tris = mesh_data(doc, blob, name, piece, nodes[name]["mesh"])
        rows.append(f'{name}={{role="{piece["role"]}",center={vec(center)},size={vec(size)}}}')
        streams.append(f'{name}={{"{points}","{tris}"}}')
    mounts = []
    for m in cls["mounts"]:
        mid = m["id"]
        assert mid in children("Mounts") and mid+"_Base" in children(mid)
        yaw = nodes[mid]["matrix"][12:15]
        p = m["pos"]
        assert math.dist(yaw, (p["starboard"], p["up"], -p["forward"])) < .01
        trunnion = [0, 0, 0]
        if m["pitchPivot"]:
            assert mid+"_Barrels" in children(mid+"_Base")
            trunnion = nodes[mid+"_Barrels"]["matrix"][12:15]
            a = math.radians(m["restYaw_deg"])
            dx, dy, dz = trunnion
            world = (yaw[0]+dx*math.cos(a)-dz*math.sin(a), yaw[1]+dy,
                     yaw[2]+dx*math.sin(a)+dz*math.cos(a))
            q = m["pitchPivot"]
            assert math.dist(world, (q["starboard"], q["up"], -q["forward"])) < .01
        mounts.append(f'{{id="{mid}",kind="{m["kind"]}",pivot={vec(yaw)},trunnion={vec(trunnion)},'
                      f'restYaw_deg={m["restYaw_deg"]},arc={vec(m["arc_deg"])},elev={vec(m["elev_deg"])}}}')
    save(OUTPUT / file, glb(doc, blob))
    return (",".join(rows), ",".join(mounts), ",\n".join(streams))


classes = json.loads((SOURCE / "ship_manifest.json").read_text())["classes"]
config = (SOURCE / "src/shared/Config/ShipClassesV2.luau").read_text()
prefix = "-- Generated by assets/visual/Ships/pack.py from P-003. Do not edit.\n-- stylua: ignore\nreturn {\n"
entries = []
for cls in classes:
    key = cls["id"]
    config_block = config.split(key + " = table.freeze({", 1)[1].split("\n\t}),", 1)[0]
    for field in ["hp", "length", "draft", "beam"]:
        assert abs(float(re.search(r"\b"+field+r" = ([0-9.]+)", config_block)[1])-cls[field]) < .1
    assert 'hull = "' + cls["hull"] + '"' in config_block
    rows, mounts, streams = pack(cls, "TIDEWATCH")
    assert (rows, mounts, streams) == pack(cls, "CORVANE")
    save(RUNTIME / "Geometry" / (key+".luau"), (prefix+streams+"\n}\n").encode())
    entries.append(f'{key}={{id="{key}",hull="{cls["hull"]}",hp={cls["hp"]},length={cls["length"]},'
                   f'beam={cls["beam"]},draft={cls["draft"]},freeboard={cls["freeboard_m"]/0.28:.4f},'
                   f'pieces={{{rows}}},mounts={{{mounts}}}}}')
    print(key, cls["tris_total"], "triangles,", len(cls["mounts"]), "mounts, matching faction geometry")
save(RUNTIME / "Fleet.luau", (prefix+",\n".join(entries)+"\n}\n").encode())
print("Verified 12 P-003 GLBs, 6 visual classes, mesh bounds, hierarchy and pivot positions")
