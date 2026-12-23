# 13 — Ship models: classes, meshes, import and LOD

Rev. P-003 draft, 23 Dec 2026. Written by the ship-models worker for the director's review.

All ships are **original and fictional**. The class names, silhouettes and numbers are game-tuning values, not data about any real ship or weapon. The meshes are generated, so to change a ship you edit the spec in `tools/shipgen.py` and regenerate. Never hand-edit a mesh.

## 1. What is in this folder

| Path | What it is |
|---|---|
| `tools/shipgen.py` | Generator: hull loft, parts, OBJ/MTL, **glTF binary (.glb)**, manifest, Luau config, previews. Run `python3 tools/shipgen.py` (needs numpy, Pillow, trimesh) |
| `glb/<CLASS>_<FACTION>.glb` | **Recommended import format.** One file per class and faction palette, with the full node hierarchy and pivots |
| `obj/<CLASS>_<FACTION>.obj` + `.mtl` | Fallback. Same geometry, flat (no hierarchy); pivots are listed in the manifest |
| `ship_manifest.json` | Per piece: triangle count, bbox centre, size, pivot, `pivotOffset`, mount id, axis |
| `src/shared/Config/ShipClassesV2.luau` | Pure, `--!strict` config with class specs and mount layouts (frozen tables), ready for `src/shared/Config/` |
| `previews/<CLASS>_iso.png`, `_side.png`, `_top.png` | Software-rendered checks (isometric RTS angle 35° azimuth / 40° pitch, side and top orthographic) |
| `previews/fleet_contact_sheet.png` | Every class at the same scale (1.25 px/stud) from the RTS angle |

Every piece passed these generator checks:
- watertight: every edge shared by two faces with opposite winding
- positive enclosed volume, so normals point outward
- under 10,000 triangles per mesh

The largest piece is 1,320 triangles, far under the **Roblox cap of 20,000 triangles per mesh**. Whole ships are 1.8k–3.5k triangles.

## 2. Classes and specifications

Axes are those of `docs/01`: +X = starboard, +Y = up, −Z = forward, and the waterline is y = 0. Mount positions are (starboard, up, forward) in studs from the hull reference point (midship, centreline, waterline). Yaw is in degrees clockwise from the bow. An arc such as `30 to 330` passes through the stern. Armour values are abstract game armour points for the combat lane's damage model, not real thicknesses.

| Class | Role | Length m / studs | Beam m / studs | Draft m / studs | Disp. t | Cruise / flank m/s | Turn diameter m / studs | HP | Armour belt/deck/citadel/turrets | Tris (all pieces) |
|---|---|---|---|---|---|---|---|---|---|---|
| DD Harrow class | Destroyer | 118 / 421.43 | 13.0 / 46.43 | 4.2 / 15.0 | 4,600 | 9 / 15 | 413.0 / 1475.0 | 3,200 | 15/10/25/20 | 2,932 |
| FF Wren class | Frigate | 96 / 342.86 | 12.0 / 42.86 | 3.8 / 13.57 | 3,300 | 9 / 14.5 | 364.8 / 1302.9 | 2,500 | 10/8/18/12 | 2,348 |
| PC Skerry class | Corvette | 58 / 207.14 | 8.5 / 30.36 | 2.6 / 9.29 | 650 | 12 / 20 | 174.0 / 621.4 | 1,100 | 4/4/8/6 | 2,260 |
| CG Bastion class | Cruiser | 172 / 614.29 | 19.0 / 67.86 | 6.5 / 23.21 | 11,500 | 8 / 13 | 722.4 / 2580.0 | 7,800 | 60/30/90/80 | 3,452 |
| AX Lantern class | Support ship | 84 / 300.0 | 14.0 / 50.0 | 4.5 / 16.07 | 3,000 | 8 / 8 | 336.0 / 1200.0 | 2,200 | 0/0/5/0 | 2,052 |
| AX Tern class | Courier | 40 / 142.86 | 6.72 / 24.0 | 2.14 / 7.64 | 260 | 18 / 22 | 160.0 / 571.4 | 600 | 0/0/2/0 | 1,836 |

**DD Harrow class** — mount positions in studs from the hull reference point

