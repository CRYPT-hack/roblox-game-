# 06 — Test matrix

Rev. P-001, 14 Dec 2026. All thresholds are **targets** until they have been measured once on the reference hardware. After the first measurement the planner may tighten or relax a target, recording the reason in the tracker. "H" = headless (Lune, deterministic). "S" = Studio (you run it). "R" = real device.

## 1. Ship motion and water (owner C2 unless stated)

| ID | Test | Where | Procedure | Pass threshold | Why this threshold |
|---|---|---|---|---|---|
| P-01 | Calm rest | H + S | HULL_84 at rest, FLAT sea, 600 s | Heave drift < 0.05 stud; \|pitch\|, \|roll\| < 0.05° | Proves mass/buoyancy balance with no slow sinking or creep |
| P-02 | Long-wave heave tracking | H | Single wave λ = 500 studs, amp 4 studs, 120 s, **beam-on (ship heading 0°, wave travelling 270°)**. Also record 45° and head-on, no limit | Beam-on heave / wave amplitude 0.80–1.05; phase lag < 1.0 s | Beam-on, the whole hull sits on one part of the wave and should ride it. Head-on, a 300-stud hull spans much of the wave and rightly moves less |
| P-03 | Roll recovery | H + S | Release from 10° roll in calm water | Successive peak ratio 0.45–0.62; period 10 ± 0.5 s; < 1° within 5 periods | Matches the design ζ = 0.10 (0.53/cycle). Heavy ships should take several slow rolls to settle |
| P-04 | Turning circle | H + S | Cruise, full rudder, 400 s, measure steady diameter | M08: 1,200 ± 60 studs; C02: 571 ± 30 studs; 5 repeats within 1% of the median (S) | 4 L and 2 L design. 1% repeatability shows the sim is deterministic in Studio too |
| P-05 | Stopping distance | H + S | Cruise 8 m/s → Stop (coast) to < 0.25 m/s | 809.6 ± 40 studs and 128 ± 6 s; 5 repeats within 5% of the median (S) | The brief's 5% repeatability target; ±5% around the analytic answer |
| P-06 | Frame-rate independence | H | Same 120 s route at sim dt 0.05 / 0.025 / 0.0167 and render dt 1/240–1/15 | Final position diff < 0.5% of the distance travelled; pose never NaN | Players run at different frame rates; motion must not depend on fps |
| P-07 | Rough-water speed loss | H | Beam seas, I = 1, exposure 1 | Speed = 8 × (1 − 0.30) = 5.6 m/s ± 1% | Ties the motion to the route decision in `01 §5` |
| V-01a | Drawn sea matches the wave function | H + S (C4) | Compare `getRenderedHeight` with `WaveField.heightAt` within 192 studs of the focus at scale 1, storm I = 1 | p95 ≤ 0.5 stud, max ≤ 1.5 studs | The sea on screen must be the sea the ship feels |
| V-01b | Hull stays believable in the drawn sea | H + S (C2 pose, C4 sea) | HULL_84 at 0°, 45° and 90°, storm I = 1, 300 s, six hull samples | Max hull-to-sea difference < 14 studs (draft is 16.07); roll max 12–20° beam-on in open water and < 6° in the Lee | Replaces the old 0.5-stud limit, which no rigid ship can meet: even a perfect plane fit differs by 1.5–5 studs in this storm. The keel must never show |
| V-02 | Shared-function agreement | H + S | Compare `heightAt` on server, client and in the rendered vertex at the same (x, z, t) | ≤ 1e-4 stud | The same function and clock must give the same number everywhere |
| V-03 | Wake follows the turn | S (C3) | Full-rudder turn, recording | Wake begins at the stern; its curve lags the hull by 0.5–2 s | Brief: "wake starts against the hull and follows the turn a moment later" |
| T-01 | Clock skew | S (C1) | Server stamps, client compares `GetServerTimeNow()`, 120 s; then repeat with 100 ms latency | Median \|skew\| ≤ 20 ms; drift < 5 ms/min | Waves move about 0.9 studs in 20 ms at storm phase speed, the visible-error budget |

## 2. Views and chart (owner C3)

| ID | Test | Procedure | Pass threshold | Why |
|---|---|---|---|---|
| C-01 | Chart accuracy | Pause on 20 random frames; project the world position to the chart | Icon centre ≤ 2 px at default zoom; heading arrow ±2° | Players plan through the Narrows gap. At default zoom (whole map fills a 1080-px-high screen, about 0.11 px/stud) the 550-stud gap is about 60 px, so 2 px (about 18 studs) is small by comparison |
| C-02 | Camera round trips | Ship → overhead → chart → ship, 10 times, M08 selected, route active | Same selected ID 10/10; route and routeVersion unchanged; transition ≤ 1.0 s; no frame > 50 ms during transitions | Brief requirement; a 50 ms hitch is visible as a stutter |
| C-03 | Unloaded model | Zoom the chart to a ship far beyond 1,500 studs (impostor or unloaded) | Icon, highlight and route still shown; on return a simple hull appears within 0.2 s | Route data must never depend on streamed geometry |

## 3. Gameplay and server (owner C1)

