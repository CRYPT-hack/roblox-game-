# 02 — Architecture, Explorer tree, ownership and workflow

Rev. P-001, 14 Dec 2026. Owners: **C1** = Codex 1 (core, gameplay, integration), **C2** = Codex 2 (ocean and ship physics), **C3** = Codex 3 (visuals, world, player experience), **PL** = planner (Claude, committed by you).

Side: **S** = server only, **C** = client only, **Sh** = shared (required on both). Pure = no `game`, no Instances, no Roblox datatypes, so Lune can run it headless.

## 1. Data flow (one picture)

```
          ┌───────────── CLIENT (each player) ─────────────┐                ┌────────────── SERVER ──────────────┐
 mouse ──▶│ C3 Chart/Input ─▶ C1 Net.OrderClient ──Order(RE)──────────────▶│ C1 OrderService ─▶ C1 ShipRegistry  │
          │      ▲                    ▲         ◀─OrderResult(RE)─────────│        (validate)        │          │
          │      │                    │         ◀─RouteChanged(RE)────────│                          ▼          │
          │ C3 Chart ◀── C1 Net.ClientStateStore ◀─StateSnapshot(URE 10Hz)─│ C1 Replication ◀── C1 SimulationService (20 Hz)
          │ C3 ShipRenderer ◀─┘  (interpolated planar state)               │        uses C2 Autopilot, ShipDynamics,     │
          │      │  uses C2 Seakeeping + C2 WaveField at t_now             │        WeatherWaves, C1 RouteMath, Mission  │
          │ C3 OceanRenderer uses C2 WaveField at t_now                    │ C1 WeatherService ─WeatherChanged(RE)─▶ all │
          └────────────────────────────────────────────────┘                │ C1 MissionService ─MissionEvent(RE)──▶ all  │
                      shared clock: workspace:GetServerTimeNow()            └─────────────────────────────────────────────┘
```
RE = RemoteEvent (reliable, ordered). URE = UnreliableRemoteEvent (latest wins).

## 2. Source folders (Git repository)

```
tidewatch/
├─ default.project.json            C1   Rojo mapping for the integrated place
├─ tests.project.json              C1   same + src/tests/studio mapped into ServerScriptService.Tests
├─ rokit.toml                      C1   pinned rojo, lune, selene, stylua
├─ selene.toml  stylua.toml  .luaurc   C1
├─ ownership.json                  PL   one writer per path (checked by tools/check_ownership)
├─ docs/                           PL   this plan; workers read only
├─ tools/                          C1   build, test runner, ownership check, perf summary (Lune scripts)
├─ integration/                    C1   INTEGRATION_LOG.md, drop manifests
├─ reports/codex1/  codex2/  codex3/   each session writes only its own folder
├─ src/
│  ├─ shared/                      → ReplicatedStorage.Shared
│  │  ├─ Contracts/                C1   Sh pure  Version, Types, Units, Remotes, Errors, SampleData
│  │  ├─ Config/                   C1   Sh pure  ShipClasses, Missions/STRAIT_01, MapRegions, Tuning
│  │  ├─ Sim/                      C1   Sh pure  Clock, RouteMath, OrderSchema, Snapshot (encode/decode)
│  │  ├─ Ocean/                    C2   Sh pure  WaveField (THE wave function), WeatherWaves, Exposure
│  │  └─ ShipPhysics/              C2   Sh pure  HullProfiles, ShipDynamics, Autopilot, Seakeeping
│  ├─ server/                      → ServerScriptService.Server
│  │  ├─ Main.server.luau          C1   S   only server entry point
│  │  └─ Core/                     C1   S   SimulationService, ShipRegistry, OrderService, ReplicationService,
│  │                                        WeatherService, MissionService, ScoringService, AIService, Log
│  ├─ client/                      → StarterPlayer.StarterPlayerScripts.Client
│  │  ├─ Main.client.luau          C1   C   only client entry point; starts Net, then App, then PhysicsDebug
│  │  ├─ Net/                      C1   C   ClientStateStore, Interpolator, OrderClient, FakeStateFeed
│  │  ├─ App/                      C3   C   ClientApp, Camera/, Input/, Selection/, Chart/, Hud/, Ocean/,
│  │  │                                     Ships/, Fx/, Weather/, Audio/, Settings/, Perf/
│  │  └─ PhysicsDebug/             C2   C   WaterProbeOverlay, MotionRecorder (dev only, off by default)
│  └─ tests/
│     ├─ unit/core/  unit/physics/  unit/visual/      C1 / C2 / C3   headless (Lune)
│     └─ studio/core/ studio/physics/ studio/visual/  C1 / C2 / C3   in-Studio runners
├─ assets/
│  ├─ physics/                     C2   HullCollision_M08.rbxm, HullCollision_C02.rbxm, TestCourse.rbxm
│  └─ visual/                      C3   Ships/, World/ (islands, port, buoys), Sky/, Audio/, Textures/
└─ lab/
   ├─ physics/physics.project.json C2   builds build/PhysicsLab.rbxl (shared + TestCourse + native-water track)
   └─ visual/visual.project.json   C3   builds build/VisualLab.rbxl (shared + App + FakeStateFeed)
```
`build/` is git-ignored. **Only C1 builds `build/TideWatch.rbxl`.** C2 and C3 each build only their own lab place. No place file is ever committed or shared between sessions.

