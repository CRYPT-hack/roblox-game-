# 08 — Project tracker

**Resume point for a fresh chat:** paste this file together with `README.md` and the latest worker reports.

| Field | Value |
|---|---|
| Date | 2026-12-24 |
| Plan revision | P-004 (final run, `docs/15`) |
| Contract version | 0.1.0 live in I0, 0.2.0 approved for phase 3 |
| Integrated revision | 9132554e0c54e31c00dff3745f5e8788e116315e |
| Current milestone | Phase 1 — Ship at sea |
| Next gate | Cross-lane phase 1 checks per docs/15 |
| Reference desktop specs | *to record at the first S-run* |
| Weak device | *to choose before M5* |

## Final run integrations

- origin/c2/reviews at 35686755f047e6bbeee7e663c7c630d8b5e56015 merged in 9132554e0c54e31c00dff3745f5e8788e116315e.

- origin/c1/phase-2-integration at f5f921d971a9f8fdcacf0178d85c84f42f88b00f merged in 3ba7f519febe3488af4f7058ab43c1c3b574e589.

- origin/c4/phase-1 at 9d9b1d203366327ef635d82d08bc10f8e8cc2845 merged in 21e89158f47b5e89dd84ef004bc8344c6bb5acff.

- origin/c2/phase-1 at 0767a15909b465b981504e9901f0ca800c74a6b2 merged in 3024d9649face48e091497751fbd33d0ee9d6275.

- 629ba74 temporarily reverted the Mission 1 merge after G-01 failed with real roll. The Lee storm took 279.15 s, 20 s longer than forecast. Recheck predicted cargo delays on c1/phase-2-integration.

- origin/c2/reviews at 7d30d8d7b6a3ceabd04de36719d7c0ec54e0e2a3 merged in 9cea0345107b6adac460243482f2aca89f8b793e.

- origin/c1/phase-2 at 17426dfe84b8216cae201747b9ee0907549a3c9e merged in dc7b1e148a3ba01f725efecd047158ff6143655d.

- origin/c2/M1-C2-04 at fa99e27cd3c9dff6370e4d9cd6df2fb5a19b3b85 merged in 4e67ad566fc8592ed2367c7ffd8829213d7c6a32.

- origin/c1/phase-1 at 8e27ae2b2e8db8561e18f229032294c2ba899fd0 merged in ab53ff1a52300c3809925fbd2d4e8472c4939ed6.

## Decisions log

| Date | ID | Decision | Reason |
|---|---|---|---|
| 2026-12-14 | D-001 | Baseline ocean = procedural shared `WaveField`; native Terrain water is a comparison track only (M1-C2-05) | Terrain wave size runs 0–1 with no unit, wave params are reported as visual-only, and a 300-stud hull would not ride them |
| 2026-12-14 | D-002 | Ships simulated by a fixed-step Luau integrator on the server (20 Hz); no Roblox rigid-body buoyancy on ships | Determinism, no double buoyancy, no network-ownership jitter, headless testability |
| 2026-12-14 | D-003 | Server Authority model (`AuthorityMode = Server`) not adopted for M0–M4 | Ships are order-driven and slow; prediction and rollback add cost without benefit |
| 2026-12-14 | D-004 | Shared clock = `workspace:GetServerTimeNow()`; ships rendered 0.2 s behind; seakeeping evaluated at t_now | Hull and visible water use the same t, so the waterline stays matched |
| 2026-12-14 | D-005 | Git + Rojo; one lab place per session; only C1 builds the integrated place | One writer per place file |
| 2026-12-24 | D-012 (proposed) | Keep "Before the Strait Closes" as Mission 1, a logistics/tutorial mission; combat missions get new storyboards after P-004 | Keeps Omni's CIN-01/02 usable under D-009 |
| 2026-12-24 | D-015 | Lanes review each other; Codex A merges and keeps this tracker; F-01 to F-11 in `docs/15` are final | The user asked for no further director reviews |
| 2026-12-24 | D-014 | Heave and pitch springs: 3 s, 0.70. P-02 reference heading is beam-on. V-01 split into V-01a (sea) and V-01b (hull) | Director's original 0.5-stud waterline limit was impossible for a rigid hull |
| 2026-12-24 | D-013 | Generated clips are published as GitHub Release assets, never in Git history | Keeps every agent's clone small |
| 2026-12-23 | D-009 | Military-sim RTS with a Defilade-inspired isometric look; fictional weapons and factions; no gore | Creative director's decision |
| 2026-12-23 | D-010 | New lane C4 = ChatGPT Codex C (graphics tech); combat maths in `src/shared/Combat` owned by Codex B; server CombatService by Codex A | Graphics requested for Codex; ballistics is physics |
| 2026-12-23 | D-011 | Ships ship as generated low-poly .glb meshes (hierarchy + pivots) first; PBR textures later | 20k triangle cap per mesh; only FBX/glTF keep hierarchy |
| 2026-12-20 | D-007 | Team changed: lane C1 = ChatGPT Codex A, C2 = ChatGPT Codex B (separate chat), C3 = Gemini 4 Neon, new lane CIN = Gemini Omni owning `media/` | User assigned agents (TEAM_ROLES.md) |
| 2026-12-20 | D-008 | In-game cutscenes are built in-engine by Gemini 4 Neon from Omni storyboards; no uploaded video in the game | Roblox video upload needs 13+ ID verification and costs 2,000 Robux per upload; in-engine keeps one look and no extra cost |
| 2026-12-14 | D-006 | Mission clock starts at Begin or first order (briefing ≤ 20 s) | Indecision would otherwise make both routes miss the 300 s closure |