| ID | Test | Where | Pass threshold | Why |
|---|---|---|---|---|
| G-01 | ETA accuracy | H | Predicted vs simulated arrival within 3% for both routes, calm and storm | The HUD's ETAs drive the main decision |
| G-02 | Order validation fuzz | H | 1,000 malformed orders: 0 errors thrown, 100% correct error codes | The server trusts no client input |
| G-03 | Mission outcomes | H | Scripted runs give WIN (dock by 300 s, score ≥ rival) and LOSS (late or outscored) | Rules are deterministic |
| G-04 | 10-minute soak | S | No errors; server memory growth < 20 MB | Catches leaks before multiplayer |
| AI-01 | Rival decisions | H | Deterministic for a seed; ≤ 1 switch per 15 s; never targets a zone it cannot reach before closure | Visible, stable AI |

## 4. Fleet scaling (C3 runs the client side, C1 the server side)

**Scenarios:** FLEET_1, FLEET_4, FLEET_12 (C1 configs, scripted identical routes). Each is run in calm water (I = 0.15) and in a storm (I = 1).

| ID | Ships / sea | Desktop p95 frame | Weak device p95 | Server tick p95 | Client memory | Network in per client |
|---|---|---|---|---|---|---|
| S-01 | 1 / calm | ≤ 16.7 ms | ≤ 33.3 ms | ≤ 0.5 ms | record baseline | ≤ 3 KB/s |
| S-02 | 1 / storm | ≤ 16.7 ms | ≤ 33.3 ms | ≤ 0.5 ms | ≤ baseline + 50 MB | ≤ 3 KB/s |
| S-03 | 4 / calm | ≤ 16.7 ms | ≤ 33.3 ms | ≤ 1.0 ms | ≤ baseline + 80 MB | ≤ 6 KB/s |
| S-04 | 4 / storm | ≤ 16.7 ms | ≤ 33.3 ms | ≤ 1.0 ms | ≤ baseline + 100 MB | ≤ 6 KB/s |
| S-05 | 12 / calm | ≤ 16.7 ms | ≤ 33.3 ms | ≤ 2.0 ms | ≤ baseline + 150 MB | ≤ 15 KB/s |
| S-06 | 12 / storm | ≤ 16.7 ms | ≤ 33.3 ms | ≤ 2.0 ms | ≤ baseline + 200 MB | ≤ 15 KB/s |

Why: 16.7 ms and 33.3 ms are 60 fps and 30 fps (from the brief, **goals**). The server tick budget leaves headroom inside the 50 ms tick. 15 KB/s keeps a weak mobile connection comfortable. Memory deltas are generous first guesses, to be tightened after the S-01 baseline.

**Fallback order if a run fails:** spray → distant wakes → fine ocean ring radius → impostor distance → rain density → shadow quality.

## 5. Two clients (owner C1, observations from both clients)

Studio **Server & Clients, 2 clients**. **Network Simulator** profile *Custom*: inbound and outbound latency 50 ms each (≈ 100 ms added RTT), jitter 20 ms, packet loss as listed (the tool caps loss at 0.50%).

| ID | Condition | Pass threshold | Why |
|---|---|---|---|
| N-01 | 0 ms, 0% | Both clients' logged M08 position at the same serverTime differ by ≤ 2 studs | Same snapshots plus same interpolation |
| N-02 | 100 ms RTT, 20 ms jitter | Order click → solid route line p95 ≤ 400 ms; position difference between clients ≤ 10 studs | Orders feel responsive; ships agree |
| N-03 | 100 ms RTT, 0.5% loss | No visible snaps > 5 studs; "Signal weak" never shown in 5 minutes | Unreliable snapshots tolerate loss |
| N-04 | Late join at missionTime 120 s | Correct ships, routes, score, weather and timer within 3 s; no duplicate ships | Full-state resync works |
| N-05 | Foreign and malformed orders from client 2 | 100% rejected (E_NOT_OWNER and others); client 1 unaffected | Server authority holds |

## 6. Measurement protocol (applies to every S and N run)

- **Hardware record** (each run): CPU, GPU, RAM, OS, display resolution and refresh rate, Roblox graphics quality level (manual 1–10 or automatic), Studio version or Player version. The weak device needs its exact model and OS version.
- **Reference desktop:** your PC (record its specs once in the tracker). **Weak device:** a real phone or tablet, or a low-end laptop. Studio's Device Simulator previews the screen and input only and is not a performance proxy.
- **Duration:** a 10 s warm-up (discarded), then 120 s recorded. **Repeats:** 3 per configuration. Report the median of the three p95 values and the worst p99.
- **Frame time:** the C3 FrameLogger (RenderStepped dt, nearest-rank percentiles) gives median, p95 and p99. For any run that fails, attach a MicroProfiler dump (Ctrl+F6 → dump) of the worst 5 s.
- **Memory:** Developer Console (F9) → Memory, total MB at start and end, plus `Stats:GetTotalMemoryUsageMb()` logged every 10 s. *Verify the exact API name in M3.*
- **Server cost:** the C1 tick timer (`os.clock` around each sim step) gives median and p95 ms. The Developer Console Server Stats are recorded as well.
- **Network:** Developer Console → Network or the `Stats` service send/receive rate per client, averaged over the 120 s. Snapshot payload bytes are logged by C1 (`#buffer` or an estimated size).
- **Motion evidence:** a short screen recording (15–30 s) of the turn, the stop and the roll release, side-on and overhead.
- **Network evidence:** each client's log of `(serverTime, shipId, x, z, heading)` every 0.5 s, plus a screenshot from each client at the same moment.