## 3. Roblox Studio Explorer tree (integrated place `TideWatch.rbxl`)

| Explorer path | Class | Owner | Side | Created by | Notes |
|---|---|---|---|---|---|
| Workspace | — | C1 (properties) | — | project | `StreamingEnabled = true`, default radii, Gravity unchanged |
| Workspace.Terrain | Terrain | C3 | — | asset | Seabed only. **No Terrain water in the baseline** |
| Workspace.World | Folder | C3 | S→C | asset `assets/visual/World` | Islands, Halden Port, buoys; `ModelStreamingMode = Atomic` per island |
| Workspace.NavBlockers | Folder | C1 | S | `Main.server` at runtime | Invisible cylinders generated from `Config/MapRegions` for grounding queries |
| Workspace.Ships | Folder | C1 | S | runtime | One Model per ship, holding only `CollisionHull` |
| Workspace.Ships.M08.CollisionHull | Part/Model | C2 asset, C1 places it | S | clone from ServerStorage | Anchored, Transparency 1, CanCollide false, CanTouch false, CanQuery true |
| Workspace.ClientOcean | Folder | C3 | C | client runtime | Ocean mesh rings; never replicated |
| Workspace.ClientShips | Folder | C3 | C | client runtime | Visual hulls; anchored, CanCollide false, positioned by CFrame |
| Workspace.TestCourse | Folder | C2 | — | **PhysicsLab only** | Buoys and gates for repeatable runs |
| Lighting (+ Atmosphere, Sky, ColorCorrection, Bloom) | — | C3 | — | asset/project props | Day/dusk/storm presets driven by `Weather/WeatherVisuals` |
| SoundService | — | C3 | C | asset | Ambient, engine, rain, horn |
| ReplicatedStorage.Shared.Contracts | ModuleScripts | C1 | Sh | Rojo | **Interface declarations** |
| ReplicatedStorage.Shared.Config | ModuleScripts | C1 | Sh | Rojo | Gameplay data |
| ReplicatedStorage.Shared.Sim | ModuleScripts | C1 | Sh | Rojo | |
| ReplicatedStorage.Shared.Ocean | ModuleScripts | C2 | Sh | Rojo | `WaveField` is called by server and client |
| ReplicatedStorage.Shared.ShipPhysics | ModuleScripts | C2 | Sh | Rojo | |
| ReplicatedStorage.Remotes | Folder of remotes | C1 | S creates | `Main.server` | `Order`, `OrderResult`, `RouteChanged`, `WeatherChanged`, `MissionEvent` (RemoteEvent); `StateSnapshot` (UnreliableRemoteEvent); `GetFullState` (RemoteFunction) |
| ReplicatedStorage.Assets.ShipVisuals | Models | C3 | C reads | asset | Visual hull per class (`M08`, `C02`, `R11`…) |
| ServerScriptService.Server | Script + modules | C1 | S | Rojo | |
| ServerScriptService.Tests | Scripts | each owner's subfolder | S | **tests.project.json only** | |
| ServerStorage.HullCollision | Models | C2 | S | asset | |
| StarterPlayer.StarterPlayerScripts.Client | LocalScript-run + modules | C1 (Main, Net), C3 (App), C2 (PhysicsDebug) | C | Rojo | |
| StarterGui | — | C3 | C | — | Empty; all GUI is built by code in `App/Hud` and `App/Chart` |

### Module list with responsibilities, inputs, outputs and update rate

