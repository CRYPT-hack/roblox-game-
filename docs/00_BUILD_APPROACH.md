# 00 — Build approach

Rev. P-001, 14 Dec 2026. Sources were checked against Creator Hub pages on 11–14 Dec 2026. Every link is in the evidence table at the end.

## Verdict

Build a **server-authoritative, fixed-step ship simulation written in plain Luau**, plus a **shared wave height function** that the server, the client renderer and the tests all call. Do not rely on Roblox rigid-body buoyancy for the 84 m ship. The ship's planar motion (surge, yaw, coasting) runs on the server. Heave, pitch and roll come from one seakeeping model that reads the same wave function, so the hull and the visible sea always agree.

Keep native Terrain water as a **one-week comparison track** in Milestone 1, not as the baseline. Creator Hub gives `WaterWaveSize` a range of 0 to 1 and no unit, a Roblox engineer has said the wave parameters only change visuals, and a 300-stud hull will not visibly ride waves of a few studs. The decision rule is in M1-C2-05: native water wins only if it passes the motion tests in `06_TEST_MATRIX.md` and a storm still looks like a storm.

**Biggest unknown:** whether a client-drawn moving ocean mesh can look convincing for a 300-stud ship on mid-range hardware. Options are an `EditableMesh` grid, a skinned or bone-driven mesh, or a cheap fallback. `EditableMesh` has a per-device memory budget that is not published, and published experiences need the owner to be age and ID verified. M1 measures this early (M1-C3-02) and keeps a bone-mesh fallback ready.

## What the player does in the first minute

1. **0:00** — The camera opens low beside the bow of the support ship **M 08** in a grey dawn swell. The hull rises and settles slowly. A 5:00 "Strait closes" timer and a two-line brief appear: *Bring M 08 into Halden Port before the storm closes the strait. Courier C 02 can earn relay points on the way.*
2. **0:05** — The player presses **Tab** (or clicks the chart button). The view pulls up over the fleet in about one second, then flattens into the fleet chart. Both routes are drawn: the **Narrows shortcut** (1.8 km, exposed) and the **Lee passage** (2.1 km, sheltered). Each route shows its ETA and a weather band. Two relay zones glow on the chart. The rival fleet's courier is already heading for one of them.
3. **0:10–0:30** — The player selects M 08 (click or **1**), clicks a route preset or places up to 8 waypoints, and confirms. A dashed "pending" line turns solid when the server accepts the order, normally within a few hundred ms. They then select C 02 and send it to Relay Alpha.
4. **0:30–0:60** — The player switches back to the ship view. M 08 leans gently into its turn and the wake curves after it. Rain thickens on the horizon over the Narrows. The HUD shows *Sea state rising on Narrows: −12% speed* and updates both ETAs. Relay points start ticking for C 02 once it holds Alpha.

The game makes its decision visible: two ETAs, a sea-state band and a closing timer. The player never needs to know the physics.

## Smallest playable version (end of M2)

- One map: a 3.0 × 2.6 km strait (about 10,700 × 9,300 studs), centred on the origin, with 3 placeholder islands, Halden Port and 2 relay zones.
- Ships: **M 08** (support, 84 m, cruise 8 m/s), **C 02** (courier, 40 m, cruise 18 m/s), and an AI rival with one courier and one support ship.
- Orders: SetRoute (≤ 8 waypoints), SetSpeed (Stop / Slow / Half / Cruise / Flank*), Hold, ClearRoute. *Flank is courier only.
- Weather: one scripted storm timeline with a sheltered/exposed map. The shortcut gets rougher over time.
- Scoring: relay points, a docking bonus, a joint-arrival bonus and game-only setbacks ("cargo shifted", "grounded — delayed"). Win or lose at 5:00.
- Views: ship camera, overhead camera, 2D chart, with selection and route progress kept across all three.
- Desktop only (keyboard and mouse), one player. The architecture is already multi-client safe.

## Largest technical risks (ranked)