## Final run

| Task | Owner | Status | Evidence and next step |
|---|---|---|---|
| M0 C1, C2, C3 and G-01…04 | All | PASS headless | Integrated through I0. Runtime UNVERIFIED. |
| M0-C1-07 | C1 | PASS headless | Approved source `c382849`, see integration/INTEGRATION_LOG.md. The older C3 placeholder check is assigned to C3 in phase 1. |
| M1-C1-01…06 | C1 | PASS | Server authority, interpolation, routing and Studio probes. |
| M1-C2-02 | C2 | PASS at d63dce7 | Merged after refresh. See reports/codex1/review-M1-C2-02.txt. |
| M1-C2-04 | C2 | PASS | D-014 verifies beam-on P-02 and 3 s / 0.70 heave and pitch. |
| M1-C3-01 and -06 | C3 | READY | RTS camera, VisualLab check and editing. |

### Merge history

| Date | Source | Merge SHA | Verification |
|---|---|---|---|
| 2026-12-24 | integration/I0 `c382849eb529cf266e0174d43e6a315aba2192e5` | `02f5b7cc857bae691f9909413f950a488ee45527` | 57 cases, 17 specs, no failures or purity violations, lint and four builds clean. Studio UNVERIFIED. |
| 2026-12-24 | c2/M1-C2-02 `d63dce7` via `a198363` | `e9e798f6037ecc84cbf91751f7d00c3426c963b9` | 61 cases passed. M1-C2-04 and legacy VFX remain outside main. See reports/codex1/review-*.txt. |

### Original assignments

| Task | Owner | Status | Evidence | Depends on | Interface | Integrated rev | Next action |
|---|---|---|---|---|---|---|---|
| CIN-01 Shot lists: intro, sting, win, loss | CIN (Gemini Omni) | READY | — | docs/10 | — | — | Start any time |
| CIN-02 Teaser trailer beat sheet | CIN | READY | — | docs/10 | — | — | |
| CIN-03 Mood clips M1–M6 | CIN | READY | — | CIN-01 | — | — | Look targets for C3 |


### Status after the 23 Dec review

| Task | Owner | Status | Next action |
|---|---|---|---|
| M0-C1-01…06 | Codex A | PASS (headless) | Commit M0 report |
| M0-C1-07 I0 | Codex A | NOT DONE | Run on `main` after P-003 is pushed |
| M0-C2-01/02 | Codex B | PASS (headless) | Commit M0 report |
| M0-C3-01/02/03 | Gemini 4 Neon | PASS (headless); follow-up branches unmerged | Codex A merges `c3/M0-C3-01`, `c3/M0-C3-03` in I0 |
| VFX branch `c3/M1-C3-01-vfx` | → Codex C | NEEDS FIXES (review items 4–8) | Codex C takes it over as G-01 input |
| Combat modules (prototypes/combat) | Codex B | READY | Port into `src/shared/Combat`, keep tests green |
| Contract 0.2.0 combat messages | Codex A | READY after review | Implement from docs/12 §7 |
| Ship meshes (prototypes/ships) | Codex C | READY | Import .glb into VisualLab, report |
| Graphics G-01…G-04 | Codex C | READY | Start from docs/14 |
| Military story bible | Claude | TODO (P-004) | Needs your faction decisions |
| CIN-01 shot lists | Gemini Omni | PASS (A5 end pose corrected by director) | Gemini 4 Neon builds from `media/storyboards/CIN-01_shots_v1.json` in M2-C3-06 |
| CIN-02 teaser plan | Gemini Omni | PASS | Gameplay capture after M2 |
| CIN-03 clips (11 × 10 s) | Gemini Omni | WAITING (upload) | User drops files in Downloads\\tidewatch-clips; Claude reviews and publishes to Release `media-clips-v1` |
| Codex C G-01..G-03 | Codex C | PASS headless | — |
| Codex C G-04 + G-04-1 | Codex C | PASS headless at `4b195f9` (17 specs); runtime UNVERIFIED | G-05 waits for the Studio look and storm-speed runs |
| M1-C2-02 waves | Codex B | PASS headless at `d63dce7` | Merge in I1 |
| M1-C2-04 seakeeping | Codex B | PASS (D-014) | Then M1-C2-03 and HULLS-V2 |
| Integration I0 | Codex A | PASS headless at `c382849`; Studio run UNVERIFIED | Merge to main, then I1 with Codex B's branches |
| Hull profiles for new classes | Codex B | READY | Branch `c2/HULLS-V2` |

Status values: READY · IN PROGRESS · IN REVIEW · PASS · NEEDS FIXES · BLOCKED · UNVERIFIED · WAITING.

## Open questions (none block M0)

1. Can any Codex session run Roblox Studio? The plan assumes **no** (A6).
2. Your reference PC specs and the weak device you can test on.
3. Is the repository's Roblox group or account 13+ and ID verified? This is needed for EditableMesh in a published place (M6).
