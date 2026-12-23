#!/usr/bin/env python3
"""TIDEWATCH procedural ship generator (offline).

Builds low-poly, watertight meshes for original, fictional ship classes from a
data spec, writes one OBJ (+MTL) per class with one named object per piece,
a JSON manifest with pivots, a Luau config, and PNG previews.

Coordinates (studs, 1 stud = 0.28 m), Roblox convention:
  +X = starboard, +Y = up, -Z = forward (bow).  Origin = hull reference point
  (midship, on the centreline, at the waterline).  Waterline is y = 0.
Spec positions are given as (starboard, up, forward); mesh z = -forward.

Usage:  python3 shipgen.py [outdir]      (default: parent folder of tools/)
"""
from __future__ import annotations

import json
import math
import os
import sys

import numpy as np

M = 1 / 0.28  # metres -> studs

# --------------------------------------------------------------------------
# Palettes (original). Roles map to colours; the renderer recolours by role.
# --------------------------------------------------------------------------
PALETTES = {
    "TIDEWATCH": {  # navy-blue faction (BLUE)
        "hull": "#1E2F4A", "deck": "#4A5560", "super": "#B9C2CC",
        "trim": "#8C98A6", "metal": "#5E6873", "glass": "#18222C",
        "funnelcap": "#1A1A1C", "barrel": "#3C434B", "helipad": "#3A4048",
        "team": "#3FD0FF",
    },
    "CORVANE": {  # charcoal / rust faction (RED)
        "hull": "#2B2B2E", "deck": "#4D4844", "super": "#6E6A66",
        "trim": "#9C3B26", "metal": "#55504C", "glass": "#141414",
        "funnelcap": "#9C3B26", "barrel": "#3A3633", "helipad": "#45403C",
        "team": "#FF7A2F",
    },
}
SEA = "#2E4F57"


def hex2rgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])


# --------------------------------------------------------------------------
# Mesh container
# --------------------------------------------------------------------------
class Mesh:
    def __init__(self):
        self.v: list = []
        self.f: list = []  # triangles (i, j, k)

    def add(self, verts, tris, inside=None):
        """Append triangles; orient each so its normal points away from
        `inside` (a point, or a callable(face_centre)->point)."""
        base = len(self.v)
        verts = np.asarray(verts, float)
        self.v.extend(verts.tolist())
        for (a, b, c) in tris:
            pa, pb, pc = verts[a], verts[b], verts[c]
            n = np.cross(pb - pa, pc - pa)
            if np.linalg.norm(n) < 1e-12:
                continue
            centre = (pa + pb + pc) / 3
            ip = inside(centre) if callable(inside) else (inside if inside is not None else verts.mean(0))
            if np.dot(n, centre - ip) < 0:
                b, c = c, b
            self.f.append((base + a, base + b, base + c))
        return self

    def extend(self, other: "Mesh"):
        base = len(self.v)
        self.v.extend(other.v)
        self.f.extend([(a + base, b + base, c + base) for a, b, c in other.f])
        return self

    def transformed(self, R=None, t=(0, 0, 0)):
        out = Mesh()
        V = np.asarray(self.v, float)
        if R is not None:
            V = V @ np.asarray(R).T
        V = V + np.asarray(t, float)
        out.v = V.tolist()
        out.f = list(self.f)
        return out

    @property
    def tris(self):
        return len(self.f)

    def arrays(self):
        return np.asarray(self.v, float), np.asarray(self.f, int)


def rot_y(deg):
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    # yaw clockwise seen from above (heading convention): forward (-Z) -> +X at 90.
    return np.array([[c, 0, -s], [0, 1, 0], [s, 0, c]])


def rot_x(deg):
    """Pitch: positive raises a -Z pointing barrel (muzzle goes up)."""
    a = math.radians(deg)
    c, s = math.cos(a), math.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])


