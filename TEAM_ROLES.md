# TIDEWATCH — Who does what

Rev. P-003, 23 Dec 2026. **Direction changed (D-009):** TIDEWATCH is now a naval military-sim RTS with a Defilade-inspired isometric look; see `docs/11_REPO_REVIEW_2026-12-23.md` §4. This file is the single answer to "which agent owns this?". Path-level ownership is in `ownership.json`. Task-level ownership is in `docs/05_TASKS.md`. If anything conflicts, `ownership.json` wins and the director fixes this file.

**Reviews now follow `docs/15_FINAL_RUN.md`: the lanes review each other and Codex A merges.**

## The team

| Agent | Role | Lane | Responsibility | Owns (only writer) | Never edits |
|---|---|---|---|---|---|
| 🟠 **Claude** | Game director | DIR | Planning, story, game design, interface contract, task breakdown, reviews and verdicts (PASS / NEEDS FIXES / BLOCKED / UNVERIFIED), project tracker | `docs/**`, `TEAM_ROLES.md`, `ownership.json`, `README.md` (committed by you) | Any code, asset or media file |
| 🟢 **ChatGPT Codex — session A** | Lead programmer: core and integration | **C1** | Project setup, contract declarations in code, config, startup scripts, simulation clock, server state, order validation, networking, AI rival, mission rules, scoring, integration builds, debugging across the combined build | `src/shared/Contracts/**`, `src/shared/Config/**`, `src/shared/Sim/**`, `src/server/**`, `src/client/Main.client.luau`, `src/client/Net/**`, `tools/**`, `integration/**`, project files | Other lanes' paths; `docs/**` |
| 🟢 **ChatGPT Codex — session B** | Lead programmer: ocean, ship and combat physics | **C2** | The one wave function, hull physics, buoyancy (in one place only), drag, steering, roll and pitch, collision hull, motion tests, **combat maths** (ballistics, dispersion, damage, flooding, torpedo, missile guidance) | `src/shared/Ocean/**`, `src/shared/ShipPhysics/**`, `src/shared/Combat/**`, `src/client/PhysicsDebug/**`, `lab/physics/**`, `assets/physics/**` | Other lanes' paths; `docs/**` |
| 🟢 **ChatGPT Codex — session C** | Graphics programmer | **C4** | Lighting and post-processing, quality tiers and budgets, ocean surface, ship rendering, materials and LOD, combat and weather effects, wakes, battle scars | `src/client/App/Render/**`, `src/client/App/Ocean/**`, `src/client/App/Fx/**`, `src/client/App/VFX/**`, `src/client/App/Ships/**`, `assets/visual/Ships/**`, `assets/visual/Textures/**`, `assets/visual/Fx/**` | Other lanes' paths; `docs/**` |
| 🔵 **Gemini 4 Neon** (Google Antigravity) | Visual developer: player experience | **C3** | Isometric RTS camera, input, box selection, orders UI, HUD, fleet chart, settings UI, sound, islands and world, in-engine cutscenes | `src/client/App/` Camera, Input, Selection, Chart, Hud, Audio, Settings, Cinematics, World; `assets/visual/` Audio, World, Sky; `lab/visual/**` | Other lanes' paths; `docs/**`; shared physics and contracts |
| 🟣 **Gemini Omni** (Gemini app, Flow or API) | Cinematic artist | **CIN** | Mood and look reference clips, cutscene storyboards and shot lists, trailer plans, title and intro sequences, marketing stills | `media/**` (committed by you, because Omni works outside the repo) | Everything outside `media/` |
| 👑 **You** | Creative director | — | Decisions, Studio testing, final approval, imports into Studio, publishing, pasting reports between agents, committing work from agents that cannot use Git | Final say on every decision; owner of the Roblox account and group | — |

The C1 / C2 / C3 lane names in older documents now mean: **C1 = Codex A**, **C2 = Codex B**, **C3 = Gemini 4 Neon**. Run Codex A and Codex B as **two separate Codex chats**. Each gets its own branch and never edits the other's paths.

## How work flows

```
 You (creative director)
   │  decisions, Studio tests, approvals
   ▼
 Claude (director) ──plans, contract, tasks, reviews──┐
   ▲                                                   │
   │ reports (docs/07 template)                        ▼
 Codex A (C1) ◀──contract──▶ Codex B (C2) ◀──wave fn──▶ Gemini 4 Neon (C3) ◀──storyboards── Gemini Omni (CIN)
   │                                                                        ▲
   └──────── integration build (only Codex A merges to main) ───────────────┘
```

1. **Claude** writes or changes a plan or task and you paste the prompt into the right agent.
2. Each agent works only in its own paths on its own branch (`c1/…`, `c2/…`, `c3/…`; Omni's files go to `media/…` through you).
3. Each agent returns the plain-text report from `docs/07_REPORT_TEMPLATE.md`. You paste it to Claude.
4. Claude reviews it against the acceptance checks, then gives a verdict and the next instruction for every agent.
5. Only **Codex A** builds the integrated place and merges into `main`, after Claude's PASS and your Studio check.

## Who decides what

| Decision | Proposes | Decides |
|---|---|---|
| Interface contract changes | any agent (in its report) | Claude reviews the impact; Codex A applies it |
| Story, mission design, tuning numbers | Claude | You |
| Look and feel (art direction, colour, camera style) | Gemini 4 Neon and Gemini Omni | You, with Claude's review |
| Physics feel | Codex B | Claude (against the test matrix), then you |
| Milestone complete | Codex A (integration evidence) | Claude's verdict, then your final approval |
| Publishing, trailers going public | Gemini Omni (cut) and Codex A (build) | You only |

## Hard rules for every agent

- **One writer per file.** Read anything; edit only your own paths.
- **Fictional military only (D-009).** Weapons and combat are in, as game mechanics with fictional ships, weapons and factions. No real navies, flags, insignia or named real weapon systems. Damage is shown on ships and hardware, never on people (no gore).
- **Original work only.** Sea Power and Defilade are references for *feel* (weight of ships, ocean mood, ship camera to chart). Copy nothing from them: no footage, models, UI, names or music.
- **No silent success.** Anything not run in Studio is UNVERIFIED. Generated video is never presented as gameplay footage.
