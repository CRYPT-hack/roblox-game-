# 05 — Task cards, integration order and rollback

Rev. P-001, 14 Dec 2026. Contract **v0.1.0**. Every task has exactly one owner. "Paths" are the only paths the task may create or change. Everything else is read-only for that session.

Common evidence for every task (see `07_REPORT_TEMPLATE.md`):
- branch name and base → head SHA
- changed paths
- exact commands run, with their output
- expected versus actual results
- untested items and the manual Studio procedure for them

Any runtime behaviour not seen in Studio is **UNVERIFIED**.

---

## M0 — Setup and contract (detailed: start in an empty repository)

### M0-C1-01 — Repository skeleton and toolchain
- **Owner** C1 · **Depends on** — · **Paths** `/default.project.json`, `/tests.project.json`, `/rokit.toml`, `/selene.toml`, `/stylua.toml`, `/.luaurc`, `/.gitignore`, `/tools/**`, `/integration/**`, `/reports/codex1/**`, plus empty placeholder `.gitkeep` files in every folder listed in `02_ARCHITECTURE §2`. Creating a `.gitkeep` in another owner's folder is allowed **only in this task**.
- **Steps**
  1. Create the folder tree exactly as in `02_ARCHITECTURE §2`.
  2. `rokit.toml`: pin current stable versions of `rojo-rbx/rojo`, `lune-org/lune`, `Kampfkarren/selene` and `JohnnyMorganz/StyLua`. Record the versions in the report.
  3. `.gitignore`: `build/`, `*.rbxl.lock`, `.DS_Store`.
  4. `selene.toml`: `std = "roblox"`. `stylua.toml`: tabs, column width 120. `.luaurc`: `"languageMode": "strict"`.
  5. `default.project.json` maps `src/shared` → `ReplicatedStorage.Shared`, `src/server` → `ServerScriptService.Server`, and `src/client` → `StarterPlayer.StarterPlayerScripts.Client`. It sets `Workspace.StreamingEnabled = true` and `Lighting.Technology = Future`. `tests.project.json` is the same plus `src/tests/studio` → `ServerScriptService.Tests`.
- **Expected result** `rokit install` succeeds and `rojo build default.project.json -o build/TideWatch.rbxl` writes a non-empty file.
- **Acceptance** Both commands exit with code 0. The tree matches `02_ARCHITECTURE §2`.
- **Evidence** Command output, `git ls-files` listing, pinned versions.
- **Fallback** If Rokit can't be installed, download release binaries manually into `tools/bin/` (git-ignored) and document the exact versions.

### M0-C1-02 — Contracts v0.1.0
- **Owner** C1 · **Depends on** M0-C1-01 · **Paths** `src/shared/Contracts/**`, `src/tests/unit/core/contracts.spec.luau`
- **Steps** Transcribe `docs/03` into `Version.luau` (`CONTRACT_VERSION`, `isCompatible(v)`), `Units.luau` (`M_TO_STUDS`, `STUDS_TO_M`, `G_STUDS = 9.81 * M_TO_STUDS`, `SEA_LEVEL_Y`, `headingToDir(deg)`, `dirToHeading(dx, dz)`, `wrapDeg`), `Types.luau` (every exported type in §4), `Errors.luau` (codes and texts), `Remotes.luau` (names and class of each remote) and `SampleData.luau` (§7). These modules must be pure.
- **Expected result** Consumers can `require` the types and constants.
- **Acceptance** Tests: `M_TO_STUDS * 0.28 == 1` within 1e-12; `headingToDir(0) = (0, −1)`, `headingToDir(90) = (1, 0)`; `dirToHeading` round-trips 0–359° within 1e-9; `isCompatible("0.1.7") == true`, `isCompatible("0.2.0") == false`; every SampleData order passes `OrderSchema.parse` (wired in M0-C1-05).
- **Evidence** Test output and the file list.
- **Fallback** None needed. This is a blocking task, so do it first.

### M0-C1-03 — Config for STRAIT_01
- **Owner** C1 · **Depends on** M0-C1-02 · **Paths** `src/shared/Config/**`, `src/tests/unit/core/config.spec.luau`
- **Steps** Write `ShipClasses` (SupportM: hull `HULL_84`, speeds Stop 0 / Slow 4 / Half 6 / Cruise 8 m/s, no Flank; Courier: hull `HULL_40`, Slow 6 / Half 12 / Cruise 18 / Flank 22), `MapRegions` (bounds, the island circles, the Lee shelter region with its 300-stud blend), `Missions/STRAIT_01` (spawns, zones, named routes `NARROWS` and `LEE`, weather timeline, `closesAt_s = 300`, briefing text) and `Tuning` (rates and delays from `docs/03 §2`). All numbers come from `docs/01`.
- **Acceptance** Tests: route `NARROWS` length = 6428.6 ± 0.5 studs; `LEE` = 7500 ± 0.5; both routes stay at least 150 studs from every island edge (expected clearances: Narrows 250 from Gull Rock and 300 from Kessel Isle; Lee 605.6 from Gull Rock); every speed converts to studs/s correctly.
- **Evidence** Test output.
- **Fallback** If the Narrows clearance check fails with the given circles, report the exact clearances and stop. Do not move the islands; the planner decides.
- *Note:* the Narrows line at x = 0 is 250 studs from Gull Rock's edge (x = −250) and 300 from Kessel Isle's edge (x = 300).

