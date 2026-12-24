# 08 — Project tracker

**Resume point for a fresh chat:** paste this file together with `README.md` and the latest worker reports.

| Field | Value |
|---|---|
| Date | 2026-12-24 |
| Plan revision | P-004 (final run, `docs/15`) |
| Contract version | 0.1.0 (draft, not yet in code) |
| Integrated revision | `6bd53c2` on `c1/M0-C1-01` (ad hoc; I0 still to run on `main`) |
| Current milestone | M0 — Setup and contract |
| Next gate | I0 (first combine point) |
| Reference desktop specs | *to record at the first S-run* |
| Weak device | *to choose before M5* |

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

## Task status

| Task | Owner | Status | Evidence | Depends on | Interface | Integrated rev | Next action |
|---|---|---|---|---|---|---|---|
| M0-C1-01 Repo + toolchain | C1 | READY | — | — | 0.1.0 | — | Start |
| M0-C1-02 Contracts | C1 | READY | — | C1-01 | 0.1.0 | — | Start after C1-01 |
| M0-C1-03 Config STRAIT_01 | C1 | READY | — | C1-02 | 0.1.0 | — | |
| M0-C1-04 Test runner + guards | C1 | READY | — | C1-01 | 0.1.0 | — | |
| M0-C1-05 Sim helpers | C1 | READY | — | C1-02 | 0.1.0 | — | |
| M0-C1-06 Entry points + FakeStateFeed | C1 | READY | — | C1-02, C1-05 | 0.1.0 | — | |
| M0-C1-07 Integration I0 | C1 | WAITING | — | all M0 PASS | 0.1.0 | — | Wait for planner PASS |
| M0-C2-01 Physics stubs + hull data | C2 | READY | — | docs/03 | 0.1.0 | — | Start |
| M0-C2-02 Bench + physics lab | C2 | READY | — | C2-01, C1-04 | 0.1.0 | — | |
| M0-C3-01 App skeleton + cameras | C3 | READY | — | docs/03 §4.12 | 0.1.0 | — | Start |
| M0-C3-02 Chart projection + frame | C3 | READY | — | C3-01 | 0.1.0 | — | |
| M0-C3-03 Frame-time logger | C3 (Gemini 4 Neon) | READY | — | C3-01 | 0.1.0 | — | |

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
| M1-C2-04 seakeeping | Codex B | NEEDS FIXES (retune heave and pitch, D-014) | Then M1-C2-03 and HULLS-V2 |
| Integration I0 | Codex A | PASS headless at `c382849`; Studio run UNVERIFIED | Merge to main, then I1 with Codex B's branches |
| Hull profiles for new classes | Codex B | READY | Branch `c2/HULLS-V2` |

Status values: READY · IN PROGRESS · IN REVIEW · PASS · NEEDS FIXES · BLOCKED · UNVERIFIED · WAITING.

## Open questions (none block M0)

1. Can any Codex session run Roblox Studio? The plan assumes **no** (A6).
2. Your reference PC specs and the weak device you can test on.
3. Is the repository's Roblox group or account 13+ and ID verified? This is needed for EditableMesh in a published place (M6).