| # | Risk | Why it matters | Early test | Fallback |
|---|------|----------------|-----------|----------|
| R1 | Ocean surface rendering cost and limits (`EditableMesh` budget, ID-verification gate, triangle caps reported on DevForum) | The sea is the whole look | M1-C3-02: a 1 km² ring-LOD mesh at 60 fps on the reference PC; allocation failure handled | Bone-driven skinned grid, or a static mesh with an animated normal map plus heave-only bobbing |
| R2 | Waterline mismatch between the hull and the visible sea | Breaks the illusion immediately | M1 test V-01/V-02 | Use one function for both (already the plan). Add a hull-side foam skirt to hide < 0.5 stud errors |
| R3 | Network smoothness of server-driven ships for two clients | Jitter or rubber-banding | M4 tests N-01–N-04 | Raise the interpolation delay from 0.2 to 0.3 s, extrapolate up to 1 s, send snapshots at 15 Hz |
| R4 | Precision and streaming across a 10,700-stud map | Jitter at the edges, distant ships vanishing from view | M3 edge test (float spacing at 5,000 studs is about 0.0005 stud, which is safe) | Shrink the map, or move the floating origin to the camera for visuals only |
| R5 | Scaling to 12 ships with wakes, spray and audio | Frame time on weaker devices | M3 S-matrix | Visual LOD tiers, cap active wakes at 4, impostor hulls beyond 1,500 studs |
| R6 | Human Studio verification bottleneck | Codex sessions are unlikely to be able to run Studio, so only you can | Headless Lune tests for every pure module; precise manual procedures | Optional, not verified in this review: Roblox Open Cloud's Luau execution API for automated in-place tests (needs an API key; evaluate in M3) |

## What to postpone

Until after M2: multiple missions, a fleet battle mode, persistence or DataStores, mobile and console input, time compression, VR, a detailed ship interior or crew, walking avatars on deck, damage visuals, the Server Authority model, custom shaders beyond PBR, Team Create workflows, and monetization.

The **fleet battle mode** sketch (M3+, abstract only) has 6–12 ships per side contesting 5 control zones. Holding a zone earns points. An opposing ship entering a zone you hold "contests" it and pauses scoring. Setbacks are game-only: a ship that enters a storm cell or shallows is *Delayed* (speed capped for 20 s), and a ship that leaves its group is *Out of signal* (it cannot take new orders for 10 s). Feedback is flags, zone rings that fill and drain, and chart pings. There is no damage, targeting or detection.

## Facts, assumptions and untested ideas

### Verified facts (Creator Hub or official, checked 11–14 Dec 2026)

| # | Fact | Consequence for the plan | Source |
|---|------|--------------------------|--------|
| F1 | 1 stud = 0.28 m; 1 RMU = 21.952 kg | 84 m = 300 studs; 8 m/s = 28.57 studs/s | Creator Hub, Units |
| F2 | `WaterWaveSize` runs from 0 (none) to 1 (large); `WaterWaveSpeed` from 0 to 100. The class reference gives no unit | Native waves can't be scaled to storm swell. One DevForum measurement found about 3.8 studs crest to trough at size 1 (community, unverified) | Creator Hub, Terrain guide and Terrain class |
| F3 | The server owns anchored parts. The server cannot verify physics on client-owned parts. Calling `SetNetworkOwner` too often can cause jitter | Keep ships server-simulated. The client only sends orders | Creator Hub, Network ownership |
| F4 | The Server Authority model needs `Workspace.AuthorityMode = Server`, `StreamingEnabled`, and core logic in functions bound with `RunService:BindToSimulation()`, with rollback and resimulation | Too heavy for slow, order-driven ships. **Not adopted** for M0–M4; reconsider only if players drive ships directly | Creator Hub, Server authority model (updated Oct 2026) |
| F5 | Studio Server & Clients mode simulates up to 8 clients (1–2 is usually enough) | Two-client tests can run locally | Creator Hub, Studio testing modes |
| F6 | Network Simulator adds inbound and outbound latency, jitter and packet loss to playtests. Latency 0–1000 ms; packet loss is **capped at 0.50%** | The loss tests use 0.5% maximum, not higher | Creator Hub, Network Simulator |
| F7 | `UnreliableRemoteEvent` is unordered and unreliable; the class page states no payload limit | Use it for latest-wins state snapshots with sequence numbers. Check payload size in M3 | Creator Hub, UnreliableRemoteEvent |
| F8 | Streaming: streamed-out parts are not simulated on the client; `Persistent` models never stream out but are meant for rare cases. Default target radius is 1024, minimum radius 64 | Chart and route data must never depend on streamed models. Ships render from replicated state, not from server parts | Creator Hub, Instance streaming |
| F9 | `EditableMesh` fails by default in published experiences unless the creator is 13+ age verified and ID verified, and it is subject to memory limits | M6 publish check. A fallback ocean renderer is required | Creator Hub, EditableMesh class |
| F10 | Script Sync syncs scripts with local files both ways. Creator Hub documents Rojo (community tool) and Rojo Syncback for Git-first projects, and recommends merging code through Git rather than syncing into one shared session | Git plus Rojo is the code workflow. Each session uses its own lab place | Creator Hub, File-based workflows; Rojo; Script Sync |
| F11 | `Workspace:GetServerTimeNow()` exists and returns a number; the reference page gives no accuracy figure | Use it as the shared clock. Measure client–server skew in M1 (test T-01) | Creator Hub, Workspace class |
| F12 | Sea Power: Triassic Games built it in Unity, with real-time command, pause and time compression, day/night, weather, a map view and a 3D view (from the research brief, which cites Triassic, MicroProse and Steam) | Reference for feel only. Our numbers do not depend on it | Research brief p. 1 |