| Module | Owner | Side | Input → output | Rate |
|---|---|---|---|---|
| Contracts/* | C1 | Sh | declarations only | — |
| Sim/Clock | C1 | Sh | `GetServerTimeNow` → serverTime, missionTime, tick index | on call |
| Sim/RouteMath | C1 | Sh | waypoints, position → progress (0–1), legClear(map), length | on call |
| Sim/OrderSchema | C1 | Sh | raw table → Order or ErrorCode | on call |
| Sim/Snapshot | C1 | Sh | ShipState[] ↔ packed payload | 10 Hz |
| Core/SimulationService | C1 | S | registry, weather → steps every ship | 20 Hz fixed |
| Core/OrderService | C1 | S | Order RE → OrderResult, registry update | event |
| Core/ReplicationService | C1 | S | registry → StateSnapshot URE | 10 Hz |
| Core/WeatherService | C1 | S | mission timeline → WeatherState | 1 Hz eval, RE on change and every 5 s |
| Core/MissionService, ScoringService | C1 | S | ship states, zones → MissionEvent, score | 20 Hz checks, events |
| Core/AIService | C1 | S | world state → rival Orders (through the same OrderService validation) | 0.2 Hz decisions |
| Ocean/WaveField | C2 | Sh | (x, z, t, WaveParams) → height, normal | on call (client: about 10k samples per frame) |
| Ocean/WeatherWaves | C2 | Sh | WeatherState, (x, z) → WaveParams, SeaEnv (speed loss, exposure) | on call |
| ShipPhysics/ShipDynamics | C2 | Sh | PlanarState, Control, SeaEnv, dt → PlanarState | 20 Hz server, tests |
| ShipPhysics/Autopilot | C2 | Sh | PlanarState, route, index → Control, new index | 20 Hz |
| ShipPhysics/Seakeeping | C2 | Sh | PoseState, profile, planar, t, WaveParams, dt → Pose (heave, pitch, roll) | client per frame (fixed 1/60 substeps) |
| Net/ClientStateStore + Interpolator | C1 | C | snapshots → planarAt(id, t), routes, mission, weather | per frame read |
| Net/OrderClient | C1 | C | UI intent → Order RE; pending/accepted/rejected callbacks | event |
| Net/FakeStateFeed | C1 | C | scripted ships → same API as ClientStateStore | 10 Hz (labs, tests) |
| App/Ocean/OceanRenderer | C3 | C | WaveField at t_now → mesh vertices | per frame (LOD rings) |
| App/Ships/ShipRenderer | C3 | C | store + Seakeeping → visual hull CFrames | per frame |
| App/Chart, App/Hud, App/Camera, App/Selection, App/Input | C3 | C | store, selection → UI, camera | per frame or event |
| App/Fx (wake, foam, spray), App/Weather, App/Audio | C3 | C | store, WeatherState → effects | per frame |
| PhysicsDebug/* | C2 | C | WaveField, Seakeeping, visual hull → probe overlay, CSV log | per frame (dev only) |

## 4. Trace: one route command, click to chart

1. **Click (C3, client).** `App/Chart/ChartController` converts the click from screen to chart to world with `ChartProjection.toWorld` and appends a waypoint. On **Confirm** it calls `OrderClient.setRoute("M08", waypoints, "Cruise")` (C1). The chart draws a dashed *pending* line.
2. **Send (C1, client).** `OrderClient` stamps `orderId = "<userId>-<seq>"`, `v = "0.1.0"` and `issuedAt = GetServerTimeNow()`, then fires `Remotes.Order`.
3. **Validate (C1, server).** `OrderService` runs these checks in order: rate limit (≤ 5 orders/s per player) → `OrderSchema.parse` (types, ≤ 8 waypoints, finite numbers) → version → ship exists → player controls the ship's team → mission state is Running → every waypoint is inside map bounds → `RouteMath.legClear` for each leg against NavBlockers data → speed setting allowed for the class. On failure: `OrderResult {accepted = false, code}` and no state change. On success: `ShipRegistry.setRoute` bumps `routeVersion`, the server fires `OrderResult {accepted = true}` to the sender and `RouteChanged` to everyone.
4. **Simulate (server, 20 Hz).** `SimulationService` gets `SeaEnv = WeatherWaves.envAt(weather, x, z, t)` (C2). Then `Control = Autopilot.step(...)` (C2), then `PlanarState = ShipDynamics.step(state, control, env, 0.05)` (C2), then `RouteMath.progress` (C1), then the mission and scoring hooks (C1). Finally it moves `CollisionHull` with `PivotTo` and runs a grounding overlap query.
5. **Replicate (C1, server, 10 Hz).** `ReplicationService` packs `{seq, serverTime, ships[]}` and fires `StateSnapshot` to all clients.
6. **Receive (C1, client).** `ClientStateStore` drops stale `seq` values, buffers the last 1 s, and exposes `planarAt(id, t)`, which interpolates (Hermite on position, shortest-arc on heading) at `t_render = GetServerTimeNow() − 0.2`.
7. **Render the hull (C3, client, every frame).** `ShipRenderer` reads the planar state, calls `Seakeeping.step(poseState, profile, planar, t_now, waveParams, dt)` (C2), and sets the visual hull CFrame. `OceanRenderer` deforms the sea with `WaveField` at the same `t_now`, so the hull and the water agree.
8. **Update the chart (C3, client).** The chart draws the icon from the same `planarAt` result. The route comes from `store.routes[id]`, which matches `routeVersion`, and progress comes from the snapshot's `routeProgress`. When `OrderResult` arrives, the dashed line turns solid. A rejection shows a toast with the error code text and restores the previous route.

The same chain serves the ship view, the overhead view and the chart, so selection and route progress cannot disagree between views.

## 5. How to open, run and test

**One-time setup** (your PC):
1. Install Rokit, then run `rokit install` in the repo (installs pinned rojo, lune, selene, stylua).
2. Install the Rojo Studio plugin (`rojo plugin install`, or from the Creator Store).

**Build and open:**
- Integrated: `rojo build default.project.json -o build/TideWatch.rbxl`, open it in Studio, and for live editing run `rojo serve` and connect with the plugin.
- Physics lab: `rojo build lab/physics/physics.project.json -o build/PhysicsLab.rbxl`
- Visual lab: `rojo build lab/visual/visual.project.json -o build/VisualLab.rbxl`

**Headless tests (any machine, including Codex):** `lune run tools/test` runs every `src/tests/unit/**.spec.luau` file and prints `PASS`/`FAIL` lines plus a summary. Lint with `selene src`. Check formatting with `stylua --check src`. Check ownership with `lune run tools/check_ownership <base> <head>`.

**Studio tests:**
- Solo: **Play (F5)**.
- Two players: **Test ▸ Server & Clients ▸ 2 ▸ Start**.
- Network: **Network Simulator** (latency, jitter, packet loss ≤ 0.50%).
- In-place unit runners: build `tests.project.json`, then Play. `ServerScriptService.Tests` prints a results table to Output.

## 6. How sessions exchange changes

**Primary (Git):**
1. One repository. `main` is protected: only C1 merges into it, and only after a planner PASS.
2. Each session works in its **own clone or `git worktree`**, on branches named `c1/<taskId>`, `c2/<taskId>` and `c3/<taskId>`.
3. A session commits only paths it owns, pushes its branch, and reports `base SHA → head SHA`.
4. The planner reviews (you paste the report and diff, or give read access).
5. **Integration (C1 only):** create `integration/I<n>` from `main`, merge the approved branches with `--no-ff` in the order **C1 → C2 → C3**, run `tools/test` and `rojo build`, and report the integration SHA. You run the Studio checks on that exact SHA. After a planner PASS, C1 fast-forwards `main` and tags it (`m0`, `m1`, …).
6. **Undo a failed integration** without losing other work: every session's work is a single merge commit, so `git revert -m 1 <merge-sha>` removes only that session's merge, or C1 rebuilds `integration/I<n>` without that branch. The failing branch stays intact for the fix. Never force-push `main`.
7. **Contract changes:** C1 opens `c1/contract-vX.Y.Z` → the planner reviews the consumer impact → it merges first in the next integration → C2 and C3 rebase onto it.

**Fallback A (no Git access in a session):** the session returns a zip named `c<k>_<taskId>_<YYYYMMDD>_r<rev>.zip` containing only its owned paths plus `MANIFEST.txt` (one line per file: path, SHA-256, size) and its report. C1 unpacks drops into the integration copy in order C1 → C2 → C3, checking that every path is owned by the sender. Rollback means restoring the previous drop for that owner's paths only.

**Fallback B (no Studio):** sessions run headless tests and `rojo build` only. All runtime behaviour is marked UNVERIFIED, and the report includes an exact manual Studio procedure for you to run.

**Assets without Studio:** in M0–M2, placeholder geometry is built **by code at runtime** (Parts and simple meshes), so no `.rbxm` editing is needed. Later art goes through Blender (export FBX/OBJ), then Studio import by you, then **File ▸ Save to File** into the owner's `assets/...` path, committed by that owner's branch.
