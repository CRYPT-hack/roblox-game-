# 03 — Interface contract v0.1.0

Status: **DRAFT FOR M0**, written by the planner on 14 Dec 2026. Codex 1 transcribes it into `src/shared/Contracts/` (task M0-C1-02). After that, **only Codex 1 edits the declarations**, and only once the planner has reviewed the impact on consumers.

Versioning: semver string `CONTRACT_VERSION = "0.1.0"`.
- **Patch:** comments or docs only.
- **Minor:** add an optional field or a new message. Consumers must ignore unknown fields.
- **Major:** rename, remove or change the meaning or units of anything. Requires the planner's sign-off and updates to every consumer in the same integration.

Every network message carries `v`. The server rejects orders whose major or minor version differs from its own (`E_VERSION`). Clients log a warning and show "Update required" when a snapshot's major version differs.

## 1. Units, axes, conventions

| Item | Convention |
|---|---|
| Length | **studs** everywhere in code and network. Config may state metres with the suffix `_m`, converted by `Units.M_TO_STUDS = 1/0.28` |
| Speed | studs/s (`_sps`). The HUD may display knots or m/s |
| Angles | **degrees** in data and network (`_deg`). Radians only inside math functions |
| Heading | 0 = north = −Z, 90 = east = +X, clockwise, normalised to [0, 360) |
| Up axis | +Y. `SEA_LEVEL_Y = 0` |
| 2D world position | `Vec2 = { x: number, z: number }` (studs). Pure modules use plain tables, never `Vector3` |
| Time | seconds (`number`) from `workspace:GetServerTimeNow()`, called `serverTime`. `missionTime = serverTime − mission.startServerTime` |
| Mass | tonnes (`_t`) in config only |
| Roll sign | positive = starboard side down. Pitch sign: positive = bow up |

## 2. Rates

| Stream | Producer | Rate | Transport |
|---|---|---|---|
| Server simulation step | C1 SimulationService | 20 Hz fixed (dt = 0.05) | — |
| StateSnapshot | C1 ReplicationService | 10 Hz | `UnreliableRemoteEvent` |
| WeatherChanged | C1 WeatherService | on change and every 5 s | `RemoteEvent` |
| RouteChanged, OrderResult, MissionEvent | C1 | on event | `RemoteEvent` |
| Client render | C3 | display rate; seakeeping at a fixed 1/60 substep | — |
| Interpolation delay | C1 Net | 0.20 s (Tuning `INTERP_DELAY_S`) | — |

## 3. Identifiers

| Name | Type | Rule | Example |
|---|---|---|---|
| `ShipId` | string | `^[A-Z]%d%d$`, unique within a mission | `"M08"`, `"C02"`, `"R11"`, `"R14"` |
| `Team` | string enum | `"BLUE"` \| `"RED"` | |
| `ShipClassId` | string | key into `Config/ShipClasses` | `"SupportM"`, `"Courier"` |
| `HullProfileId` | string | key into `ShipPhysics/HullProfiles` (C2) | `"HULL_84"`, `"HULL_40"` |
| `OrderId` | string | `"<userId>-<seq>"` (AI: `"AI-<seq>"`) | `"1234567-7"` |
| `ZoneId` | string | key into the mission's zones | `"ALPHA"`, `"BRAVO"`, `"PORT"` |

## 4. Messages and types

### 4.1 Order (client → server, `Remotes.Order`, RemoteEvent). Producer C1 OrderClient (UI intent from C3); consumer C1 OrderService

| Field | Type | Unit | Required | Notes |
|---|---|---|---|---|
| v | string | — | yes | `"0.1.0"` |
| orderId | string | — | yes | ≤ 32 chars |
| shipId | ShipId | — | yes | |
| kind | `"SetRoute"` \| `"SetSpeed"` \| `"Hold"` \| `"ClearRoute"` | — | yes | |
| waypoints | {Vec2} | studs | SetRoute | 1–8 points, finite, inside map bounds |
| speed | `"Stop"` \| `"Slow"` \| `"Half"` \| `"Cruise"` \| `"Flank"` | — | SetRoute, SetSpeed | Flank only if the class allows it |
| issuedAt | number | s (serverTime) | yes | Diagnostics only. Never trusted |

### 4.2 OrderResult (server → issuing client, RemoteEvent). Producer C1; consumers C1 Net, C3 UI

| Field | Type | Notes |
|---|---|---|
| v | string | |
| orderId | string | echoes the order |
| shipId | ShipId | |
| accepted | boolean | |
| code | ErrorCode | `"OK"` when accepted |
| routeVersion | integer | the ship's new or current route version |
| serverTime | number | when it was applied |

### 4.3 ErrorCode (enum, `Contracts/Errors`)

