# Project TIDEWATCH — original Roblox naval command game

Planning and review record, rev. P-001, 14 Dec 2026.
Planner and reviewer: Claude. Builders: Codex 1 (core), Codex 2 (ocean and ship physics), Codex 3 (visuals and player experience).

The game is an original Roblox Studio naval command game. It borrows the *feel* of Sea Power (the weight of large ships, the ocean atmosphere, the switch from a ship camera to a fleet chart) and none of its content. Fleet conflict is abstract: control zones, relay points and game-only setbacks. There is no weapon operation, targeting, detection modelling or real-world tactics.

## Read in this order

| # | File | What it holds |
|---|------|---------------|
| 0 | `docs/00_BUILD_APPROACH.md` | Verdict, first minute, smallest playable version, risks, what to postpone, verified facts and open questions |
| 1 | `docs/01_DESIGN_NUMBERS.md` | Scale, route maths, ship motion and weather in the shortcut decision |
| 2 | `docs/02_ARCHITECTURE.md` | Explorer tree, source folders, owners, route-command trace, how to open/run/test, how sessions exchange work |
| 3 | `docs/03_INTERFACE_CONTRACT_v0.1.0.md` | The versioned interface agreement every session codes against |
| 4 | `docs/04_MILESTONES.md` | Milestones M0–M6, per-session tables, critical path, effort estimates |
| 5 | `docs/05_TASKS.md` | Task cards with ID, owner, dependencies, paths, steps, acceptance, evidence, fallback; integration order and rollback |
| 6 | `docs/06_TEST_MATRIX.md` | Pass/fail thresholds with reasons; performance and network protocol |
| 7 | `docs/07_REPORT_TEMPLATE.md` | Plain-text report each Codex session returns |
| 8 | `docs/08_TRACKER.md` | Dated project tracker (resume point for a fresh chat) |
| 9 | `docs/09_AGENT_FIRST_ASSIGNMENTS.md` | First assignments: Codex A, Codex B, Gemini 4 Neon, Gemini Omni |
| 10 | `docs/10_STORY_BIBLE.md` | Setting, factions, ships, mission beats, visual language |
| 11 | `docs/11_REPO_REVIEW_2026-12-23.md` | Repo review: what's done, problems, direction change |
| 12 | `docs/12_COMBAT_DESIGN_AND_MATH.md` | Weapons, ballistics, dispersion, damage, flooding, torpedo, missile, Roblox implementation |
| 13 | `docs/13_SHIP_MODELS.md` | Ship classes, meshes, import procedure, LOD |
| 14 | `docs/14_CODEX_GRAPHICS_PROMPT.md` | Graphics upgrade prompt for Codex C |
| R02 | `docs/research/R02_DEFILADE_AND_ROBLOX_GRAPHICS.md` | Defilade reference and Roblox rendering limits |
| — | `prototypes/` | Director's reference implementations (combat modules + tests, ship generator + meshes). Lanes copy from here into their own paths |
| — | `TEAM_ROLES.md` | Who does what, who decides what |
| — | `ownership.json` | Machine-readable path ownership (one writer per path) |

**Current instructions: `docs/15_FINAL_RUN.md`. It overrides older documents.**

## Rules that never change

1. Every file, Studio object, shared asset and entry point has exactly one writer (see `ownership.json`).
2. Only Codex A (lane C1) edits `src/shared/Contracts/**`, and only after the reviewer named in `docs/15` passes it.
3. Only Codex B (lane C2) writes the wave function (`src/shared/Ocean/WaveField.luau`). Server and client both call it.
4. Only Codex A builds the integrated place `build/TideWatch.rbxl`. Codex B and Gemini 4 Neon build their own lab places.
5. No session approves its own work. Another lane reviews it under `docs/15`, and a milestone also needs the user's Studio check.
6. Runtime behaviour that nobody has run in Studio is marked **UNVERIFIED**, never PASS.
7. Generated video (Gemini Omni) is reference and title material only. It is never embedded as gameplay or presented as gameplay footage.