| Mount | Kind | Starboard | Up | Forward | Rest yaw | Yaw arc (deg from bow) | Elevation | Pitch pivot (stbd, up, fwd) |
|---|---|---|---|---|---|---|---|---|
| G1 | gun_medium | 0.0 | 21.4 | 130.64 | 0 | -150 to 150 | -5 to 60 | 0.0, 26.36, 139.46 |
| G2 | gun_medium | 0.0 | 18.16 | -139.07 | 180 | 30 to 330 | -5 to 60 | 0.0, 23.12, -147.89 |
| T1 | torpedo | 9.75 | 18.16 | -54.79 | 90 | 45 to 135 | 0 to 0 | 9.75, 20.36, -54.79 |
| T2 | torpedo | -9.75 | 18.16 | -54.79 | 270 | 225 to 315 | 0 to 0 | -9.75, 20.36, -54.79 |
| M1 | missile_box | 0.0 | 18.16 | -107.46 | 0 | -170 to 170 | 30 to 30 | 0.0, 21.23, -107.46 |
| P1 | pd | 0.0 | 44.25 | 71.14 | 0 | -160 to 160 | -10 to 85 | 0.0, 47.37, 72.58 |
| P2 | pd | 0.0 | 28.87 | -84.29 | 180 | 20 to 340 | -10 to 85 | 0.0, 31.99, -85.73 |

**FF Wren class** — mount positions in studs from the hull reference point

| Mount | Kind | Starboard | Up | Forward | Rest yaw | Yaw arc (deg from bow) | Elevation | Pitch pivot (stbd, up, fwd) |
|---|---|---|---|---|---|---|---|---|
| G1 | gun_small | 0.0 | 20.15 | 116.57 | 0 | -150 to 150 | -5 to 70 | 0.0, 23.87, 122.45 |
| V1 | vls | 0.0 | 17.94 | 80.57 | 0 | 0 to 360 | 90 to 90 | fixed (no pitch) |
| P1 | pd | 0.0 | 35.3 | -51.43 | 180 | 20 to 340 | -10 to 85 | 0.0, 38.42, -52.87 |

**PC Skerry class** — mount positions in studs from the hull reference point

| Mount | Kind | Starboard | Up | Forward | Rest yaw | Yaw arc (deg from bow) | Elevation | Pitch pivot (stbd, up, fwd) |
|---|---|---|---|---|---|---|---|---|
| G1 | gun_small | 0.0 | 14.65 | 62.14 | 0 | -145 to 145 | -5 to 70 | 0.0, 18.37, 68.02 |
| T1 | torpedo2 | 5.77 | 12.44 | -58.0 | 120 | 60 to 150 | 0 to 0 | 5.77, 14.64, -58.0 |
| T2 | torpedo2 | -5.77 | 12.44 | -58.0 | 240 | 210 to 300 | 0 to 0 | -5.77, 14.64, -58.0 |

**CG Bastion class** — mount positions in studs from the hull reference point

| Mount | Kind | Starboard | Up | Forward | Rest yaw | Yaw arc (deg from bow) | Elevation | Pitch pivot (stbd, up, fwd) |
|---|---|---|---|---|---|---|---|---|
| A | gun_heavy | 0.0 | 29.14 | 208.86 | 0 | -150 to 150 | -5 to 45 | 0.0, 35.96, 223.14 |
| B | gun_heavy | 0.0 | 38.1 | 156.64 | 0 | -140 to 140 | -5 to 45 | 0.0, 44.92, 170.92 |
| Y | gun_heavy | 0.0 | 24.59 | -205.79 | 180 | 30 to 330 | -5 to 45 | 0.0, 31.41, -220.07 |
| M1 | missile_box | 22.39 | 24.59 | -18.43 | 60 | 10 to 170 | 30 to 30 | 22.39, 28.19, -18.43 |
| M2 | missile_box | -22.39 | 24.59 | -18.43 | 300 | 190 to 350 | 30 to 30 | -22.39, 28.19, -18.43 |
| P1 | pd | 21.04 | 24.59 | 36.86 | 90 | 0 to 180 | -10 to 85 | 22.48, 27.71, 36.86 |
| P2 | pd | -21.04 | 24.59 | 36.86 | 270 | 180 to 360 | -10 to 85 | -22.48, 27.71, 36.86 |
| P3 | pd | 21.04 | 24.59 | -92.14 | 90 | 0 to 180 | -10 to 85 | 22.48, 27.71, -92.14 |
| P4 | pd | -21.04 | 24.59 | -92.14 | 270 | 180 to 360 | -10 to 85 | -22.48, 27.71, -92.14 |