### M0-C1-04 — Headless test runner, purity guard, ownership check
- **Owner** C1 · **Depends on** M0-C1-01 · **Paths** `tools/**`, `src/tests/unit/_lib/**`
- **Steps**
  1. `tools/test.luau` (Lune) discovers `src/tests/unit/**/*.spec.luau` and runs each in isolation. It prints `PASS <file> <name>` or `FAIL <file> <name>: <message>`, then a summary, and exits non-zero on any failure.
  2. `src/tests/unit/_lib/Expect.luau` provides `eq`, `near(a, b, tol)`, `truthy` and `errors`.
  3. **Require convention:** choose one convention that works in **both** Lune and Studio (string `require("./X")` if both support it; otherwise a tiny path shim in `Contracts/`). Prove it with one module required in both environments.
  4. **Purity guard:** a test fails if any file under `Contracts/`, `Config/`, `Sim/`, `Ocean/` or `ShipPhysics/` contains `game`, `workspace`, `Instance.new`, `Vector3`, `CFrame` or `task.wait`.
  5. `tools/check_ownership.luau <base> <head>` reads `/ownership.json`, lists the changed paths from `git diff --name-only`, and prints each path with its owner. It fails if a path's owner differs from the `--as c1|c2|c3` argument.
- **Acceptance** A deliberately failing sample test makes the runner exit non-zero; it is removed afterwards and the log of both runs is reported. The ownership check flags a staged edit to `src/shared/Ocean/WaveField.luau` when run `--as c1`.
- **Evidence** Both runs, plus the purity guard output.
- **Fallback** If Lune can't run, use the `luau` CLI with a manual require shim, and report the limitation.

### M0-C1-05 — Pure simulation helpers
- **Owner** C1 · **Depends on** M0-C1-02 · **Paths** `src/shared/Sim/**`, `src/tests/unit/core/sim_*.spec.luau`
- **Steps**
  - `Clock` with an injectable time source.
  - `RouteMath`: `length`, `progress(pos, wps, wpIndex)` and `legClear(a, b, mapRegions, margin)` using segment–circle distance.
  - `OrderSchema.parse(raw)`, which returns `(Order?, ErrorCode)`.
  - `Snapshot.encode/decode`, which is the identity in v0.1.0.
- **Acceptance**
  - The progress of the midpoint of LEE = 0.5 ± 0.001.
  - `legClear` is false for a leg through Gull Rock and true for both named routes.
  - `OrderSchema` gives the right error codes on 20 malformed samples (NaN, 9 waypoints, wrong types, missing fields, unknown kind).
  - `decode(encode(SampleData.snapshot4))` deep-equals the input.
- **Evidence** Test output.
- **Fallback** —

### M0-C1-06 — Entry points, remotes, FakeStateFeed, store skeleton
- **Owner** C1 · **Depends on** M0-C1-02, M0-C1-05 · **Paths** `src/server/Main.server.luau`, `src/server/Core/**`, `src/client/Main.client.luau`, `src/client/Net/**`, `src/tests/unit/core/net_*.spec.luau`
- **Steps**
  1. `Main.server` creates `ReplicatedStorage.Remotes` (§4) and logs `TideWatch server v<contract>`. No simulation yet.
  2. `Main.client` reads the `UseFakeFeed` attribute (default **true** in M0). It builds the store (FakeStateFeed) and `OrderClient` (in fake mode it routes to FakeStateFeed). Then it calls `App.ClientApp.start(deps)` and, if the `DebugPhysics` attribute is set, `PhysicsDebug.start(deps)`. Each require is wrapped in `pcall`: a missing module logs a WARN and does not crash.
  3. FakeStateFeed implements the full §4.12 API: M08 on the LEE route at 28.571 studs/s and C02 on a 1,200-stud circle at 64.29 studs/s, 10 Hz synthetic snapshots, and local order echo after 150 ms. A pure core (`FakeStateFeed.Core`) is unit-tested in Lune.
- **Acceptance** Unit tests: FakeStateFeed.Core position at t = 10 s is within 0.5 stud of the analytic answer; `planarAt` interpolation between two snapshots is linear-correct; a setRoute echo produces an OrderAccepted after 150 ms ± 1 tick.
- **Evidence** Test output, plus the expected Studio Output lines for the I0 procedure.
- **Fallback** —