`OK`, `E_VERSION`, `E_BAD_FORMAT`, `E_UNKNOWN_SHIP`, `E_NOT_OWNER`, `E_MISSION_STATE`, `E_TOO_MANY_WAYPOINTS`, `E_OUT_OF_BOUNDS`, `E_LAND`, `E_SPEED_NOT_ALLOWED`, `E_RATE_LIMIT`, `E_INTERNAL`. Each code has a player-facing text in `Errors.text[code]`.

### 4.4 ShipState (one entry of a snapshot). Producer C1 (values computed by C2's ShipDynamics and Autopilot); consumers C1 Net, C3 renderer, chart and HUD

| Field | Type | Unit | Notes |
|---|---|---|---|
| id | ShipId | | |
| team | Team | | |
| class | ShipClassId | | |
| pos | Vec2 | studs | hull reference point (midship, waterline) |
| heading_deg | number | deg | |
| speed_sps | number | studs/s | signed, along the heading |
| yawRate_dps | number | deg/s | positive = turning clockwise |
| rudder | number | −1..1 | positive = starboard |
| throttle | number | 0..1 | engine output after lag |
| speedSetting | speed enum | | last commanded |
| routeVersion | integer | | |
| wpIndex | integer | | next waypoint, 1-based; 0 = no route |
| routeProgress | number | 0..1 | fraction of the current route length completed |
| flags | integer bitfield | | 1 Docked, 2 Grounded, 4 Delayed, 8 CargoShifted, 16 InZone, 32 Holding |
| cargo | number | 0..100 | game-only integrity score (support ships) |

### 4.5 StateSnapshot (server → all clients, `Remotes.StateSnapshot`, UnreliableRemoteEvent)

| Field | Type | Notes |
|---|---|---|
| v | string | |
| seq | integer | strictly increasing; clients drop any `seq ≤ lastSeq` |
| serverTime | number | sim time of the tick the states belong to |
| ships | {ShipState} | all ships in M0–M3. Interest management is a later option |

Encoding: plain tables in v0.1.0. `Sim/Snapshot.encode/decode` exists from M0 so C1 can switch to `buffer` packing in M3 without changing consumers.

### 4.6 RouteChanged (server → all, RemoteEvent)

`{ v, shipId, routeVersion, waypoints: {Vec2}, speed, serverTime }`. An empty `waypoints` list means the route was cleared.

### 4.7 WeatherState (server → all, `Remotes.WeatherChanged`, RemoteEvent). Producer C1 WeatherService; consumers C2 WeatherWaves, C3 visuals and audio

| Field | Type | Unit | Notes |
|---|---|---|---|
| v | string | | |
| seq | integer | | |
| serverTime | number | s | |
| intensity | number | 0..1 | storm intensity I |
| windFrom_deg | number | deg | direction the wind comes from (waves travel the opposite way) |
| windSpeed_mps | number | m/s | cosmetic and audio |
| rain | number | 0..1 | cosmetic |
| visibility | number | 0..1 | 1 = clear (fog and haze) |
| timeline | {t: number, I: number}[] | s, 0..1 | full schedule, so clients can evaluate I(t) between messages |
| straitClosesAt | number | serverTime | |

### 4.8 Wave sampling API (C2 owns the code; signatures fixed here)

```luau
-- Ocean/WaveField  (pure, Sh)
export type WaveComponent = { amp: number, wavelength: number, dir_deg: number, phase: number } -- studs, studs, travel heading, rad
export type WaveParams = { version: string, seaLevelY: number, components: {WaveComponent}, exposureScale: (x: number, z: number) -> number }
WaveField.heightAt(x: number, z: number, t: number, p: WaveParams): number              -- studs relative to world Y (includes seaLevelY)
WaveField.sample(x: number, z: number, t: number, p: WaveParams): (number, number, number, number) -- height, nx, ny, nz (unit normal)
WaveField.sampleGrid(x0, z0, step, nx, nz, t, p, out: {number}): ()                    -- fills heights row-major; no allocation
WaveField.FLAT: WaveParams                                                               -- flat sea, for tests and the M0 stub

-- Ocean/WeatherWaves (pure, Sh)
export type SeaEnv = { speedLossFactor: number, exposure: number, waveFrom_deg: number, intensity: number }
WeatherWaves.paramsFor(weather: WeatherState, mapRegions): WaveParams
WeatherWaves.envAt(weather: WeatherState, mapRegions, x: number, z: number, heading_deg: number, t: number): SeaEnv
```
Rules:
- `heightAt` must be **deterministic**, error-free and allocation-free. NaN or infinite input returns `seaLevelY` and increments `WaveField.stats.badInput`.
- The physics height includes **only** the listed components. Cosmetic detail is applied by C3 as normal maps and never moves vertices that are used to judge the waterline.