Silhouette intent, for isometric readability:
- **Destroyer:** long low hull, one big funnel, guns at both ends.
- **Frigate:** tall boxy bridge, and a hangar plus a helipad disc aft, which reads instantly from above.
- **Corvette:** short, all bridge and gun.
- **Cruiser:** a superfiring pair of triple turrets forward, two funnels and missile banks on the beam.
- **Support ship:** bridge aft, cargo hatches and cranes forward.
- **Courier:** small and fast.

## 3. Factions and team colours (original palettes)

| Role (one colour per piece) | Tidewatch (BLUE) | Corvane (RED) |
|---|---|---|
| hull | #1E2F4A navy | #2B2B2E charcoal |
| deck | #4A5560 | #4D4844 |
| super (superstructure, turret houses) | #B9C2CC light grey | #6E6A66 warm grey |
| trim (masts, cranes) | #8C98A6 | #9C3B26 rust |
| metal (funnel, VLS) | #5E6873 | #55504C |
| glass (bridge windows) | #18222C | #141414 |
| funnelcap | #1A1A1C | #9C3B26 rust |
| barrel | #3C434B | #3A3633 |
| helipad | #3A4048 | #45403C |
| **team** (TeamMarker piece) | **#3FD0FF cyan** | **#FF7A2F orange** |

`TeamMarker` is a separate flat piece: a stripe and bar across the forecastle (or the helipad disc on the frigate) plus a tile on the highest roof. The renderer recolours **only this piece** for team, selection highlight or "allied/enemy" display, so ships stay readable from 1,500 studs. Colours are applied by role in Roblox (`MeshPart.Color`), so one mesh serves both factions. The two palette files exist only for previews and for importers that keep material colours.

## 4. Mesh pieces and pivots

| Piece (glTF node / OBJ object) | Moves? | Pivot |
|---|---|---|
| `Hull` (lofted, watertight; flared bow, raked stem, transom stern, sheer line, keel) | with the ship | ship origin (hull reference point) |
| `Deck`, `Superstructure`, `BridgeGlass`, `Funnel`, `FunnelCap`, `Mast`, `Helipad`, `TeamMarker` | with the ship | ship origin |
| `Mounts/<id>` (empty node) | yaw | the mount's **yaw pivot** (on the deck or roof, the mount centre), rotated to its **rest yaw** |
| `Mounts/<id>/<id>_Base` (turret house, barbette, launcher pedestal) | yaw | same as `<id>`: rotate this about local +Y |
| `Mounts/<id>/<id>_Base/<id>_Barrels` (barrels, mantlet, launcher box or torpedo tubes) | pitch (and inherits yaw) | the **trunnion**; rotate about local +X. Positive pitch raises the muzzle; barrels point along local −Z |

VLS cell blocks (`kind = "vls"`) have a Base only. They are fixed and do not train.

## 5. Import procedure (Roblox Studio)

**.glb is the recommended format.** Studio's 3D Importer keeps the node hierarchy, the pivots and PBR materials for glTF and FBX, not for OBJ.

1. **File ▸ Import 3D** and pick `glb/<CLASS>_TIDEWATCH.glb`.
2. **Importer settings:**
   - Scale: the file is already in studs, so set *Scale Unit* to **Stud** (world scale 1).
   - Keep *Anchored* **on**. Merge meshes **off**, so the hierarchy is kept.
   - *Import as Model* with the hierarchy kept.
   - Leave *Insert Using Scene Position* **on**, so the waterline lands at y = 0.
3. **Check after import:** the Model is named after the class and contains `Hull`, `Deck`, … and `Mounts/<id>/<id>_Base/<id>_Barrels`. The bow points along −Z and the deck is above y = 0.
4. **Visual parts:** for every MeshPart set:
   - `CanCollide = false`, `CanTouch = false`, `CanQuery = false`
   - `CastShadow = true` only for Hull and Superstructure
   - `RenderFidelity = Automatic`
   - `CollisionFidelity = Box` (no collision geometry is needed for visual parts)