### M0-C2-01 — Physics stubs with final signatures and hull data
- **Owner** C2 · **Depends on** `docs/03` (C1's Contracts once merged) · **Paths** `src/shared/Ocean/**`, `src/shared/ShipPhysics/**`, `src/tests/unit/physics/**`, `reports/codex2/**`
- **Steps**
  1. Write `WaveField` with every function in §4.8: `FLAT`, and an optional single test sine (`amp = 2`, `λ = 357.1`, travel heading 270°, ω from `ω² = G_STUDS·k`).
  2. `WeatherWaves.paramsFor` returns FLAT; `envAt` returns `speedLossFactor = 0`.
  3. `ShipDynamics.step` is a kinematic stub: speed follows the commanded speed, and the heading slews at most 3°/s toward the autopilot target.
  4. `Autopilot.step` aims at the next waypoint and advances when within 150 studs.
  5. `Seakeeping` returns `y = SEA_LEVEL_Y − draft`, with pitch and roll at 0.
  6. `HullProfiles`: HULL_84 and HULL_40 with every parameter in `docs/01 §4 and §6`, including the 6 sample points.
- **Acceptance**
  - The signatures match §4.8–4.9 exactly.
  - Determinism: same inputs give bit-identical outputs over 1,000 random calls.
  - `heightAt` with FLAT = 0 everywhere.
  - The test sine has period 8.00 ± 0.01 s.
  - The stub ship on LEE reaches within 150 studs of Port in under 300 simulated seconds.
- **Evidence** Test output and a parameter table.
- **Fallback** If Contracts are not merged yet, use the same type names locally and rebase when C1's commit lands. Do **not** create files in `Contracts/`.

### M0-C2-02 — Physics benchmark harness and lab project
- **Owner** C2 · **Depends on** M0-C2-01, M0-C1-04 · **Paths** `lab/physics/**`, `src/tests/unit/physics/bench_*.luau`, `assets/physics/**`
- **Steps**
  1. Write `bench_wavefield.luau` (Lune) timing 1,000,000 `heightAt` calls with 3 components. Report ns per call and the machine.
  2. `lab/physics/physics.project.json` maps shared code plus a C2 lab server script `lab/physics/server/PhysicsLab.server.luau`. The script builds **TestCourse in code**: start gate at (0, 0); a 2,000-stud straight with buoys every 500; a turn circle marked by 8 buoys at radius 600 around (0, −2600); and a stop line. That is 17 buoys in all: start gate 2, straight 5, turn circle 8, stop line 2. No Terrain water.
- **Acceptance** `rojo build lab/physics/physics.project.json -o build/PhysicsLab.rbxl` exits 0. The bench prints a number.
- **Evidence** Output and the manual Studio procedure: *open PhysicsLab.rbxl, press Play, and confirm 17 buoys are visible from the overhead camera*.
- **Fallback** —

### M0-C3-01 — Client app skeleton, placeholder hull and world, cameras
- **Owner** C3 · **Depends on** `docs/03 §4.12` (FakeStateFeed API) · **Paths** `src/client/App/**`, `src/tests/unit/visual/**`, `lab/visual/**`, `assets/visual/**`, `reports/codex3/**`
- **Steps**
  1. `ClientApp.start(deps)` wires up `Selection` (selectedShipId and a Changed signal), `Camera` (modes `Ship` and `Overhead`; Tab cycles Ship → Overhead → Chart), `Ships/ShipRenderer` (per frame: planar = `store:planarAt(id, store:renderTime())`, pose = `Seakeeping.step(...)`, `PivotTo` the visual hull) and `Ships/PlaceholderHull` (a 300 × 50 × 30-stud grey box with a bridge block and a red bow marker; the courier is 143 × 24 × 14).
  2. In the lab only, `World/PlaceholderWorld` draws the islands as cylinders from `Config/MapRegions` and a translucent flat blue sea plane at y = 0.
  3. `lab/visual/visual.project.json` maps `src/shared` and the whole `src/client` folder (C1's Main.client and Net, read-only, plus the App) and sets the `UseFakeFeed` attribute to true.
- **Acceptance** Headless: none beyond lint. Studio (manual): in VisualLab, M08's box moves along the Lee route, Tab switches cameras, and Output shows no errors for 60 s.
- **Evidence** `selene` and `stylua` output, `rojo build` output, and the manual procedure with expected observations.
- **Fallback** If C1's Net is not merged, vendor **read-only copies** of FakeStateFeed and a minimal `LabMain.client.luau` (which calls `ClientApp.start`) into `lab/visual/vendor/` (lab only, never mapped into the default project), and delete them after I0.

### M0-C3-02 — Chart projection and chart frame
- **Owner** C3 · **Depends on** M0-C3-01 · **Paths** `src/client/App/Chart/**`, `src/tests/unit/visual/chart_*.spec.luau`
- **Steps** Write a pure `ChartProjection` (world (x, z) ↔ chart pixels, with zoom and pan; north up = −Z). `ChartController` draws a full-screen ScreenGui with the map bounds, island circles, route polylines from `store:getRoute`, and ship icons with ID labels. The selected ship is highlighted, with or without a 3D model present.
- **Acceptance** Unit tests: round trip world → chart → world error < 1e-6 studs at zoom levels 0.05, 0.2 and 1; (0, −3214.3) maps above (0, 3214.3) on screen.
- **Evidence** Test output, plus a manual check: the chart icon for M08 moves along the drawn LEE line.
- **Fallback** —

### M0-C3-03 — Frame-time logger
- **Owner** C3 · **Depends on** M0-C3-01 · **Paths** `src/client/App/Perf/**`
- **Steps** A ring buffer of 10,000 RenderStepped dt values. **F8** toggles recording. On stop it prints median, p95 and p99 (ms), sample count and the graphics quality level, and copies a CSV line to Output.
- **Acceptance** A pure percentile function, unit-tested against a known array (p95 of 1..100 = 95, using the nearest-rank method).
- **Evidence** Test output.
- **Fallback** —

### M0-C1-07 — Integration I0 (first combine point)
- **Owner** C1 · **Depends on** every M0 task with a planner PASS · **Paths** `integration/**`, `reports/codex1/**`
- **Steps** Create `integration/I0` from `main`. Merge with `--no-ff` in order: `c1/*` (contracts first), then `c2/*`, then `c3/*`. Run `rokit install`, `lune run tools/test`, `selene src`, `stylua --check src`, all three `rojo build` commands, and `check_ownership` per merged branch. Write `integration/INTEGRATION_LOG.md` (SHAs, order, results). Produce the **I0 Studio procedure** below for the user.
- **I0 Studio procedure (user runs it)**
  1. Open `build/TideWatch.rbxl` and press **Play**.
  2. Expect Output to show `TideWatch server v0.1.0` and no red errors for 60 s.
  3. Expect the grey M08 box to move north-west from (0, 3214) toward (−1931, 0), with the courier circling.
  4. Press **Tab** twice: ship view → overhead view → chart, then back.
  5. On the chart, M08's icon sits on the LEE line and stays highlighted after you press 1.
  6. Press **F8**, wait 30 s, press **F8**, and copy the printed line.
- **Acceptance** All headless checks pass on the integration SHA, and the user's Studio run matches steps 2–6.
- **Evidence** Integration log, the SHA, all outputs, and the user's screenshot or notes for the Studio steps.
- **Fallback** If a session's merge breaks the build, revert that merge (`git revert -m 1`), finish I0 without it, and report which task failed.

---

## M1 — One ship at sea

| ID | Owner | Depends on | Paths | Steps (summary) | Expected result and acceptance | Evidence | Fallback |
|---|---|---|---|---|---|---|---|
| M1-C1-01 | C1 | I0 | `src/server/Core/{ShipRegistry,SimulationService}.luau`, `src/tests/unit/core/sim_service_*.spec.luau` | Fixed 20 Hz accumulator on Heartbeat (max 4 catch-up steps); per-ship `pcall`; calls C2 Autopilot, ShipDynamics and WeatherWaves.envAt; moves CollisionHull by `PivotTo` | Pure stepping core tested headless: 120 s of sim gives the same result whether the frame dt is 1/60, 1/30 or irregular | Test output | If Heartbeat jitter causes catch-up spirals, cap at 2 steps and log the dropped time |
| M1-C1-02 | C1 | M1-C1-01 | `src/shared/Sim/OrderRules.luau`, `src/server/Core/OrderService.luau`, tests | Validation order as in `02 §4`; rate limit | **G-02**: 1,000 fuzzed orders → 0 errors, 100% correct codes; valid SampleData order accepted | Test output | — |
| M1-C1-03 | C1 | M1-C1-01 | `src/server/Core/ReplicationService.luau`, `Sim/Snapshot.luau`, tests | 10 Hz snapshot, RouteChanged, GetFullState | Snapshot seq increases strictly; GetFullState equals the live state at the same tick (headless with a fake registry) | Test output | — |
| M1-C1-04 | C1 | M1-C1-03 | `src/client/Net/**`, tests | ClientStateStore: buffer, Hermite interpolation, shortest-arc heading, extrapolation and freeze rules (`docs/03 §5`); OrderClient pending, accept and reject | Synthetic stream with 20% drop and ±30 ms jitter: interpolated position error vs truth ≤ 2 studs p95; heading wrap 359→1 never spins | Test output | Linear interpolation if Hermite misbehaves |
| M1-C1-05 | C1 | M1-C1-01 | `src/server/Core/WeatherService.luau` (calm only in M1), NavBlockers generation, `src/tests/studio/core/clock_skew.server.luau` | NavBlockers from MapRegions; grounding overlap query; **T-01** clock-skew probe | T-01: \|client − server\| ≤ 20 ms median with no simulated latency (Studio) | Manual procedure plus expected output | — |
| M1-C1-06 | C1 | all M1 above, C2 M1-C2-03 | `src/tests/studio/core/route_trace.server.luau`, `integration/**` | End-to-end trace test; integration **I1** | Studio: a click-confirmed route is accepted within 0.5 s; the ship turns; the chart line turns solid; progress rises | Log, SHA, recording | — |
| M1-C2-01 | C2 | I0 | `lab/physics/**`, `src/client/PhysicsDebug/MotionRecorder.luau` | Scripted runs R1 accelerate, R2 full-rudder turn, R3 coast stop, R4 roll release 10°, R5 storm beam seas 60 s; CSV output (t, x, z, heading, u, heave, pitch, roll) | Each run starts from identical state; 5 repeats are identical headless and within 1% in Studio | CSVs and a summary table | — |
| M1-C2-02 | C2 | I0 | `src/shared/Ocean/**`, tests | Real WaveField: 3 components, dispersion, exposure scale, `sampleGrid` | Periods 8.00, 6.20, 5.06 s ± 0.5%; deterministic; exposure blend continuous (max height step between adjacent 1-stud samples < 0.05 stud); bench ≤ 2× the M0 stub's per-call cost × 3 | Test and bench output | Drop to 2 components if the bench fails |
| M1-C2-03 | C2 | M1-C2-02 | `src/shared/ShipPhysics/{ShipDynamics,Autopilot,HullProfiles}.luau`, tests | Surge and Nomoto model, engine lag; pure-pursuit autopilot with look-ahead max(2L, 3 s·u) | **P-04** diameter 1,200 ± 60 studs; **P-05** stop 809.6 ± 40 studs and 128 ± 6 s; frame-rate check (dt 0.05 / 0.025 / 0.0167) final position diff < 0.5%; LEE route cross-track error ≤ 60 studs p95, no rudder sign flip faster than every 4 s | Test output | Lower autopilot gain, larger look-ahead |
| M1-C2-04 | C2 | M1-C2-02 | `src/shared/ShipPhysics/Seakeeping.luau`, tests | Plane fit and three spring-dampers, fixed 1/60 substeps | **P-01** calm drift < 0.05 stud over 600 s; **P-03** roll peak ratio 0.45–0.62, period 10 ± 0.5 s, < 1° after 5 periods from 10°; **P-02** heave/η amplitude ratio 0.8–1.05 for λ = 500 studs; stable when frame dt varies 1/240–1/15 | Test output and plots (CSV) | Increase damping if unstable, and report |
| M1-C2-05 | C2 | M1-C2-01 | `lab/physics/native/**` | **Track A:** Terrain water pool 3,000 × 3,000 studs in the lab, unanchored hull (density < 1), VectorForce thrust and torque yaw; WaterWaveSize 0 / 0.5 / 1 | Report: resting waterline (studs), visible crest height, whether the bow rises with crests, turn and stop numbers vs Track B; **decision rule** in `00` | Side-by-side recording made by you; numbers table | If native fails any of P-02/P-03/V-01, record UNSUITABLE and keep Track B |
| M1-C2-06 | C2 | M1-C3-03, M1-C3-04 | `src/client/PhysicsDebug/WaterProbeOverlay.luau` | Shows the 6 hull samples: WaveField height vs `OceanRenderer.getRenderedHeight` vs hull waterline | **V-01** mismatch measured live; CSV export | Screenshot, CSV | — |
| M1-C3-01 | C3 | I0 | `src/client/App/{Camera,Input,Selection}/**` | Ship view (low bow, orbit), overhead, chart; tweened transitions; key map (Tab, 1–9, RMB orbit, wheel) | **C-02**: 10 round trips, same selected ID, transition ≤ 1.0 s, no hitch > 50 ms | Recording, FrameLogger line | — |
| M1-C3-02 | C3 | I0 | `src/client/App/Ocean/spike/**` | EditableMesh ring-LOD spike: fine ring 600 studs at 4-stud spacing, 2 coarser rings; probe allocation; handle a nil return | Reports triangle counts, ms per frame for vertex updates, memory, and whether allocation succeeded; fallback renderer works when EditableMesh is disabled by a flag | Numbers table; FrameLogger | Bone-driven skinned grid; last resort: textured plane with heave only |
| M1-C3-03 | C3 | M1-C3-02 | `src/client/App/Ocean/**` (production) | OceanRenderer v1 on `WaveField.sampleGrid` at `t_now`; `getRenderedHeight` hook | **V-02**: rendered height at a grid vertex equals `heightAt` within 1e-4 studs; 1 ship, desktop, p95 ≤ 16.7 ms | FrameLogger, screenshot | Reduce fine-ring radius to 400 |
| M1-C3-04 | C3 | M1-C3-03, M1-C2-04 | `src/client/App/Ships/**` | Real ShipRenderer with Seakeeping; foam skirt at the waterline; `getVisualPose` hook | **V-01** p95 mismatch ≤ 0.5 stud near the camera | WaterProbe CSV from C2's tool | Thicker foam skirt |
| M1-C3-05 | C3 | M1-C3-04 | `src/client/App/Fx/**` | Wake v1 (stern Trail/Beam), bow foam | Wake starts at the hull and follows the turn about 1 s later (visual) | Recording | Particle-only wake |
| M1-C3-06 | C3 | M1-C3-01 | `src/client/App/Chart/**` | Waypoint editor (click add, right-click remove, Enter confirm, Esc cancel); pending dashed vs accepted solid; progress tick; selection persists | **C-01** icon error ≤ 2 px at default zoom vs projected world position | Screenshot plus a printed comparison | — |

## M2 — Playable five-minute mission

| ID | Owner | Depends on | Paths | Steps | Acceptance | Evidence | Fallback |
|---|---|---|---|---|---|---|---|
| M2-C1-01 | C1 | I1 | `Core/WeatherService.luau`, `Config/Missions/**` | Weather timeline I(t), WeatherChanged messages | Messages every 5 s; I(t) matches config within 0.01 | Tests | — |
| M2-C1-02 | C1 | I1 | `Core/MissionService.luau` | Load, brief (≤ 20 s), Begin, timer, StraitClosing at 60 and 30 s, closure at 300 s, docking check (radius 250, speed < 2 m/s) | Scripted headless mission reaches WIN and LOSS in the respective cases | Tests | — |
| M2-C1-03 | C1 | M2-C1-02 | `Core/ScoringService.luau` | Relay points 1/s per held zone, docking +50, joint arrival (C02 within 600 studs at docking) +25, setback −10 | Score sequences match hand-calculated fixtures | Tests | — |
| M2-C1-04 | C1 | M2-C1-01, C2 M2-C2-01 | `Sim/Eta.luau` | ETA from route length, current SeaEnv and turn penalty | **G-01**: ETA vs simulated arrival within 3% | Tests | — |
| M2-C1-05 | C1 | M2-C1-02 | `Core/AIService.luau` | Rival courier utility = value / (ETA + 10) × (1 − 0.5·contested); re-evaluate every 5 s; switch only if better by ≥ 20% (hysteresis); orders go through OrderService | **AI-01**: deterministic for a given seed; ≤ 1 target switch per 15 s; uses only public state | Tests, decision log | Fixed target list |
| M2-C1-06 | C1 | M2-C2-02 | `Core/SetbackService.luau` | CargoShifted (roll > 12° in exposure > 0.6, ≤ 1 per 60 s); Grounded (overlap with a NavBlocker → stop and 30 s Delayed) | Fixtures trigger exactly the expected setbacks | Tests | — |
| M2-C1-07 | C1 | all M2 | `integration/**` | Integration **I2** and the full-mission Studio procedure | A full 5-minute run for each route choice | Log, recording | — |
| M2-C2-01 | C2 | I1 | `Ocean/WeatherWaves.luau` | paramsFor and envAt with exposure and heading factor | Speed loss values match `docs/01 §5` within 1% | Tests | — |
| M2-C2-02 | C2 | M2-C2-01 | `ShipPhysics/Seakeeping.luau` | Server-evaluable roll estimate `Seakeeping.rollEnvelope(profile, env, heading)` (no state) for setbacks | Beam seas at I = 1 → envelope > 12°; Lee → < 6° | Tests | — |
| M2-C2-03 | C2 | I1 | `ShipPhysics/HullProfiles.luau` | Tune HULL_40 (courier R = 80 m, 2 L) | P-04 for the courier: diameter 571 ± 30 studs | Tests | — |
| M2-C2-04 | C2 | M2-C2-01 | `reports/codex2/**` | Re-run the `docs/01 §5` table with the real modules | Shortcut and Lee times within 3% of the table | Table | Adjust L_max and report the new value |
| M2-C3-01 | C3 | I1 | `App/Hud/**` | Timer, ETAs, sea-state band, score, toasts, setback banners | All MissionEvent kinds displayed (SampleData replay) | Screenshots | — |
| M2-C3-02 | C3 | I1 | `App/Chart/**` | Zones (fill and drain), route presets NARROWS and LEE with ETAs, rival icons | Zone ring progress matches ZoneState within one frame | Screenshot | — |
| M2-C3-03 | C3 | I1 | `App/Weather/**`, `App/Audio/**` | Rain, fog, sky darkening driven by I(t); engine, sea and rain audio | Visuals ramp smoothly between 0.15 and 1.0 | Recording | Fog-only storm |
| M2-C3-04 | C3 | I1 | `App/Screens/**` | Brief, Begin, end screens (win/loss reason) | Both end states reachable with SampleData | Screenshots | — |
| M2-C3-05 | C3 | I1 | `assets/visual/World/**` or code builder | Placeholder islands and port aligned to MapRegions | Visual edges within 20 studs of the config circles | Overhead screenshot with a chart overlay | — |

## M3 — Fleet scaling

| ID | Owner | Depends on | Paths | Steps | Acceptance | Evidence | Fallback |
|---|---|---|---|---|---|---|---|
| M3-C1-01 | C1 | I2 | `Sim/Snapshot.luau` | `buffer` packing, under 40 bytes per ship | 12 ships ≤ 600 bytes; round-trip exact to 0.01 stud and 0.01° | Tests | Split into two snapshots |
| M3-C1-02 | C1 | I2 | `Config/Missions/FLEET_4.luau`, `FLEET_12.luau` | Test scenarios with scripted routes, repeatable | Same ship positions at t = 60 s on every run (headless) | Tests | — |
| M3-C1-03 | C1 | M3-C1-02 | `src/tests/studio/core/server_cost.server.luau` | Time each sim tick (`os.clock`) | Server tick p95 ≤ 2 ms at 12 ships | Output | Interest management |
| M3-C2-01 | C2 | I2 | `ShipPhysics/Seakeeping.luau` | Batch sampling, distance LOD (skip pitch and roll beyond 2,000 studs) | ≤ 0.05 ms per ship per frame (Studio microbench) | Output | 30 Hz pose updates for distant ships |
| M3-C3-01 | C3 | I2 | `App/Ships/**`, `App/Fx/**` | LOD tiers (full < 600, medium < 1,500, impostor beyond); wake cap 4; spray budget | **S-01–S-06** | FrameLogger, MicroProfiler dumps | Tighter distances |
| M3-C3-02 | C3 | I2 | `App/Settings/**` | Graphics tiers Low, Medium, High (ocean ring radius, wakes, rain density) | Low tier p95 ≤ 25 ms at 12 ships on the reference PC | FrameLogger | — |
| M3-C3-03 | C3 | M3-C3-01 | `reports/codex3/**` | `PrioritizeLightingQuality` on vs off at graphics level 3 | Report the frame time and visual difference | Screenshots, numbers | — |
| M3-C1-04 | C1 | all M3 | `integration/**` | Integration **I3** | S-matrix on the integration SHA | Log | — |

## M4 — Two-player test

| ID | Owner | Depends on | Paths | Steps | Acceptance | Evidence | Fallback |
|---|---|---|---|---|---|---|---|
| M4-C1-01 | C1 | I3 | `Core/PlayerService.luau`, `OrderService` | Player 1 controls M08, player 2 controls C02 (configurable); E_NOT_OWNER enforced | Foreign orders rejected 100% | Tests, two-client log | — |
| M4-C1-02 | C1 | M4-C1-01 | `Core/ReplicationService.luau` | Late join via GetFullState; reconnect | **N-04** | Both clients' observations | — |
| M4-C1-03 | C1 | M4-C1-01 | `src/tests/studio/core/net_*.luau` | N-01–N-05 harness; per-client position log at a shared serverTime | **N-01–N-05** | Logs from both clients | Raise the interpolation delay to 0.3 s |
| M4-C2-01 | C2 | I3 | `src/tests/studio/physics/determinism.luau` | Compare WaveField and Seakeeping outputs on server and both clients at the same (x, z, t) | Identical to 1e-6 | Output from three peers | — |
| M4-C3-01 | C3 | I3 | `App/Hud/**`, `App/Chart/**` | Ally tint, control labels, "Signal weak" banner bound to `store:health()` | Banner appears at a 0.4 s gap and clears on recovery | Recording | — |
| M4-C1-04 | C1 | all M4 | `integration/**` | Integration **I4** | N-matrix PASS | Log | — |

## M5 — Polish

| ID | Owner | Depends on | Paths | Steps | Acceptance | Evidence | Fallback |
|---|---|---|---|---|---|---|---|
| M5-C3-01 | C3 | I4 | `assets/visual/Ships/**`, `reports/codex3/art-pipeline.md` | Blender → FBX → Studio import (by you) → MeshPart + SurfaceAppearance (painted metal roughness about 0.5, wet deck about 0.25, normal map) | Hull within the triangle budget (≤ 20k per hull); silhouette readable at 1,500 studs | Screenshots, triangle counts | Keep the placeholder hull with better materials |
| M5-C3-02 | C3 | I4 | `App/Weather/**`, Lighting presets | Sunrise and storm presets; comparison shots against the reference brief | Planner approval of side-by-side shots | Screenshots | — |
| M5-C3-03 | C3 | I4 | `App/Fx/**`, `App/Audio/**` | Wake and foam v2, spray, horn, rain and wind layers | Wake still follows the turn; no p95 regression > 1 ms | Recording, FrameLogger | — |
| M5-C3-04 | C3 | M5-C3-01–03 | `reports/codex3/**` | Weak-device run (you, on a real device) | p95 ≤ 33.3 ms, or document the fallback tier | FrameLogger line plus device model | Low tier default on mobile |
| M5-C2-01 | C2 | I4 | `ShipPhysics/**` | Motion feel tuning from playtest notes (only through HullProfiles values) | P-tests still pass | Tests | — |
| M5-C1-01 | C1 | I4 | `Core/**` | Bug fixes; local settings persistence | No new errors in a 10-minute soak | Log | — |
| M5-C1-02 | C1 | all M5 | `integration/**` | Integration **I5** | Gate checks | Log | — |

## M6 — Release readiness

| ID | Owner | Depends on | Paths | Steps | Acceptance | Evidence | Fallback |
|---|---|---|---|---|---|---|---|
| M6-C1-01 | C1 | I5 | `Core/**`, `reports/codex1/security.md` | Review every remote: types, rates, ownership, payload sizes | No unvalidated input path | Review table | — |
| M6-C1-02 | C1 | I5 | `integration/**` | Publish to a private place (by you); 2 real accounts; smoke test | Full mission runs in the published place | Both players' notes | — |
| M6-C3-01 | C3 | I5 | `App/Ocean/**` | EditableMesh in the published place (account verification gate); fallback proven by flag | Ocean visible in both modes | Screenshots | Ship with the fallback renderer |
| M6-C3-02 | C3 | I5 | `App/**` | Accessibility: text scale, colour-blind route colours (dash patterns as well as colour) | Readable at 1280×720 | Screenshots | — |
| M6-C2-01 | C2 | I5 | `src/tests/unit/physics/**` | Freeze the regression suite; NaN and limit guards | All P-tests green | Output | — |
| M6-C1-03 | C1 | all M6 | `integration/**` | Integration **I6**, tag `v0.1.0-release` | Every mandatory test PASS on the release SHA | Log | — |

---

## Cinematics lane (Gemini Omni, CIN) and in-engine cutscenes (Gemini 4 Neon, C3)

| ID | Owner | Depends on | Paths | Steps | Acceptance | Evidence | Fallback |
|---|---|---|---|---|---|---|---|
| CIN-01 | CIN | docs/10 | `media/storyboards/**` (committed by you) | Shot lists for the intro (≤ 20 s), strait-closing sting (2–3 s), win and loss (6–10 s), with camera positions in metres relative to *Lantern*, FOV, moves, easing | Every shot is buildable with simple camera tweens; no cut faster than 2 s; durations add up | Text file | The director simplifies the shots |
| CIN-02 | CIN | docs/10 | `media/trailer/**` | 30 s teaser beat sheet; at least two-thirds of the time is gameplay capture | Beats are timed and each is labelled CAPTURE or OMNI | Text file | — |
| CIN-03 | CIN | CIN-01 | `media/MANIFEST.md` (links; videos stored outside Git) | Mood clips M1–M6 from `docs/09` | Clips follow the rules (no military content, no text, no real brands); you approve the look | Links, prompts, keep/redo notes | Re-prompt with edits |
| M2-C3-06 | C3 | CIN-01, I1 | `src/client/App/Cinematics/**` | Cutscene player: a data-driven shot list (positions relative to a ship, FOV, duration, easing); intro, sting, win and loss; skippable; input locked during shots | Shot timings match CIN-01 within 0.1 s; the skip key works; the chart and selection state are unchanged afterwards | Recording | Single static camera per beat |
| M5-CIN-04 | CIN | I4 | `media/trailer/**` | Edit the teaser from your Studio gameplay captures plus Omni title and mood shots | 30 s ± 2; generated shots labelled in the edit notes | Video link | Gameplay-only cut |

## Integration order (every gate)

1. C1 contract or config changes, if any (others rebase onto them).
2. C1 remaining branches.
3. C2 branches (physics), then rerun every P-test.
4. C3 branches (visual), then rerun the V and C tests.
5. Headless suite → `rojo build` ×3 → ownership check → integration SHA reported → your Studio procedure → planner review → fast-forward `main`, tag.

## Undoing a failed integration (without discarding other work)

- Each branch is merged with `--no-ff`, so it is one merge commit. To remove one session's change: `git revert -m 1 <merge-sha>` on the integration branch, then re-run the suite. The other sessions' merges stay.
- If several merges interact: rebuild the integration branch from `main`, merging only the branches that passed. Keep the failing branch untouched for its owner to fix.
- `main` only ever moves by fast-forward to a reviewed integration SHA. Never rewrite `main`.
- Zip-drop fallback: restore that owner's paths from the previous accepted drop, using its `MANIFEST.txt`.