### 4.9 Ship physics API (C2 owns; signatures fixed here)

```luau
export type PlanarState = { x: number, z: number, heading_deg: number, u_sps: number, r_dps: number, throttle: number, rudder: number }
export type Control = { throttleTarget: number, rudderTarget: number }      -- 0..1, -1..1
export type PoseState = { heave: number, heaveVel: number, pitch_deg: number, pitchVel: number, roll_deg: number, rollVel: number, acc: number }
export type Pose = { y: number, pitch_deg: number, roll_deg: number }       -- y = hull reference world Y
ShipDynamics.step(s: PlanarState, c: Control, env: SeaEnv, profile: HullProfile, dt: number): PlanarState
Autopilot.step(s: PlanarState, waypoints: {Vec2}, wpIndex: number, speedSetting, profile: HullProfile): (Control, number) -- returns control, new wpIndex
Seakeeping.new(profile: HullProfile): PoseState
Seakeeping.step(ps: PoseState, profile: HullProfile, s: PlanarState, t: number, p: WaveParams, dt: number): Pose
HullProfiles.get(id: HullProfileId): HullProfile   -- length, beam, draft (studs), mass_t, drag a/b, K, tau_r, periods, damping, samplePoints
```

### 4.10 MissionEvent (server → all, RemoteEvent). Producer C1; consumers C3 HUD, chart and audio

`{ v, seq, serverTime, kind, data }`. `kind` is one of:

| kind | data |
|---|---|
| `MissionLoaded` | `{ missionId, briefing, zones: {ZoneId → {center: Vec2, radius}}, routes: {name → {Vec2}}, straitClosesAt }` |
| `MissionStarted` | `{ startServerTime }` |
| `ZoneState` | `{ zoneId, holder: Team?, contested: boolean, progress: 0..1 }` |
| `Score` | `{ BLUE: number, RED: number, reason: string, delta: number, team: Team }` |
| `Setback` | `{ shipId, kind: "CargoShifted"\|"Grounded"\|"Delayed", duration_s: number }` |
| `ShipDocked` | `{ shipId, missionTime }` |
| `StraitClosing` | `{ secondsLeft: number }` (sent at 60 and 30 s) |
| `MissionEnded` | `{ result: "WIN"\|"LOSS", reason: string, score: {BLUE, RED} }` |

### 4.11 GetFullState (RemoteFunction, client → server, for late join or resync)

Returns `{ v, snapshot: StateSnapshot, routes: {ShipId → RouteChanged}, weather: WeatherState, mission: { loaded, started, ended, zones, score, controlledTeam } }`.

### 4.12 Client state store API (C1 `client/Net` → consumed by C3 `App` and C2 `PhysicsDebug`)

`ClientStateStore` and `FakeStateFeed` implement the **same** API:

```luau
store:getShipIds(): {ShipId}
store:getLatest(id: ShipId): ShipState?               -- newest snapshot entry
store:planarAt(id: ShipId, t: number): PlanarState?   -- interpolated / extrapolated; t is serverTime
store:getRoute(id: ShipId): RouteChanged?
store:getWeather(): WeatherState
store:getMission(): { loaded, started, ended, zones, score, controlledTeam, missionTime: number }
store:renderTime(): number                            -- GetServerTimeNow() - INTERP_DELAY_S
store:health(): { lastSeq: number, gap_s: number, extrapolating: boolean, frozen: boolean }
store.ShipAdded / ShipRemoved / RouteChanged / WeatherChanged / MissionEvent : signal (:Connect(fn))

orderClient:setRoute(id, waypoints, speed): OrderId
orderClient:setSpeed(id, speed): OrderId
orderClient:hold(id): OrderId
orderClient:clearRoute(id): OrderId
orderClient.OrderPending / OrderAccepted / OrderRejected : signal (orderId, shipId, code?)
```
`Main.client.luau` passes `{ store, orderClient, contracts }` to `App.ClientApp.start(deps)` and `PhysicsDebug.start(deps)`. Setting the attribute `UseFakeFeed = true` on `StarterPlayerScripts.Client` makes Main use FakeStateFeed.

### 4.13 Debug hooks (dev builds only)

- C3 `App/Ocean/OceanRenderer` exposes `OceanRenderer.getRenderedHeight(x, z): number?`, the height of the drawn mesh at (x, z), or nil outside the fine ring.
- C3 `App/Ships/ShipRenderer` exposes `ShipRenderer.getVisualPose(id): (CFrame?, PoseState?)`.
- C2 `PhysicsDebug` reads both to measure waterline mismatch. Neither hook may change game state.

## 5. Error behaviour