5. **Collision proxy (server, owned by Codex B):** don't use the visual meshes. Build `HullCollision` as one anchored part, or a `CollisionFidelity = Hull` MeshPart from `Hull` only, with `CanCollide = false`, `CanQuery = true`. The combat lane raycasts against it for hits.
6. **Save as** `assets/visual/Ships/<CLASS>.rbxm` (visual lane). Commit it in the owner's branch. Never commit a `.rbxl`.
7. **OBJ fallback:** the importer centres each object on its bounding box. Set each part's `PivotOffset = CFrame.new(pivotOffset)` from `ship_manifest.json`, then parent the pieces to match the hierarchy above.

### Driving turrets (client visual; the server owns the authoritative aim angles)

Use CFrames. The mounts are visual-only and anchored, so Motor6D and physics joints are not needed.

```luau
-- once, after cloning the model
local base = mount[id .. "_Base"]; local barrels = base[id .. "_Barrels"]
local baseRest = shipModel:GetPivot():ToObjectSpace(base:GetPivot())        -- rest yaw is already baked in
local barrelsInBase = base:GetPivot():ToObjectSpace(barrels:GetPivot())
-- every frame (yawOffset = aim yaw minus restYaw, clamped to the arc; pitch clamped to elevation)
local shipCF = hullPoseCFrame                                               -- from ShipRenderer (planar + Seakeeping)
local baseCF = shipCF * baseRest * CFrame.Angles(0, -math.rad(yawOffset), 0)  -- clockwise yaw = negative Y rotation
base:PivotTo(baseCF)
barrels:PivotTo(baseCF * barrelsInBase * CFrame.Angles(math.rad(pitch), 0, 0))
```

Muzzle, wake and effect points should be added as **Attachments** at import time by the visual lane, on `<id>_Barrels`, or on `Hull` for ship effects:

| Attachment | Parent | Position (local to its parent) |
|---|---|---|
| `Muzzle1..n` | `<id>_Barrels` | at each barrel tip: x = barrel offset, y = 0, z = −(0.6 + barrel length) |
| `WakeStern` | `Hull` | (0, 0, +L/2) at the transom on the waterline |
| `BowSpray` | `Hull` | (0, 0, −L/2) at the stem on the waterline |
| `FunnelSmoke` | `FunnelCap` | top centre |

The generator's barrel lengths are 48 / 30 / 20 studs (heavy, medium, small gun). Barrels are spaced `0.24 × house width` apart.

## 6. LOD plan

| Distance from the camera | What to draw |
|---|---|
| < 600 studs | Full model, all pieces, turrets animated, wake and spray |
| 600–1,500 studs | Hull + Superstructure + Funnel + TeamMarker only. Turrets are updated at 10 Hz. Small mounts (PD, torpedo) hidden |
| > 1,500 studs | Impostor: a single flat-coloured box hull + TeamMarker, or a chart-style icon. No turrets, no effects |

`RenderFidelity = Automatic` lets the engine thin distant meshes. The tiers above are the game's own budget, on top of the engine's thinning.

## 7. How each lane uses this

- **Gemini 4 Neon (visual lane C3):**
  - imports the `.glb` files
  - saves `.rbxm` assets under `assets/visual/Ships/`
  - colours the pieces by role from the palette table
  - adds the attachments
  - drives yaw and pitch from replicated aim angles with the CFrame code above
  - applies the LOD tiers
- **Codex B (physics lane C2):**
  - adds `HULL_58`, `HULL_96`, `HULL_118` and `HULL_172` to `HullProfiles` from the length, beam, draft, displacement and turn-diameter columns, keeping the existing `HULL_84` and `HULL_40`
  - builds `HullCollision` proxies from the hull dimensions
- **Codex A (core lane C1):** takes `ShipClassesV2.luau` into `src/shared/Config/` after the director approves the contract change. It does not replace `ShipClasses.luau` until the combat contract is versioned.
- **Combat lane:** uses the mount ids, positions, rest yaw, arcs, elevation limits and pitch pivots in `ShipClassesV2.luau`. Projectiles spawn at `Muzzle` attachments for visuals; the server computes muzzle positions from the same numbers.

## 8. Known limits

- The previews are a software rasteriser. They check shape, normals and readability, not Roblox lighting.
- Bridge glass is a dark band, not a texture. Hulls have no UVs; surface detail should come from `SurfaceAppearance` or `MaterialVariant` (visual lane).
- Nothing has been imported into Roblox Studio yet, so the import behaviour above is **UNVERIFIED** until someone runs it.