### Assumptions (adjustable)

- **A1** — M 08: 84 m, displacement 3,000 t, cruise 8 m/s, draft 4.5 m, roll period 10 s, pitch and heave period about 6 s.
- **A2** — C 02 courier: 40 m, cruise 18 m/s (64.3 studs/s), flank 22 m/s.
- **A3** — Drag model `a·v + b·v²` per unit mass with a = 0.02 s⁻¹ and b = 0.004 m⁻¹. Coasting from 8 m/s to below 0.25 m/s takes about 227 m (≈ 810 studs) and 128 s.
- **A4** — Server simulation at 20 Hz fixed step; state snapshots at 10 Hz; client renders at the display rate with a 0.2 s interpolation delay.
- **A5** — The sim uses real gravity scaled to studs (9.81 m/s² = 35.04 studs/s²). `Workspace.Gravity` stays at Roblox's default (196.2 appears in the Creator Hub sample code) because the baseline does not use the rigid-body solver for ships.
- **A6** — Codex sessions can run `rojo build`, Lune and Selene/StyLua, but **cannot run Roblox Studio**. You run Studio checks with the manual procedures in `05_TASKS.md`.
- **A7** — The repository is Git-hosted. Each session works on its own branch.

### Untested ideas (to be proved or dropped)

- **U1** — The ring-LOD ocean mesh (one fine ring of about 600 studs around the camera, two coarser rings) holds 60 fps with 12 ships. *M1/M3*
- **U2** — Least-squares plane fitting over 6 hull samples plus a second-order spring-damper gives convincing heave, pitch and roll with no visible lag artefacts. *M1*
- **U3** — Wake trails as Beam/Trail segments attached to stern attachments look right through a turn. *M1/M5*
- **U4** — A chart drawn with plain GUI frames handles 12 ships plus routes at under 0.5 ms per frame. *M3*
- **U5** — One `UnreliableRemoteEvent` snapshot of 12 ships fits under about 900 bytes (community-reported limit, unverified) once encoded with `buffer`. *M3*

## Evidence links

- Units: https://create.roblox.com/docs/physics/units
- Terrain water properties: https://create.roblox.com/docs/parts/terrain and https://create.roblox.com/docs/reference/engine/classes/Terrain
- Wave parameters are visual only (Roblox staff, 2016 DevForum post, historical): https://devforum.roblox.com/t/new-water-properties/20309
- Network ownership: https://create.roblox.com/docs/physics/network-ownership
- Server authority model: https://create.roblox.com/docs/projects/server-authority
- Studio testing modes: https://create.roblox.com/docs/studio/testing-modes
- Network Simulator: https://create.roblox.com/docs/studio/network-simulator
- UnreliableRemoteEvent: https://create.roblox.com/docs/reference/engine/classes/UnreliableRemoteEvent
- Streaming: https://create.roblox.com/docs/workspace/streaming
- EditableMesh (publishing gate, memory): https://create.roblox.com/docs/reference/engine/classes/EditableMesh
- EditableMesh budget, community reports: https://devforum.roblox.com/t/client-beta-in-experience-mesh-image-apis-now-available-in-published-experiences/3267293
- File-based workflows: https://create.roblox.com/docs/projects/file-based-workflows
- Rojo on Creator Hub: https://create.roblox.com/docs/projects/rojo and https://create.roblox.com/docs/projects/rojo/syncback
- Script Sync: https://create.roblox.com/docs/scripting/sync
- Workspace (GetServerTimeNow, streaming properties): https://create.roblox.com/docs/reference/engine/classes/Workspace

## Still to verify (owner, when)

| Item | Owner | When |
|------|-------|------|
| `GetServerTimeNow` client–server skew and drift under Network Simulator | C1 (T-01) | M1 |
| `EditableMesh` budget on the reference PC and on a weak device; behaviour when allocation fails | C3 | M1, M5 |
| `UnreliableRemoteEvent` payload ceiling | C1 | M3 |
| `Stats` service property names for network and memory counters | C1/C3 | M3 |
| Native Terrain water: buoyancy of a 300-stud hull, wave height at size 1 | C2 | M1 |
| `PrioritizeLightingQuality` effect at low graphics settings (named in the research brief) | C3 | M5 |
