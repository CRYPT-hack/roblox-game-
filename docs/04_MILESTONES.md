# 04 — Milestones, parallel work and the critical path

Rev. P-001, 14 Dec 2026. Effort is in **person-days (pd)** of focused session work, as ranges. Confidence is the planner's probability that the actual figure lands inside the range. "Elapsed" is calendar working days, including review, integration and your Studio checks.

Legend: ★ = on the critical path.

## M0 — Setup and contract (empty project → bootable skeleton)

| | Codex 1 | Codex 2 | Codex 3 |
|---|---|---|---|
| Work | ★ Repo, toolchain, Rojo projects, Contracts v0.1.0, Config/STRAIT_01, test runner, ownership check, Main entry points, Remotes, FakeStateFeed, integration I0 | WaveField / Seakeeping / ShipDynamics / Autopilot **stubs with final signatures**, HullProfiles data, unit tests for the stubs, physics lab project | ClientApp skeleton, placeholder hull and world from config, basic camera (ship / overhead), empty chart frame with ship icons from FakeStateFeed, visual lab project |
| Prerequisites | none | `docs/03` (can start from the document before C1's Contracts land) | `docs/03`; FakeStateFeed API from the document |
| Runs in parallel | all three from day 1 | | |
| Must wait | — | Merge waits for C1's Contracts commit (rebase onto it) | Merge waits for C1's Contracts and FakeStateFeed |
| Effort | 2–3 pd | 1–1.5 pd | 1–2 pd |
| Exit gate (I0) | `lune run tools/test` all green; `rojo build` succeeds for all three projects; ownership check clean; in Studio: Play shows the placeholder hull moving on FakeStateFeed and its icon on the chart; no errors in Output | | |

Elapsed 3–4 days. Confidence 80%.

## M1 — One ship at sea (desktop)

| | Codex 1 | Codex 2 | Codex 3 |
|---|---|---|---|
| Work | SimulationService (20 Hz fixed), ShipRegistry, OrderService with full validation, ReplicationService, ClientStateStore + Interpolator, OrderClient, Clock skew test T-01, integration I1 | ★ Real WaveField (3 components + exposure), Seakeeping (plane fit + spring-dampers), ShipDynamics + Autopilot (surge/Nomoto), HullCollision asset, reproducible TestCourse, **native Terrain water comparison**, motion tests P-01–P-06, WaterProbeOverlay | ★ OceanRenderer (ring LOD, EditableMesh with bone-mesh fallback), real ShipRenderer using Seakeeping, wake v1, ship / overhead / chart transitions, chart route drawing with pending/accepted states, selection kept across views, frame-time logger |
| Prerequisites | I0 | I0 | I0; C2's real WaveField for the final waterline check (can start against the stub) |
| Runs in parallel | All three. C3 builds the renderer on the stub and swaps in the real WaveField when C2 delivers (same signature) | | |
| Must wait | Server integration of real ShipDynamics needs C2's M1-C2-03 | Native-versus-procedural verdict needs C3's renderer for the visual half (C2 can measure motion alone) | Waterline test V-01 needs C2's M1-C2-02 and M1-C2-04 |
| Effort | 4–6 pd | 7–11 pd | 7–10 pd |
| Exit gate (I1) | P-01–P-06, V-01, V-02, C-01, C-02, T-01 pass; route-command trace works end to end in Solo Play; a short recording of turn, stop and roll decay is reviewed | | |

Elapsed 10–14 days. Confidence 60%. **Decision gate after M1:** move beyond one ship only if P-03, P-05, V-01 and C-02 pass on the integrated revision and the 1-ship desktop p95 frame time is ≤ 16.7 ms.

## M2 — Playable five-minute solo mission

| | Codex 1 | Codex 2 | Codex 3 |
|---|---|---|---|
| Work | ★ WeatherService timeline, MissionService (briefing, Begin, timer, closure), zones and relay points, ScoringService, setbacks (CargoShifted, Grounded), AIService (rival courier utility choice, rival support routing), ETA calculator, mission tests G-01–G-04, AI-01 | WeatherWaves.envAt speed loss and exposure blend, roll-threshold signal for CargoShifted, courier hull profile HULL_40, grounding geometry check helper, tuning pass against `01_DESIGN_NUMBERS` | HUD (timer, ETAs, sea-state band, score, toasts), chart zones and route presets, mission brief and end screens, weather visuals v1 (rain, fog, sky darkening), placeholder world islands matched to MapRegions, audio v1 (engine, sea, rain) |
| Prerequisites | I1 | I1 | I1; MissionEvent kinds from the contract |
| Runs in parallel | All three. C3 uses SampleData MissionEvents until C1's MissionService lands | | |
| Must wait | Setbacks need C2's roll signal (M2-C2-02) | — | End-to-end HUD check waits for I2 |
| Effort | 8–12 pd | 2–4 pd | 6–9 pd |
| Exit gate (I2) | A full 5-minute run is winnable and losable both ways; the shortcut/Lee decision behaves as in `01_DESIGN_NUMBERS` within 3%; the AI makes visible decisions; no errors in a 10-minute soak | | |

Elapsed 10–14 days. Confidence 55%.

## M3 — Fleet scaling (1, 4 and 12 ships)

| | Codex 1 | Codex 2 | Codex 3 |
|---|---|---|---|
| Work | Snapshot buffer encoding, payload measurement (U5), server tick profiling, multi-ship test scenarios FLEET_4 and FLEET_12 | Seakeeping batching (one wave grid read per ship per frame), cost per ship ≤ 0.05 ms, LOD-friendly pose (skip roll and pitch beyond 2,000 studs) | ★ Visual LOD tiers, impostors beyond 1,500 studs, wake cap, spray budget, chart at 12 ships, `PrioritizeLightingQuality` test, perf runs S-01–S-06 |
| Prerequisites | I2 | I2 | I2 |
| Runs in parallel | All three | | |
| Must wait | — | — | Perf sign-off waits for C1's scenarios |
| Effort | 3–5 pd | 2–3 pd | 4–7 pd |
| Exit gate (I3) | S-matrix thresholds met on the reference PC (desktop) or a documented fallback applied; network ≤ 15 KB/s per client at 12 ships | | |

Elapsed 6–9 days. Confidence 50%.

## M4 — Two-player test

| | Codex 1 | Codex 2 | Codex 3 |
|---|---|---|---|
| Work | ★ Team and ship assignment per player, GetFullState late join, rate limits, interpolation tuning, two-client tests N-01–N-05, exploit checks (malformed and foreign orders) | Determinism check: same WaveField output on server and both clients (V-02 across clients) | Second-player UX (who controls what, ally ships tinted), reconnect banner, "Signal weak" indicator, both-client observation tooling |
| Prerequisites | I3 | I3 | I3 |
| Runs in parallel | All three | | |
| Must wait | — | — | Final two-client observation waits for I4 |
| Effort | 5–8 pd | 1–2 pd | 2–4 pd |
| Exit gate (I4) | N-01–N-05 pass with Network Simulator (100 ms, 20 ms jitter, 0.5% loss); late join at 120 s correct within 3 s | | |

Elapsed 7–10 days. Confidence 45%.

## M5 — Polish (look, sound, weaker devices)

| | Codex 1 | Codex 2 | Codex 3 |
|---|---|---|---|
| Work | Graphics-quality telemetry hooks, settings persistence (local only), bug fixes from playtests | Final tuning of motion feel, wake sampling points for C3, storm tuning against playtest notes | ★ Blender-to-Studio pipeline for M 08 and C 02, PBR materials (painted metal and wet deck roughness), sunrise and storm comparison shots, foam and wakes v2, sound pass, graphics settings menu, weak-device run |
| Prerequisites | I4 | I4 | I4; your imported meshes |
| Runs in parallel | All three | | |
| Must wait | — | — | Weak-device sign-off needs a real device run by you |
| Effort | 2–3 pd | 2–4 pd | 9–14 pd |
| Exit gate (I5) | Sunrise and storm comparison approved; weak device p95 ≤ 33.3 ms or fallback tier documented | | |

Elapsed 10–16 days. Confidence 40%.

## M6 — Release readiness

| | Codex 1 | Codex 2 | Codex 3 |
|---|---|---|---|
| Work | ★ Published-place smoke test, server-error budget, security review of all remotes, final docs, version tag | Physics regression suite frozen, numerical guard review | EditableMesh in the published place (verification gate) with the fallback proven, accessibility pass (text size, colour-blind route colours), onboarding text |
| Prerequisites | I5 | I5 | I5 |
| Effort | 3–5 pd | 1–2 pd | 2–3 pd |
| Exit gate (I6) | Every mandatory test in `06_TEST_MATRIX` PASS on the release SHA in a published (private) place with 2 real accounts | | |

Elapsed 4–7 days. Confidence 55%.

## Critical path (earliest completion)

M0-C1-01 Contracts → M0-C1-04 test runner → **I0** → M1-C2-02 WaveField → M1-C2-03 ShipDynamics + Autopilot → M1-C2-04 Seakeeping → M1-C3-04 ShipRenderer (real) → M1-C1-06 end-to-end order trace → **I1** → M2-C1-02 MissionService → M2-C1-05 AIService → **I2** → M3-C3-01 visual LOD → **I3** → M4-C1-01 team assignment + late join → **I4** → M5-C3 art and weather → **I5** → M6-C1 release checks → **I6**.

## Totals and what three sessions can really speed up

| | Effort (pd) | Elapsed (working days) |
|---|---|---|
| Codex 1 | 27–42 | |
| Codex 2 | 16–27.5 | |
| Codex 3 | 31–49 | |
| **All sessions** | **74–118.5** | **50–74** |
| One developer doing everything in sequence (no integration overhead) | about 67–107 | about 67–107 |

The expected speed-up is about **1.3–1.5× (67–107 ÷ 50–74), not 3×**, for three reasons:
1. **Codex 2 is lightly loaded after M1.** Physics is front-loaded, and later milestones are dominated by Codex 3 (visuals) and Codex 1 (game and network).
2. **Integration gates are serial.** Each needs your Studio run (0.5–1 day each, 7 gates in all) and a planner review.
3. **Contract changes serialise everyone.** A single major change costs about 1 day across all three sessions.

Three sessions help most in **M1** and **M2**, where physics, rendering and gameplay are genuinely independent behind the contract.

To shorten the critical path:
- Keep FakeStateFeed and SampleData current so Codex 3 never waits.
- Let Codex 2 take M5 motion-feel work early, as soon as I1 passes.
- Batch your Studio checks into a single session per gate using the exact procedures in `05_TASKS.md`.