| Situation | Behaviour |
|---|---|
| Invalid order | Rejected with a code; no state change; the server logs it at DEBUG level, throttled to 1 per s per player |
| Order spam | More than 5 per s per player gives `E_RATE_LIMIT`; more than 50 in 10 s logs a WARN |
| Missing snapshots | Interpolate inside the buffer. If the gap exceeds 0.4 s, extrapolate with the last speed and yaw rate for up to 1.0 s, then freeze and show "Signal weak" |
| Out-of-order snapshot | Dropped (seq check) |
| Unknown ship in a snapshot | Client creates the visual through C3's ShipRenderer from `class`; unknown class → placeholder box |
| Ship missing from a snapshot | Remove after 2 consecutive snapshots without it |
| WaveField bad input | Return `seaLevelY`; count it; never throw |
| Seakeeping instability (\|roll\| > 60° or NaN) | Reset the PoseState to zero, count it, log WARN once |
| Server module error inside a tick | Caught per ship with `pcall`; the ship gets flag `Delayed`; ERROR logged; the sim continues |
| Contract major-version mismatch | Order: `E_VERSION`. Client: banner "Update required"; no crash |

## 6. Worked example (one SetRoute)

The player confirms the **Lee passage** for M 08 at missionTime 4.0 s (serverTime 1765712400.000 + 4.0).

```luau
-- client → server  (Remotes.Order)
{ v = "0.1.0", orderId = "1234567-7", shipId = "M08", kind = "SetRoute",
  waypoints = { { x = -1931.5, z = 0.0 }, { x = 0.0, z = -3214.3 } },
  speed = "Cruise", issuedAt = 1765712404.012 }

-- server → client  (Remotes.OrderResult)
{ v = "0.1.0", orderId = "1234567-7", shipId = "M08", accepted = true, code = "OK",
  routeVersion = 2, serverTime = 1765712404.050 }

-- one ship in the next StateSnapshot (seq 41, serverTime 1765712404.100)
{ id = "M08", team = "BLUE", class = "SupportM",
  pos = { x = -2.8, z = 3185.9 }, heading_deg = 359.2, speed_sps = 28.57, yawRate_dps = -0.9,
  rudder = -0.35, throttle = 1.0, speedSetting = "Cruise", routeVersion = 2, wpIndex = 1,
  routeProgress = 0.0038, flags = 0, cargo = 100 }
```
Checks a reviewer can reproduce:
- Route length = 3750 + 3750 = 7500 studs = 2.1 km.
- Calm ETA = 7500 / 28.571 = 262.5 s.
- Progress 0.0038 × 7500 ≈ 28.5 studs, roughly one second at cruise after acceptance.
- Leg 1 bearing = atan2(dx, −dz) = atan2(−1931.5, 3214.3) = −31.0°, i.e. **329.0°**. The rudder is negative (turning to port) while the heading swings from 0° toward 329°.

## 7. Sample data and temporary substitutes (so all three sessions can start on day 1)

| Substitute | Owner | Path | Behaviour | Removed when |
|---|---|---|---|---|
| `SampleData` | C1 | `Contracts/SampleData.luau` | The worked example above, plus a 4-ship snapshot, a calm and a storm WeatherState, and a MissionLoaded for STRAIT_01 | never (fixtures) |
| `FakeStateFeed` | C1 | `client/Net/FakeStateFeed.luau` | Same API as ClientStateStore. Drives M08 around the Lee route at 28.57 studs/s and C02 on a circle. Accepts orders locally and echoes OrderResult after 150 ms | kept for labs and tests |
| `WaveField` stub | C2 | `Ocean/WaveField.luau` | M0: final signatures; flat sea except an optional single test sine (`amp = 2`, `λ = 357.1`, `dir = 270`) | replaced in M1 (same file) |
| `Seakeeping` stub | C2 | `ShipPhysics/Seakeeping.luau` | M0: returns `y = −draft`, pitch 0, roll 0 | replaced in M1 |
| `ShipDynamics` / `Autopilot` stub | C2 | `ShipPhysics/*` | M0: straight-line kinematic mover at the commanded speed, instant turns toward the next waypoint | replaced in M1 |
| Placeholder hulls | C3 | `App/Ships/PlaceholderHull.luau` | Builds a 300 × 50 × 30-stud box hull with a bridge block in code | replaced in M5 |
| Placeholder world | C3 | `App/World/PlaceholderWorld.luau` (lab only) | Islands as cylinders from `Config/MapRegions` | replaced in M2 |
| Placeholder HullCollision | C2 | built in code by `HullProfiles` if the asset is missing | box matching length, beam and draft | replaced when the asset lands |

Consumers must code only against the signatures above, never against stub internals.