# --------------------------------------------------------------------------
# Primitives (all closed and convex -> orient against their centroid)
# --------------------------------------------------------------------------
def frustum_box(cx, cy, cz, wb, lb, wt, lt, h, top_dz=0.0, top_dx=0.0):
    """Box from bottom centre (cx,cy,cz); bottom w x l, top w x l, height h.
    l runs along Z. top_dz shifts the top along +Z (aft)."""
    b = [(cx + sx * wb / 2, cy, cz + sz * lb / 2) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    t = [(cx + top_dx + sx * wt / 2, cy + h, cz + top_dz + sz * lt / 2) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    V = b + t
    quads = [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    tris = []
    for a, b_, c, d in quads:
        tris += [(a, b_, c), (a, c, d)]
    return Mesh().add(V, tris)


def box(cx, cy, cz, w, l, h):
    return frustum_box(cx, cy, cz, w, l, w, l, h)


def cylinder(p0, p1, r0, r1=None, n=12):
    """Closed (optionally tapered) cylinder between points p0 and p1."""
    r1 = r0 if r1 is None else r1
    p0, p1 = np.asarray(p0, float), np.asarray(p1, float)
    ax = p1 - p0
    L = np.linalg.norm(ax)
    ax = ax / L
    tmp = np.array([0, 1, 0]) if abs(ax[1]) < 0.9 else np.array([1, 0, 0])
    u = np.cross(ax, tmp); u /= np.linalg.norm(u)
    w = np.cross(ax, u)
    V = []
    for i in range(n):
        a = 2 * math.pi * i / n
        d = math.cos(a) * u + math.sin(a) * w
        V.append(p0 + r0 * d)
    for i in range(n):
        a = 2 * math.pi * i / n
        d = math.cos(a) * u + math.sin(a) * w
        V.append(p1 + r1 * d)
    V.append(p0); V.append(p1)
    c0, c1 = 2 * n, 2 * n + 1
    tris = []
    for i in range(n):
        j = (i + 1) % n
        tris += [(i, j, n + j), (i, n + j, n + i), (c0, j, i), (c1, n + i, n + j)]
    return Mesh().add(V, tris, inside=(p0 + p1) / 2)


def flat_disc(cx, cy, cz, r, h, n=20):
    return cylinder((cx, cy, cz), (cx, cy + h, cz), r, r, n)


# --------------------------------------------------------------------------
# Hull loft
# --------------------------------------------------------------------------
class HullShape:
    """Shape functions over t in [0,1] (0 = transom, 1 = stem)."""

    def __init__(self, L, B, D, F, bow_sheer=0.45, stern_w=0.82, flare=0.12, fine=0.55, entry_v=0.9):
        self.L, self.B, self.D, self.F = L, B, D, F
        self.bow_sheer, self.stern_w, self.flare, self.fine, self.entry_v = bow_sheer, stern_w, flare, fine, entry_v

    def z(self, t):  # mesh z (forward = -z)
        return -(t - 0.5) * self.L

    def t_of_forward(self, fwd):
        return fwd / self.L + 0.5

    def half_deck(self, t):
        if t < 0.1:
            f = self.stern_w + (1 - self.stern_w) * (t / 0.1)
        elif t <= self.fine:
            f = 1.0
        else:
            x = (t - self.fine) / (1 - self.fine)
            f = max(0.012, math.cos(x * math.pi / 2) ** 0.8)
        return self.B / 2 * f

    def sheer(self, t):
        bow = max(0.0, (t - 0.62) / 0.38) ** 1.6
        stern = max(0.0, (0.12 - t) / 0.12)
        return self.F * (1 + self.bow_sheer * bow + 0.06 * stern)

    def keel(self, t):
        fore = max(0.0, (t - 0.8) / 0.2) ** 1.4
        aft = max(0.0, (0.07 - t) / 0.07)
        return self.D * (1 - 0.88 * fore) * (1 - 0.3 * aft)

    def flare_at(self, t):
        return 0.03 + self.flare * max(0.0, (t - 0.5) / 0.5)

    def vee(self, t):  # exponent: small = U section, large = V section
        return 0.28 + self.entry_v * max(0.0, (t - 0.55) / 0.45) ** 1.3 + 0.25 * max(0.0, (0.12 - t) / 0.12)

    def rake(self, t):  # forward shift (studs) of the stem top relative to the keel
        return 0.05 * self.L * max(0.0, (t - 0.8) / 0.2) ** 1.5

    def deck_height_at_forward(self, fwd):
        return self.sheer(min(1.0, max(0.0, self.t_of_forward(fwd))))

    def half_deck_at_forward(self, fwd):
        return self.half_deck(min(1.0, max(0.0, self.t_of_forward(fwd))))


def build_hull(hs: HullShape, stations=44):
    ts = np.concatenate([np.linspace(0, 0.85, int(stations * 0.7)), np.linspace(0.85, 1.0, stations - int(stations * 0.7) + 1)[1:]])
    q_under = [0.12, 0.3, 0.55, 0.8, 1.0]
    q_over = [0.5, 1.0]
    rings = []
    for t in ts:
        z = hs.z(t)
        hd = hs.half_deck(t)
        hw = hd * (1 - hs.flare_at(t))
        d = hs.keel(t)
        s = hs.sheer(t)
        e = hs.vee(t)
        right = []
        for q in q_under:
            right.append((hw * q ** e, -d + d * q, z))
        for q in q_over:
            right.append((hw + (hd - hw) * q, s * q, z))
        ring = [(0.0, -d, z)] + right + [(-x, y, zz) for (x, y, zz) in reversed(right)]
        rk = hs.rake(t)
        ring = [(x, y, zz - rk * (y + d) / (s + d)) for (x, y, zz) in ring]
        rings.append(ring)
    n = len(rings[0])
    V, tris = [], []
    for r in rings:
        V.extend(r)
    for i in range(len(rings) - 1):
        a0, b0 = i * n, (i + 1) * n
        for j in range(n):
            k = (j + 1) % n
            tris += [(a0 + j, a0 + k, b0 + k), (a0 + j, b0 + k, b0 + j)]
    # caps: transom (first ring) and stem (last ring) fans, oriented against
    # the hull centre (robust for the raked, tilted stem cap)
    cap_tris = []
    for ridx in (0, len(rings) - 1):
        ring = np.asarray(rings[ridx])
        c = len(V)
        V.append(tuple(ring.mean(0)))
        base = ridx * n
        for j in range(n):
            cap_tris.append((c, base + j, base + (j + 1) % n))

    zmin, zmax = hs.z(1.0) - hs.rake(1.0), hs.z(0.0)

    def inside(centre):
        z = float(np.clip(centre[2], zmin + 1.0, zmax - 1.0))
        z = z + (1.0 if centre[2] < 0 else -1.0)  # nudge toward midship
        t = min(1.0, max(0.0, -z / hs.L + 0.5))
        return np.array([0.0, (hs.sheer(t) - hs.keel(t)) / 2, z])

    # The loft winding is consistent by construction, so orient it ONCE using a
    # midship side face (unambiguous), instead of per-face heuristics that fail
    # on the raked stem where sections are tiny.
    mesh = Mesh()
    mesh.v = [tuple(p) for p in V]
    Vn0 = np.asarray(V, float)
    mid = len(rings) // 2
    a_, b_, c_ = tris[2 * (mid * n + 3)]
    nrm = np.cross(Vn0[b_] - Vn0[a_], Vn0[c_] - Vn0[a_])
    flip = np.dot(nrm, (Vn0[a_] + Vn0[b_] + Vn0[c_]) / 3 - inside((Vn0[a_] + Vn0[b_] + Vn0[c_]) / 3)) < 0
    mesh.f = [(a, c, b) if flip else (a, b, c) for (a, b, c) in tris]
    # re-add only the cap triangles with a hull-centre inside point (shared vertex list)
    Vn = np.asarray(V, float)
    centre = np.array([0.0, (hs.F - hs.D) / 2, 0.0])
    for (a, b_, c) in cap_tris:
        pa, pb, pc = Vn[a], Vn[b_], Vn[c]
        nrm = np.cross(pb - pa, pc - pa)
        if np.linalg.norm(nrm) < 1e-12:
            continue
        if np.dot(nrm, (pa + pb + pc) / 3 - centre) < 0:
            b_, c = c, b_
        mesh.f.append((a, b_, c))
    return mesh, ts


def build_deck(hs: HullShape, ts, inset=0.7, thick=0.35):
    rings = []
    for t in ts[:-2]:
        z = hs.z(t)
        hd = max(0.05, hs.half_deck(t) - inset)
        s = hs.sheer(t)
        z = z - hs.rake(t)
        rings.append([(hd, s - 0.05, z), (hd, s + thick, z), (-hd, s + thick, z), (-hd, s - 0.05, z)])
    V, tris = [], []
    n = 4
    for r in rings:
        V.extend(r)
    for i in range(len(rings) - 1):
        a0, b0 = i * n, (i + 1) * n
        for j in range(n):
            k = (j + 1) % n
            tris += [(a0 + j, a0 + k, b0 + k), (a0 + j, b0 + k, b0 + j)]
    for ridx in (0, len(rings) - 1):
        base = ridx * n
        tris += [(base, base + 1, base + 2), (base, base + 2, base + 3)]

    # consistent winding: orient once from the midship top face, caps vs centroid
    Vn = np.asarray(V, float)
    mesh = Mesh(); mesh.v = [tuple(p) for p in V]
    mid = len(rings) // 2
    loft = tris[: 2 * n * (len(rings) - 1)]
    caps = tris[2 * n * (len(rings) - 1):]
    a_, b_, c_ = loft[2 * (mid * n + 1)]  # top face (ring edge 1->2 is the top)
    nrm = np.cross(Vn[b_] - Vn[a_], Vn[c_] - Vn[a_])
    flip = nrm[1] < 0
    mesh.f = [(a, c, b) if flip else (a, b, c) for (a, b, c) in loft]
    centre = Vn.mean(0)
    for (a, b_, c) in caps:
        nrm = np.cross(Vn[b_] - Vn[a], Vn[c] - Vn[a])
        cc = (Vn[a] + Vn[b_] + Vn[c]) / 3
        mesh.f.append((a, c, b_) if np.dot(nrm, cc - centre) < 0 else (a, b_, c))
    return mesh


# --------------------------------------------------------------------------
# Components
# --------------------------------------------------------------------------
def gunhouse_mesh(size, barrels, barrel_len, barrel_r, slope=0.35):
    """Return (base_mesh, barrels_mesh, trunnion) in mount-local coords.
    Mount local: origin = base pivot on deck, facing -Z (rest)."""
    w, l, h = size
    base = flat_disc(0, 0, 0, w * 0.42, h * 0.35, n=16)  # barbette ring
    base.extend(frustum_box(0, h * 0.3, 0.06 * l, w, l, w * 0.82, l * (1 - slope), h * 0.7, top_dz=l * slope * 0.45))
    trunnion = np.array([0.0, h * 0.62, -l * 0.42])
    bm = Mesh()
    bm.extend(box(0, trunnion[1] - h * 0.22, trunnion[2] - 0.4, w * 0.55, 1.4, h * 0.44))  # mantlet
    spacing = w * 0.24
    for i in range(barrels):
        x = (i - (barrels - 1) / 2) * spacing
        p0 = trunnion + np.array([x, 0, -0.6])
        p1 = trunnion + np.array([x, 0, -0.6 - barrel_len])
        bm.extend(cylinder(p0, p1, barrel_r * 1.15, barrel_r * 0.85, n=10))
    return base, bm, trunnion


def missile_box_mesh(size, tilt=30):
    w, l, h = size
    base = flat_disc(0, 0, 0, w * 0.35, 0.8, n=14)
    base.extend(box(0, 0.8, 0, w * 0.3, w * 0.3, h * 0.35))
    trunnion = np.array([0.0, 0.8 + h * 0.35, 0.0])
    lb = box(0, -h * 0.3, 0, w, l, h * 0.6)
    # tilt launcher around trunnion so the front (-Z) rises
    lb = lb.transformed(R=rot_x(tilt), t=trunnion)
    for i, x in enumerate((-w * 0.25, w * 0.25)):
        cap = box(x, -h * 0.2, -l / 2 - 0.2, w * 0.4, 0.4, h * 0.4).transformed(R=rot_x(tilt), t=trunnion)
        lb.extend(cap)
    return base, lb, trunnion


def torpedo_mesh(tubes=3, tube_len=18.0, r=0.9):
    base = flat_disc(0, 0, 0, 3.2, 1.2, n=14)
    trunnion = np.array([0.0, 2.2, 0.0])
    bm = Mesh()
    for i in range(tubes):
        x = (i - (tubes - 1) / 2) * (2 * r + 0.5)
        bm.extend(cylinder(trunnion + [x, 0, tube_len * 0.4], trunnion + [x, 0, -tube_len * 0.6], r, r, n=10))
    bm.extend(box(0, 1.2, 0, tubes * (2 * r + 0.5) + 0.6, 3.0, 1.0))
    return base, bm, trunnion


def pd_mesh(r=2.4):
    base = flat_disc(0, 0, 0, r * 1.05, 1.2, n=14)
    base.extend(cylinder((0, 1.2, 0), (0, 1.2 + r * 1.3, 0), r, r * 0.55, n=14))
    trunnion = np.array([0.0, 1.2 + r * 0.8, -r * 0.6])
    bm = cylinder(trunnion, trunnion + [0, 0, -r * 2.2], 0.35, 0.3, n=8)
    bm.extend(box(0, trunnion[1] - 0.6, trunnion[2], 1.2, 1.2, 1.2))
    return base, bm, trunnion


def vls_mesh(cols, rows, cell=2.6):
    w, l = cols * cell + 1.0, rows * cell + 1.0
    m = box(0, 0, 0, w, l, 1.0)
    for i in range(cols):
        for j in range(rows):
            x = (i - (cols - 1) / 2) * cell
            z = (j - (rows - 1) / 2) * cell
            m.extend(box(x, 1.0, z, cell * 0.78, cell * 0.78, 0.25))
    return m


def crane_mesh(boom_len=40.0):
    m = cylinder((0, 0, 0), (0, 14, 0), 1.6, 1.3, n=10)
    m.extend(box(0, 12, 0.5, 3.4, 4.0, 3.0))
    m.extend(cylinder((0, 14, -1), (0, 26, -boom_len * 0.9), 0.7, 0.45, n=8))
    return m


def mast_mesh(h, yard=14.0, top=True):
    m = cylinder((0, 0, 0), (0, h, 0), 1.0, 0.5, n=10)
    m.extend(cylinder((-2.2, 0, 2.4), (0, h * 0.7, 0), 0.5, 0.4, n=6))
    m.extend(cylinder((2.2, 0, 2.4), (0, h * 0.7, 0), 0.5, 0.4, n=6))
    m.extend(box(0, h * 0.72, 0, yard, 0.8, 0.6))
    if top:
        m.extend(box(0, h * 0.82, 0, 3.6, 3.6, 3.0))
    return m


# --------------------------------------------------------------------------
# Class specs (original, fictional). Dimensions in metres unless _st.
# mount: id, kind, fwd (fraction of L from midship, +fore), stbd (fraction of
# half-beam), on ("deck" | block name), rest yaw (deg cw from bow), arc, elev.
# --------------------------------------------------------------------------
CLASSES = [
    {
        "id": "DD_HARROW", "name": "DD Harrow class", "role": "Destroyer", "hull": "HULL_118",
        "L": 118, "B": 13.0, "T": 4.2, "F": 5.0, "disp_t": 4600, "cruise": 9, "flank": 15, "turn_L": 3.5,
        "hp": 3200, "armour": {"belt": 15, "deck": 10, "citadel": 25, "turrets": 20},
        "shape": dict(bow_sheer=0.55, stern_w=0.80, flare=0.14, fine=0.5, entry_v=1.0),
        "blocks": [  # name, fwd_frac, len_m, width_frac_of_beam, h_m, stack_on, slope
            ("Bridge", 0.17, 16, 0.70, 4.2, None, 0.25),
            ("BridgeTop", 0.19, 9, 0.52, 3.0, "Bridge", 0.35),
            ("Midblock", -0.02, 24, 0.62, 3.6, None, 0.0),
            ("Aftblock", -0.20, 11, 0.55, 3.0, None, 0.0),
        ],
        "funnels": [(-0.03, 7, 0.36, 6.0, "Midblock")],
        "masts": [(0.13, 16.0, "BridgeTop")],
        "glass": ["Bridge"],
        "mounts": [
            {"id": "G1", "kind": "gun_medium", "fwd": 0.31, "stbd": 0, "on": "deck", "rest": 0, "arc": [-150, 150], "elev": [-5, 60]},
            {"id": "G2", "kind": "gun_medium", "fwd": -0.33, "stbd": 0, "on": "deck", "rest": 180, "arc": [30, 330], "elev": [-5, 60]},
            {"id": "T1", "kind": "torpedo", "fwd": -0.13, "stbd": 0.42, "on": "deck", "rest": 90, "arc": [45, 135], "elev": [0, 0]},
            {"id": "T2", "kind": "torpedo", "fwd": -0.13, "stbd": -0.42, "on": "deck", "rest": 270, "arc": [225, 315], "elev": [0, 0]},
            {"id": "M1", "kind": "missile_box", "fwd": -0.255, "stbd": 0, "on": "deck", "rest": 0, "arc": [-170, 170], "elev": [30, 30]},
            {"id": "P1", "kind": "pd", "fwd": 0.19, "stbd": 0.0, "on": "BridgeTop", "rest": 0, "arc": [-160, 160], "elev": [-10, 85], "dz": -2.5},
            {"id": "P2", "kind": "pd", "fwd": -0.20, "stbd": 0.0, "on": "Aftblock", "rest": 180, "arc": [20, 340], "elev": [-10, 85]},
        ],
        "team_marker": ("forecastle", 0.40),
    },
    {
        "id": "FF_WREN", "name": "FF Wren class", "role": "Frigate", "hull": "HULL_96",
        "L": 96, "B": 12.0, "T": 3.8, "F": 4.6, "disp_t": 3300, "cruise": 9, "flank": 14.5, "turn_L": 3.8,
        "hp": 2500, "armour": {"belt": 10, "deck": 8, "citadel": 18, "turrets": 12},
        "shape": dict(bow_sheer=0.5, stern_w=0.86, flare=0.12, fine=0.52, entry_v=0.9),
        "blocks": [
            ("Bridge", 0.13, 15, 0.78, 4.4, None, 0.3),
            ("BridgeTop", 0.14, 8, 0.55, 2.8, "Bridge", 0.35),
            ("Hangar", -0.13, 20, 0.86, 5.2, None, 0.0),
        ],
        "funnels": [(-0.02, 6, 0.40, 5.0, None)],
        "masts": [(0.08, 18.0, "Bridge")],
        "glass": ["Bridge"],
        "helipad": (-0.36, 22),
        "mounts": [
            {"id": "G1", "kind": "gun_small", "fwd": 0.34, "stbd": 0, "on": "deck", "rest": 0, "arc": [-150, 150], "elev": [-5, 70]},
            {"id": "V1", "kind": "vls", "fwd": 0.235, "stbd": 0, "on": "deck", "rest": 0, "arc": [0, 360], "elev": [90, 90], "cells": (4, 2)},
            {"id": "P1", "kind": "pd", "fwd": -0.15, "stbd": 0, "on": "Hangar", "rest": 180, "arc": [20, 340], "elev": [-10, 85]},
        ],
        "team_marker": ("helipad", -0.36),
    },
    {
        "id": "PC_SKERRY", "name": "PC Skerry class", "role": "Corvette", "hull": "HULL_58",
        "L": 58, "B": 8.5, "T": 2.6, "F": 3.4, "disp_t": 650, "cruise": 12, "flank": 20, "turn_L": 3.0,
        "hp": 1100, "armour": {"belt": 4, "deck": 4, "citadel": 8, "turrets": 6},
        "shape": dict(bow_sheer=0.6, stern_w=0.9, flare=0.16, fine=0.48, entry_v=1.1),
        "blocks": [
            ("Bridge", 0.05, 13, 0.74, 3.4, None, 0.35),
            ("BridgeTop", 0.06, 6, 0.5, 2.2, "Bridge", 0.4),
        ],
        "funnels": [],
        "masts": [(0.03, 10.0, "BridgeTop")],
        "glass": ["Bridge"],
        "mounts": [
            {"id": "G1", "kind": "gun_small", "fwd": 0.30, "stbd": 0, "on": "deck", "rest": 0, "arc": [-145, 145], "elev": [-5, 70]},
            {"id": "T1", "kind": "torpedo2", "fwd": -0.28, "stbd": 0.38, "on": "deck", "rest": 120, "arc": [60, 150], "elev": [0, 0]},
            {"id": "T2", "kind": "torpedo2", "fwd": -0.28, "stbd": -0.38, "on": "deck", "rest": 240, "arc": [210, 300], "elev": [0, 0]},
        ],
        "team_marker": ("forecastle", 0.40),
    },
    {
        "id": "CG_BASTION", "name": "CG Bastion class", "role": "Cruiser", "hull": "HULL_172",
        "L": 172, "B": 19.0, "T": 6.5, "F": 6.8, "disp_t": 11500, "cruise": 8, "flank": 13, "turn_L": 4.2,
        "hp": 7800, "armour": {"belt": 60, "deck": 30, "citadel": 90, "turrets": 80},
        "shape": dict(bow_sheer=0.45, stern_w=0.84, flare=0.12, fine=0.55, entry_v=0.85),
        "blocks": [
            ("Bridge", 0.12, 26, 0.62, 6.0, None, 0.25),
            ("BridgeTop", 0.135, 14, 0.46, 4.0, "Bridge", 0.3),
            ("Tower", 0.14, 7, 0.30, 4.5, "BridgeTop", 0.2),
            ("Midblock", -0.04, 34, 0.56, 4.4, None, 0.0),
            ("Aftblock", -0.19, 14, 0.46, 4.0, None, 0.0),
        ],
        "funnels": [(0.0, 9, 0.30, 7.5, "Midblock"), (-0.08, 9, 0.30, 7.0, "Midblock")],
        "masts": [(-0.18, 18.0, "Aftblock")],
        "glass": ["Bridge", "BridgeTop"],
        "mounts": [
            {"id": "A", "kind": "gun_heavy", "fwd": 0.34, "stbd": 0, "on": "deck", "rest": 0, "arc": [-150, 150], "elev": [-5, 45]},
            {"id": "B", "kind": "gun_heavy", "fwd": 0.255, "stbd": 0, "on": "deck", "rest": 0, "arc": [-140, 140], "elev": [-5, 45], "raise": 3.2},
            {"id": "Y", "kind": "gun_heavy", "fwd": -0.335, "stbd": 0, "on": "deck", "rest": 180, "arc": [30, 330], "elev": [-5, 45]},
            {"id": "M1", "kind": "missile_box", "size": (14.0, 26.0, 8.0), "fwd": -0.03, "stbd": 0.66, "on": "deck", "rest": 60, "arc": [10, 170], "elev": [30, 30]},
            {"id": "M2", "kind": "missile_box", "size": (14.0, 26.0, 8.0), "fwd": -0.03, "stbd": -0.66, "on": "deck", "rest": 300, "arc": [190, 350], "elev": [30, 30]},
            {"id": "P1", "kind": "pd", "fwd": 0.06, "stbd": 0.62, "on": "deck", "rest": 90, "arc": [0, 180], "elev": [-10, 85]},
            {"id": "P2", "kind": "pd", "fwd": 0.06, "stbd": -0.62, "on": "deck", "rest": 270, "arc": [180, 360], "elev": [-10, 85]},
            {"id": "P3", "kind": "pd", "fwd": -0.15, "stbd": 0.62, "on": "deck", "rest": 90, "arc": [0, 180], "elev": [-10, 85]},
            {"id": "P4", "kind": "pd", "fwd": -0.15, "stbd": -0.62, "on": "deck", "rest": 270, "arc": [180, 360], "elev": [-10, 85]},
        ],
        "team_marker": ("forecastle", 0.43),
    },
    {
        "id": "AX_LANTERN", "name": "AX Lantern class", "role": "Support ship", "hull": "HULL_84",
        "L": 84, "B": 14.0, "T": 4.5, "F": 4.2, "disp_t": 3000, "cruise": 8, "flank": 8, "turn_L": 4.0,
        "hp": 2200, "armour": {"belt": 0, "deck": 0, "citadel": 5, "turrets": 0},
        "shape": dict(bow_sheer=0.35, stern_w=0.9, flare=0.08, fine=0.6, entry_v=0.6),
        "blocks": [
            ("Bridge", -0.30, 14, 0.86, 7.0, None, 0.15),
            ("BridgeTop", -0.31, 8, 0.6, 2.6, "Bridge", 0.25),
            ("HatchA", 0.10, 12, 0.6, 1.2, None, 0.0),
            ("HatchB", 0.27, 10, 0.55, 1.2, None, 0.0),
        ],
        "funnels": [(-0.38, 4, 0.32, 4.5, "Bridge")],
        "masts": [(0.42, 9.0, None)],
        "glass": ["Bridge"],
        "cranes": [(0.19, 0.5, 0), (0.0, -0.5, 180)],
        "mounts": [],
        "team_marker": ("forecastle", 0.40),
    },
    {
        "id": "AX_COURIER", "name": "AX Tern class", "role": "Courier", "hull": "HULL_40",
        "L": 40, "B": 6.72, "T": 2.14, "F": 2.4, "disp_t": 260, "cruise": 18, "flank": 22, "turn_L": 4.0,
        "hp": 600, "armour": {"belt": 0, "deck": 0, "citadel": 2, "turrets": 0},
        "shape": dict(bow_sheer=0.5, stern_w=0.92, flare=0.18, fine=0.45, entry_v=1.2),
        "blocks": [
            ("Bridge", 0.02, 10, 0.78, 2.8, None, 0.45),
            ("BridgeTop", 0.0, 5, 0.6, 1.4, "Bridge", 0.3),
        ],
        "funnels": [],
        "masts": [(-0.05, 6.0, "BridgeTop")],
        "glass": ["Bridge"],
        "mounts": [],
        "team_marker": ("forecastle", 0.32),
    },
]

MOUNT_KINDS = {
    # size (w, l, h) studs, barrels, barrel length, radius
    "gun_heavy": dict(size=(30.0, 34.0, 11.0), barrels=3, blen=48.0, br=1.25),
    "gun_medium": dict(size=(17.0, 21.0, 8.0), barrels=1, blen=30.0, br=1.0),
    "gun_small": dict(size=(12.0, 14.0, 6.0), barrels=1, blen=20.0, br=0.7),
}


# --------------------------------------------------------------------------
# Assembly
# --------------------------------------------------------------------------
def build_class(spec, palette_name="TIDEWATCH"):
    L, B, T, F = spec["L"] * M, spec["B"] * M, spec["T"] * M, spec["F"] * M
    hs = HullShape(L, B, T, F, **spec["shape"])
    pieces = []  # dict(name, role, mesh, pivot(model), mount?)

    hull, ts = build_hull(hs)
    pieces.append(dict(name="Hull", role="hull", mesh=hull))
    pieces.append(dict(name="Deck", role="deck", mesh=build_deck(hs, ts)))

    def deck_y(fwd):
        return hs.deck_height_at_forward(fwd) + 0.3

    tops = {}  # block name -> (top_y, fwd_centre)
    sup = Mesh(); glass = Mesh()
    for (name, ff, lm, wf, hm, on, slope) in spec["blocks"]:
        fwd = ff * L
        l, h = lm * M, hm * M
        w = wf * B
        y0 = tops[on][0] if on else deck_y(fwd)
        w = min(w, 2 * hs.half_deck_at_forward(fwd + l / 2) - 2, 2 * hs.half_deck_at_forward(fwd - l / 2) - 2) if not on else w
        top_dz = l * slope * 0.5  # slanted front: top shifted aft
        sup.extend(frustum_box(0, y0, -fwd, w, l, w * 0.94, l * (1 - slope), h, top_dz=top_dz))
        tops[name] = (y0 + h, fwd, w, l)
        if name in spec.get("glass", []):
            # dark window band near the top of the front face
            gz = -fwd - l / 2 + l * slope * 0.5 * 0.82
            glass.extend(box(0, y0 + h * 0.72, gz - 0.15, w * 0.86, 0.6, h * 0.16))
    pieces.append(dict(name="Superstructure", role="super", mesh=sup))
    if glass.tris:
        pieces.append(dict(name="BridgeGlass", role="glass", mesh=glass))

    fun = Mesh(); cap = Mesh()
    for (ff, lm, wf, hm, on) in spec.get("funnels", []):
        fwd = ff * L
        y0 = tops[on][0] if on else deck_y(fwd)
        l, w, h = lm * M, wf * B, hm * M
        fun.extend(frustum_box(0, y0, -fwd, w, l, w * 0.85, l * 0.8, h, top_dz=l * 0.25))
        cap.extend(box(0, y0 + h, -fwd + l * 0.25, w * 0.9, l * 0.85, 1.0))
    if fun.tris:
        pieces.append(dict(name="Funnel", role="metal", mesh=fun))
        pieces.append(dict(name="FunnelCap", role="funnelcap", mesh=cap))

    mast = Mesh()
    for (ff, hm, on) in spec.get("masts", []):
        fwd = ff * L
        y0 = tops[on][0] if on else deck_y(fwd)
        mast.extend(mast_mesh(hm * M, yard=min(B * 0.8, 16)).transformed(t=(0, y0, -fwd)))
    for (ff, sf, yaw) in spec.get("cranes", []):
        fwd = ff * L
        mast.extend(crane_mesh(B * 0.9).transformed(R=rot_y(yaw), t=(sf * B / 2, deck_y(fwd), -fwd)))
    if mast.tris:
        pieces.append(dict(name="Mast", role="trim", mesh=mast))

    if "helipad" in spec:
        ff, lm = spec["helipad"]
        fwd = ff * L
        hw = hs.half_deck_at_forward(fwd) * 2 - 3
        pad = box(0, deck_y(fwd), -fwd, hw, lm * M, 0.3)
        pieces.append(dict(name="Helipad", role="helipad", mesh=pad))

    # team marker: flat, highly visible from above
    kind, ff = spec["team_marker"]
    fwd = ff * L
    if kind == "helipad":
        y = deck_y(fwd) + 0.35
        mk = flat_disc(0, y, -fwd, min(B * 0.32, 22), 0.2, n=24)
        mk_inner = None
    else:
        y = deck_y(fwd) + 0.12
        hw = hs.half_deck_at_forward(fwd) * 2 - 3
        depth = max(4.0, min(9.0, L * 0.018))
        mk = box(0, y, -fwd, hw * 0.92, depth, 0.25)  # stripe across forecastle
        hw2 = hs.half_deck_at_forward(fwd - depth * 2.2) * 2 - 3
        mk.extend(box(0, y, -fwd + depth * 2.2, hw2 * 0.92, depth * 0.6, 0.25))
    # roof tile on the highest superstructure block: visible from any RTS angle
    tname = max(tops, key=lambda k: tops[k][0])
    ty, tf, tw, tl = tops[tname]
    mk.extend(box(0, ty, -tf + tl * 0.1, tw * 0.6, max(3.0, tl * 0.3), 0.25))
    pieces.append(dict(name="TeamMarker", role="team", mesh=mk))

    mounts_out = []
    for mt in spec["mounts"]:
        fwd = mt["fwd"] * L
        x = mt["stbd"] * B / 2
        if mt["on"] == "deck":
            y = deck_y(fwd)
        else:
            y = tops[mt["on"]][0]
        y += mt.get("raise", 0) * M if mt.get("raise") else 0
        fwd += mt.get("dz", 0) * M if mt.get("dz") else 0
        kind = mt["kind"]
        if kind in MOUNT_KINDS:
            k = MOUNT_KINDS[kind]
            base, bar, trun = gunhouse_mesh(k["size"], k["barrels"], k["blen"], k["br"])
            if mt.get("raise"):
                base.extend(flat_disc(0, -mt["raise"] * M, 0, k["size"][0] * 0.42, mt["raise"] * M, n=16))
        elif kind == "missile_box":
            base, bar, trun = missile_box_mesh(mt.get("size", (10.0, 20.0, 6.5)))
        elif kind in ("torpedo", "torpedo2"):
            base, bar, trun = torpedo_mesh(3 if kind == "torpedo" else 2, 12.0 if kind == "torpedo" else 10.0)
        elif kind == "pd":
            base, bar, trun = pd_mesh()
        elif kind == "vls":
            c, r = mt["cells"]
            base, bar, trun = vls_mesh(c, r), None, np.zeros(3)
        else:
            raise ValueError(kind)
        R = rot_y(mt["rest"])
        origin = np.array([x, y, -fwd])
        mounts_out.append(dict(spec=mt, pivot_yaw=origin, pivot_pitch=(R @ trun) + origin if bar is not None else None))
        pieces.append(dict(name=f"Mount_{mt['id']}_Base", role="super" if kind != "vls" else "metal",
                           mesh=base.transformed(R=R, t=origin), mount=mt["id"], pivot=origin.tolist(), axis="yaw",
                           local=base, rest=mt["rest"], origin=origin))
        if bar is not None:
            pieces.append(dict(name=f"Mount_{mt['id']}_Barrels", role="barrel", mesh=bar.transformed(R=R, t=origin),
                               mount=mt["id"], pivot=((R @ trun) + origin).tolist(), axis="pitch",
                               local=bar.transformed(t=-trun), trunnion=trun))
    return hs, pieces, mounts_out


# --------------------------------------------------------------------------
# Output
# --------------------------------------------------------------------------
def write_obj(path, pieces, palette):
    mtl_path = os.path.splitext(path)[0] + ".mtl"
    roles = sorted({p["role"] for p in pieces})
    with open(mtl_path, "w") as f:
        for r in roles:
            c = hex2rgb(palette[r])
            f.write(f"newmtl {r}\nKd {c[0]:.4f} {c[1]:.4f} {c[2]:.4f}\nKa 0 0 0\nKs 0.05 0.05 0.05\nd 1\nillum 1\n\n")
    with open(path, "w") as f:
        f.write("# TIDEWATCH procedural ship, units = studs, +X starboard, +Y up, -Z forward, waterline y=0\n")
        f.write(f"mtllib {os.path.basename(mtl_path)}\n")
        off = 1
        for p in pieces:
            V, F = p["mesh"].arrays()
            f.write(f"o {p['name']}\nusemtl {p['role']}\n")
            for v in V:
                f.write(f"v {v[0]:.4f} {v[1]:.4f} {v[2]:.4f}\n")
            for a, b, c in F:
                f.write(f"f {a + off} {b + off} {c + off}\n")
            off += len(V)


def write_glb(path, spec, pieces, palette):
    """glTF binary with a node hierarchy and pivots at node origins:
    <Class> -> Hull, Deck, ... (identity)
            -> Mounts -> <id> (translation = yaw pivot, rotation = rest yaw)
                         -> <id>_Base (mesh in mount-local coords)
                            -> <id>_Barrels (translation = trunnion; mesh relative to trunnion)
    One flat-colour PBR material per node (no textures needed)."""
    import trimesh
    from trimesh.visual.material import PBRMaterial
    from trimesh.visual import TextureVisuals

    def tm(mesh, role):
        V, F = mesh.arrays()
        c = hex2rgb(palette[role])
        mat = PBRMaterial(name=role, baseColorFactor=[float(c[0]), float(c[1]), float(c[2]), 1.0],
                          metallicFactor=0.15 if role in ("barrel", "metal", "funnelcap") else 0.0,
                          roughnessFactor=0.55 if role != "glass" else 0.15)
        m = trimesh.Trimesh(vertices=V, faces=F, process=False)
        m.visual = TextureVisuals(material=mat)
        return m

    def T(R=None, t=(0, 0, 0)):
        M4 = np.eye(4)
        if R is not None:
            M4[:3, :3] = R
        M4[:3, 3] = t
        return M4

    root = spec["id"]
    sc = trimesh.Scene(base_frame="world")
    sc.graph.update(frame_to=root, frame_from="world", matrix=np.eye(4))
    for p in pieces:
        if "mount" not in p:
            sc.add_geometry(tm(p["mesh"], p["role"]), node_name=p["name"], geom_name=p["name"], parent_node_name=root)
    sc.graph.update(frame_to="Mounts", frame_from=root, matrix=np.eye(4))
    for p in pieces:
        if "mount" in p and p["axis"] == "yaw":
            mid = p["mount"]
            sc.graph.update(frame_to=mid, frame_from="Mounts", matrix=T(rot_y(p["rest"]), p["origin"]))
            sc.add_geometry(tm(p["local"], p["role"]), node_name=f"{mid}_Base", geom_name=f"{mid}_Base",
                            parent_node_name=mid)
    for p in pieces:
        if "mount" in p and p["axis"] == "pitch":
            mid = p["mount"]
            nm = f"{mid}_Barrels"
            sc.add_geometry(tm(p["local"], p["role"]), node_name=nm, geom_name=f"{mid}_Barrels",
                            parent_node_name=f"{mid}_Base", transform=T(None, p["trunnion"]))
    sc.export(path)
    return sc


def mesh_checks(mesh: Mesh):
    V, F = mesh.arrays()
    # signed volume (divergence theorem)
    a, b, c = V[F[:, 0]], V[F[:, 1]], V[F[:, 2]]
    vol = np.einsum("ij,ij->i", a, np.cross(b, c)).sum() / 6
    # watertight: every edge shared by exactly two faces with opposite directions
    edges = {}
    for t in F:
        for i in range(3):
            e = (int(t[i]), int(t[(i + 1) % 3]))
            edges[e] = edges.get(e, 0) + 1
    # weld coincident vertices for the edge test
    keys = {tuple(np.round(v, 4)): i for i, v in enumerate(V)}
    remap = np.array([keys[tuple(np.round(v, 4))] for v in V])
    ed = {}
    for t in remap[F]:
        for i in range(3):
            e = (int(t[i]), int(t[(i + 1) % 3]))
            if e[0] == e[1]:
                continue
            ed[e] = ed.get(e, 0) + 1
    open_edges = sum(1 for (u, v), n in ed.items() if ed.get((v, u), 0) != n)
    return vol, open_edges


def class_record(spec, hs, pieces, mounts):
    L = spec["L"]
    rec = {
        "id": spec["id"], "name": spec["name"], "role": spec["role"], "hull": spec["hull"],
        "length_m": L, "beam_m": spec["B"], "draft_m": spec["T"], "freeboard_m": spec["F"],
        "length": round(L * M, 2), "beam": round(spec["B"] * M, 2), "draft": round(spec["T"] * M, 2),
        "disp_t": spec["disp_t"], "cruise_mps": spec["cruise"], "flank_mps": spec["flank"],
        "turnDiameter_m": round(spec["turn_L"] * L, 1), "turnDiameter": round(spec["turn_L"] * L * M, 1),
        "hp": spec["hp"], "armour": spec["armour"],
        "mounts": [], "pieces": [],
    }
    for m in mounts:
        s = m["spec"]
        p = m["pivot_yaw"]
        rec["mounts"].append({
            "id": s["id"], "kind": s["kind"],
            "pos": {"starboard": round(float(p[0]), 2), "up": round(float(p[1]), 2), "forward": round(float(-p[2]), 2)},
            "restYaw_deg": s["rest"], "arc_deg": s["arc"], "elev_deg": s["elev"],
            "pitchPivot": None if m["pivot_pitch"] is None else {
                "starboard": round(float(m["pivot_pitch"][0]), 2), "up": round(float(m["pivot_pitch"][1]), 2),
                "forward": round(float(-m["pivot_pitch"][2]), 2)},
        })
    for p in pieces:
        V, _ = p["mesh"].arrays()
        lo, hi = V.min(0), V.max(0)
        centre = (lo + hi) / 2
        entry = {"name": p["name"], "role": p["role"], "tris": p["mesh"].tris,
                 "bboxCentre": [round(float(x), 3) for x in centre],
                 "size": [round(float(x), 3) for x in (hi - lo)]}
        if "pivot" in p:
            piv = np.asarray(p["pivot"])
            entry.update(mount=p["mount"], axis=p["axis"], pivot=[round(float(x), 3) for x in piv],
                         pivotOffset=[round(float(x), 3) for x in (piv - centre)])
        rec["pieces"].append(entry)
    rec["tris_total"] = sum(p["mesh"].tris for p in pieces)
    return rec


# --------------------------------------------------------------------------
# Software rasteriser for previews (orthographic, z-buffer, back-face cull)
# --------------------------------------------------------------------------
def view_basis(kind):
    if kind == "iso":
        az, el = math.radians(35), math.radians(40)
        # camera sits at starboard-bow, above; d = direction camera looks along
        pos = np.array([math.sin(az) * math.cos(el), math.sin(el), -math.cos(az) * math.cos(el)])
        d = -pos
        up_hint = np.array([0, 1, 0])
    elif kind == "side":
        d = np.array([-1.0, 0, 0]); up_hint = np.array([0, 1, 0])
    else:  # top
        d = np.array([0, -1.0, 0]); up_hint = np.array([0, 0, -1])
    d = d / np.linalg.norm(d)
    right = np.cross(d, up_hint); right /= np.linalg.norm(right)
    up = np.cross(right, d)
    return d, right, up


def rasterise(tri_sets, kind, scale, W, H, centre=(0, 0, 0), bg=(0.86, 0.88, 0.9), water=True, sea_size=None):
    d, right, up = view_basis(kind)
    img = np.ones((H, W, 3)) * np.array(bg)
    zb = np.full((H, W), np.inf)
    light = np.array([0.45, 0.8, 0.35]); light /= np.linalg.norm(light)
    allV, allF, allC = [], [], []
    off = 0
    for V, F, cols in tri_sets:
        allV.append(V); allF.append(F + off); allC.append(cols); off += len(V)
    if water and kind != "side" and sea_size:
        s = sea_size
        Vw = np.array([[-s, 0, -s], [s, 0, -s], [s, 0, s], [-s, 0, s]], float)
        allV.append(Vw); allF.append(np.array([[0, 2, 1], [0, 3, 2]]) + off)
        allC.append(np.tile(hex2rgb(SEA), (2, 1))); off += 4
    V = np.vstack(allV) - np.asarray(centre)
    F = np.vstack(allF); C = np.vstack(allC)
    px = V @ right * scale + W / 2
    py = -(V @ up) * scale + H / 2
    pz = V @ d
    a, b, c = V[F[:, 0]], V[F[:, 1]], V[F[:, 2]]
    n = np.cross(b - a, c - a)
    nn = np.linalg.norm(n, axis=1, keepdims=True); nn[nn == 0] = 1
    n = n / nn
    vis = (n @ -d) > 1e-6
    shade = 0.42 + 0.58 * np.clip(n @ light, 0, 1) + 0.12 * np.clip(n[:, 1], 0, 1)
    under = (a[:, 1] + b[:, 1] + c[:, 1]) / 3 < -0.2
    for i in np.nonzero(vis)[0]:
        ia, ib, ic = F[i]
        xs = np.array([px[ia], px[ib], px[ic]]); ys = np.array([py[ia], py[ib], py[ic]]); zs = np.array([pz[ia], pz[ib], pz[ic]])
        x0, x1 = max(int(xs.min()), 0), min(int(xs.max()) + 1, W - 1)
        y0, y1 = max(int(ys.min()), 0), min(int(ys.max()) + 1, H - 1)
        if x0 > x1 or y0 > y1:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        den = (ys[1] - ys[2]) * (xs[0] - xs[2]) + (xs[2] - xs[1]) * (ys[0] - ys[2])
        if abs(den) < 1e-9:
            continue
        w0 = ((ys[1] - ys[2]) * (gx - xs[2]) + (xs[2] - xs[1]) * (gy - ys[2])) / den
        w1 = ((ys[2] - ys[0]) * (gx - xs[2]) + (xs[0] - xs[2]) * (gy - ys[2])) / den
        w2 = 1 - w0 - w1
        inside = (w0 >= -1e-6) & (w1 >= -1e-6) & (w2 >= -1e-6)
        z = w0 * zs[0] + w1 * zs[1] + w2 * zs[2]
        sub = zb[y0:y1 + 1, x0:x1 + 1]
        m = inside & (z < sub)
        if not m.any():
            continue
        col = C[i] * shade[i]
        if kind == "side" and under[i]:
            col = col * 0.55 + np.array([0.35, 0.08, 0.06]) * 0.45
        sub[m] = z[m]
        img[y0:y1 + 1, x0:x1 + 1][m] = np.clip(col, 0, 1)
    # simple depth-edge outline for RTS readability
    edge = np.zeros((H, W), bool)
    finite = np.isfinite(zb)
    zz = np.where(finite, zb, 1e9)
    for dy, dx in ((0, 1), (1, 0)):
        diff = np.abs(zz - np.roll(np.roll(zz, dy, 0), dx, 1))
        edge |= diff > 2.5
    edge &= finite | np.roll(finite, 1, 0) | np.roll(finite, 1, 1)
    img[edge] *= 0.35
    return (img * 255).astype(np.uint8)


def piece_trisets(pieces, palette):
    sets = []
    for p in pieces:
        V, F = p["mesh"].arrays()
        sets.append((V, F, np.tile(hex2rgb(palette[p["role"]]), (len(F), 1))))
    return sets


def save_png(arr, path, label=None):
    from PIL import Image, ImageDraw
    im = Image.fromarray(arr)
    if label:
        dr = ImageDraw.Draw(im)
        dr.text((10, 8), label, fill=(20, 20, 24))
    im.save(path)
    return im


# --------------------------------------------------------------------------
def luau_value(x, indent=1):
    pad = "\t" * indent
    if isinstance(x, dict):
        items = []
        for k, v in x.items():
            key = k if k.isidentifier() else f'["{k}"]'
            items.append(f"{pad}{key} = {luau_value(v, indent + 1)},")
        return "table.freeze({\n" + "\n".join(items) + "\n" + "\t" * (indent - 1) + "})"
    if isinstance(x, (list, tuple)):
        if all(isinstance(v, (int, float)) for v in x):
            return "table.freeze({ " + ", ".join(luau_value(v) for v in x) + " })"
        items = [f"{pad}{luau_value(v, indent + 1)}," for v in x]
        return "table.freeze({\n" + "\n".join(items) + "\n" + "\t" * (indent - 1) + "})"
    if isinstance(x, bool):
        return "true" if x else "false"
    if x is None:
        return "nil"
    if isinstance(x, str):
        return f'"{x}"'
    if isinstance(x, float):
        return f"{x:.4g}" if abs(x) < 1e5 else str(x)
    return str(x)


def write_luau(path, records):
    out = {}
    for r in records:
        out[r["id"]] = {
            "name": r["name"], "role": r["role"], "hull": r["hull"],
            "length_m": r["length_m"], "beam_m": r["beam_m"], "draft_m": r["draft_m"],
            "length": r["length"], "beam": r["beam"], "draft": r["draft"],
            "disp_t": r["disp_t"], "cruise_mps": r["cruise_mps"], "flank_mps": r["flank_mps"],
            "cruise_sps": round(r["cruise_mps"] * M, 3), "flank_sps": round(r["flank_mps"] * M, 3),
            "turnDiameter": r["turnDiameter"], "hp": r["hp"], "armour": r["armour"],
            "mounts": [{
                "id": m["id"], "kind": m["kind"],
                "starboard": m["pos"]["starboard"], "up": m["pos"]["up"], "forward": m["pos"]["forward"],
                "restYaw_deg": m["restYaw_deg"], "arcMin_deg": m["arc_deg"][0], "arcMax_deg": m["arc_deg"][1],
                "elevMin_deg": m["elev_deg"][0], "elevMax_deg": m["elev_deg"][1],
            } for m in r["mounts"]],
        }
    body = luau_value(out, 1)
    src = ("--!strict\n"
           "-- GENERATED by work/ships/tools/shipgen.py. Do not hand-edit; change the spec and regenerate.\n"
           "-- Units: studs unless suffixed (_m metres, _mps m/s, _t tonnes, _deg degrees). 1 stud = 0.28 m.\n"
           "-- Mount positions are (starboard, up, forward) studs from the hull reference point (midship, waterline).\n"
           "-- Yaw: degrees clockwise from the bow; an arc may wrap through the stern (min > 180 or max > 180).\n"
           "-- Fictional classes for TIDEWATCH; all numbers are game-tuning values, not real-world data.\n\n"
           "export type Mount = {\n\tid: string, kind: string, starboard: number, up: number, forward: number,\n"
           "\trestYaw_deg: number, arcMin_deg: number, arcMax_deg: number, elevMin_deg: number, elevMax_deg: number,\n}\n\n"
           f"return {body}\n")
    with open(path, "w") as f:
        f.write(src)


def main():
    root = sys.argv[1] if len(sys.argv) > 1 else os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    obj_dir = os.path.join(root, "obj"); prev = os.path.join(root, "previews")
    os.makedirs(obj_dir, exist_ok=True); os.makedirs(prev, exist_ok=True)
    records, built = [], []
    for spec in CLASSES:
        fac = "CORVANE" if spec["id"] == "CG_BASTION" else "TIDEWATCH"  # show both palettes in previews
        hs, pieces, mounts = build_class(spec, fac)
        for p in pieces:
            vol, open_e = mesh_checks(p["mesh"])
            assert p["mesh"].tris < 10000, (spec["id"], p["name"], p["mesh"].tris)  # Roblox per-mesh cap is 20,000
            if vol <= 0:
                raise SystemExit(f"{spec['id']}/{p['name']}: non-positive volume {vol}")
            if open_e:
                raise SystemExit(f"{spec['id']}/{p['name']}: {open_e} open/inconsistent edges")
        glb_dir = os.path.join(root, "glb"); os.makedirs(glb_dir, exist_ok=True)
        for pal in PALETTES:
            write_obj(os.path.join(obj_dir, f"{spec['id']}_{pal}.obj"), pieces, PALETTES[pal])
            write_glb(os.path.join(glb_dir, f"{spec['id']}_{pal}.glb"), spec, pieces, PALETTES[pal])
        rec = class_record(spec, hs, pieces, mounts)
        records.append(rec); built.append((spec, hs, pieces, fac))
        print(f"{spec['id']:12s} tris={rec['tris_total']:6d} max_piece={max(p['mesh'].tris for p in pieces):5d} pieces={len(pieces)}")
    with open(os.path.join(root, "ship_manifest.json"), "w") as f:
        json.dump({"units": "studs", "axes": "+X starboard, +Y up, -Z forward; waterline y=0", "classes": records}, f, indent=1)
    os.makedirs(os.path.join(root, "src", "shared", "Config"), exist_ok=True)
    write_luau(os.path.join(root, "src", "shared", "Config", "ShipClassesV2.luau"), records)

    # previews
    from PIL import Image, ImageDraw
    for spec, hs, pieces, fac in built:
        pal = PALETTES[fac]
        sets = piece_trisets(pieces, pal)
        L = hs.L
        for kind, W, H in (("iso", 1100, 700), ("side", 1200, 360), ("top", 1200, 360)):
            scale = (W * 0.8) / L if kind != "iso" else (W * 0.75) / L
            if kind == "top":
                # rotate so the bow points right for a wide image
                R = rot_y(-90)
                rs = [((V @ R.T), F, C) for V, F, C in sets]
            else:
                rs = sets
            arr = rasterise(rs, kind, scale, W, H, centre=(0, hs.F * 0.6 if kind != "top" else 0, 0), sea_size=L * 0.75)
            save_png(arr, os.path.join(prev, f"{spec['id']}_{kind}.png"), f"{spec['name']} ({spec['role']}) - {kind} - {fac}")
    # contact sheet: same scale, iso, both factions for the cruiser vs destroyer readability
    scale = 1.25  # px per stud
    tiles = []
    for spec, hs, pieces, fac in built:
        sets = piece_trisets(pieces, PALETTES[fac])
        W = int(hs.L * scale * 0.95) + 80
        H = int(hs.L * scale * 0.62) + 80
        arr = rasterise(sets, "iso", scale, W, H, centre=(0, hs.F * 0.6, 0), sea_size=hs.L * 0.75)
        tiles.append((spec, fac, Image.fromarray(arr)))
    Wt = max(t[2].width for t in tiles) * 3 + 40
    rows = [tiles[0:3], tiles[3:6]]
    Ht = sum(max(t[2].height for t in r) for r in rows) + 60
    sheet = Image.new("RGB", (Wt, Ht), (228, 230, 233))
    dr = ImageDraw.Draw(sheet)
    y = 30
    dr.text((10, 8), "TIDEWATCH fleet - same scale (1.25 px/stud), isometric RTS view, 35 deg azimuth / 40 deg pitch", fill=(10, 10, 10))
    for r in rows:
        x = 10
        for spec, fac, im in r:
            sheet.paste(im, (x, y))
            dr.text((x + 6, y + 6), f"{spec['name']}  {spec['L']} m  [{fac}]", fill=(10, 10, 10))
            x += im.width + 10
        y += max(t[2].height for t in r) + 10
    sheet.save(os.path.join(prev, "fleet_contact_sheet.png"))
    print("previews written")


if __name__ == "__main__":
    main()
