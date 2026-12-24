# 15 — Final run: how the agents finish without the director

Rev. P-004, 24 Dec 2026. The creative director (the user) asked for no further director reviews. This file replaces every "stop and wait for the planner/director" rule in older documents and prompts. Where documents disagree, this file wins.

## 1. Who approves what now

An agent never approves its own work. The reviewer must be a different chat from the author.

| Author | Reviewer | Merges to `main` |
|---|---|---|
| Codex A (c1) | Codex B | Codex A, after the reviewer's PASS |
| Codex B (c2) | Codex A | Codex A |
| Codex C (c4) | Codex B | Codex A |
| Gemini 4 Neon (c3) | Codex A | Codex A |

The reviewer checks out the exact SHA, **runs the checks itself**, reads the diff and writes `reports/<own folder>/review-<task>.txt` with the SHA, commands, results and PASS or NEEDS FIXES. Quoting the author's results does not count as a review.

**A branch passes only if all of these hold:**
1. It contains current `main`, and `lune run tools/test` reports 0 failures and 0 purity violations.
2. StyLua and Selene are clean, and all four Rojo builds succeed.
3. `check_ownership <merge-base> <head> --as <lane>` reports 0 violations.
4. Every acceptance number for the task is measured by a test. No limit was loosened and no test deleted to get a pass.
5. The report lists what was not run in Studio as UNVERIFIED. Nobody may write "works in Studio" without the user's evidence.

**If it fails:** the author fixes it and asks again. After two failed rounds, leave the branch unmerged, record it in `docs/08_TRACKER.md` and continue with the next task that does not depend on it. If `main` breaks, Codex A reverts that single merge with `git revert -m 1`. Never force-push.

**No waiting:** if a dependency is not on `main`, code against the contract using the existing stub or fixture and carry on. Codex A keeps the tracker current after every merge (`docs/08_TRACKER.md` now belongs to c1).

**Ask the user only for:** money or Robux, publishing, account settings, deleting work, or a Studio check in §5.

## 2. Decisions that were still open (now final)

| # | Decision |
|---|---|
| F-01 | **Contract v0.2.0 is approved** as written in `docs/12` §7, with F-02 to F-05. Codex A implements it. Later additions of optional fields need the reviewer's PASS only. Renames or removals are not allowed in this run |
| F-02 | Turret aim: `ShipState` gains optional `aim = {x, z}` (the world point the ship is engaging, absent when idle). Clients compute each mount's yaw and pitch from it, clamped to the mount's arc. Per-mount angles are not replicated |
| F-03 | `fires` bits: 1 BOW, 2 MID, 4 STERN, 8 SUPER. Bias names are `roll_bias_deg` and `pitch_bias_deg`, passed to Seakeeping as optional fields on a copy of PlanarState. They are added to the spring targets |
| F-04 | Ship class IDs are the keys of `ShipClassesV2`. `SupportM` is an alias of `AX_LANTERN` and `Courier` of `AX_COURIER` |
| F-05 | HP, armour, freeboard, displacement for flooding and compartments come from the **combat archetypes** (`WeaponCatalog`): PC_SKERRY = CORVETTE, FF_WREN = FRIGATE, DD_HARROW = DESTROYER, CG_BASTION = CRUISER, AX_LANTERN = SUPPORT, AX_COURIER = CORVETTE at half HP with no weapons. Dimensions, speeds, turning and mounts come from **`ShipClassesV2`**. Its HP and armour columns are ignored |
| F-06 | Ownership: `src/shared/Combat/**` = Codex B. Server services and `Net/CombatFeed` = Codex A. All combat effects = Codex C in `App/Fx/Combat/**`. Combat HUD, orders and range rings = Gemini 4 Neon. This overrides the lane table in `docs/12` §9 |
| F-07 | Factions stay **Tidewatch (BLUE)** and **Corvane (RED)**, now rival armed fleets fighting over the Tidewatch Isles' shipping lanes. All fictional. Damage is shown on ships only, never on people |
| F-08 | "Before the Strait Closes" (STRAIT_01) is Mission 1, the unarmed tutorial. Omni's cutscenes belong to it |
| F-09 | Mission 2 is **SKERRY_GAP**: each side has 1 DD_HARROW, 1 FF_WREN and 2 PC_SKERRY; 3 capture zones; 10-minute limit. Win by sinking the enemy fleet, or by the higher score at time. Score: 1 point/s per zone held, 50 per ship sunk |
| F-10 | Two-player mode is co-op against the AI. Player 1 commands DD + 1 PC, player 2 commands FF + 1 PC. If a player leaves, the other gets the ships |
| F-11 | Thumper is not built. The cruiser is supported in data and rendering but not placed in a mission |

## 3. Work order

Each line is one branch. Codex A merges in this order when branches are ready; work on different lanes runs in parallel.

| Phase | Codex A (c1) | Codex B (c2) | Codex C (c4) | Gemini 4 Neon (c3) |
|---|---|---|---|---|
| **1. Ship at sea** | Merge I0, tag `i0`. M1-C1-01 to -06 | Retune (D-014) + V-01b; M1-C2-03; HULLS-V2 | Sea cost (§4), then G-05 | RTS camera; fix `lab/visual/check_visual`; box selection; M1-C3-06 waypoint editor |
| **2. Mission 1** | M2-C1-01 to -06 | M2-C2-01 to -04 | G-06, G-07 | M2-C3-01, -02, -04, -05, audio, M2-C3-06 cutscenes from `media/storyboards/CIN-01_shots_v1.json` with the corrected A5 |
| **3. Combat** | Contract 0.2.0; CombatService, ProjectileService, DamageService, CombatFeed; AI firing; SKERRY_GAP | Port `prototypes/combat` to `src/shared/Combat`; bias inputs and sink pose; engine and rudder damage effects; hull collision proxies | Connect G-05 to CombatFeed; damage states; G-08 | Combat HUD: HP, reload, module icons, damage control, fire orders, range rings and arcs |
| **4. Two players** | M4-C1-01 to -03 | M4-C2-01 | S-matrix budgets for 12 ships | M4-C3-01 |
| **5. Release candidate** | M6-C1-01 remote security review; tag `rc1` | Freeze the regression suite | EditableMesh fallback proven | M6-C3-02 readability and colour-blind routes |

**Extra acceptance for the RTS camera:** pitch fixed at 52°, FOV 35°, rotation in 45° snaps (Q/E), zoom 250–3,000 studs (wheel), pan with WASD and screen edge, F focuses the selection, Tab still cycles RTS → Ship → Chart. `Camera.Focus` must always be the point looked at on the sea, because the ocean uses it.

**Extra acceptance for combat:** the 22 prototype cases stay green; the same FireEvent gives identical arcs on server and client; a 10-minute headless SKERRY_GAP AI-vs-AI run finishes with a winner and no errors; server combat cost p95 ≤ 2 ms per tick headless with 12 ships.

## 4. Frame-rate rule (replaces the "G: GO" gate)

The user runs the storm test and gives Codex C the `[FrameLogger]` line.
- **p95 ≤ 16.7 ms:** continue with G-05.
- **p95 > 16.7 ms:** first reduce the sea cost, in this order, until it passes: skip samples hidden under finer rings; update vertices at 30 Hz on High and 20 Hz on Low; reduce the outer ring; use the static sea on Low. Then continue.
- **No line yet:** start G-05, but default to Medium quality and mark performance UNVERIFIED.

At the 30 or 20 Hz rate, ships must use the same sea time as the last mesh update, or the waterline will slip.

## 5. The only checks that need the user (Studio)

| When | What to do | Good result |
|---|---|---|
| Now | `TIDEWATCH_3_all_together_storm_test.rbxl`: Play, wait 10 s, F8 twice, wait 60 s, F8 | p95 ≤ 16.7 ms, ships sit in the water, no red errors |
| End of phase 2 | Play Mission 1 once by each route | Can be won and lost; no red errors |
| End of phase 3 | Play SKERRY_GAP | Guns hit, ships burn, list and sink; frame rate holds |
| End of phase 4 | Test tab, Server & Clients, 2 clients | Both screens agree; both can give orders |
| `rc1` | Play the full game, then publish privately | The user's own approval |

If something looks wrong, the user pastes the error or screenshot to the lane that owns it: movement or damage numbers → Codex B; graphics → Codex C; camera, buttons, HUD → Gemini 4 Neon; anything else → Codex A.

## 6. Finished means

`rc1` is tagged on `main`, all headless tests pass, every task is PASS or listed as dropped with a reason, and the user has completed the five checks in §5. Until then the game is not finished, whatever the reports say.

## 7. Resuming in a new chat

Paste: *"You are \<agent and lane\> on TIDEWATCH. Pull main, read docs/15_FINAL_RUN.md and docs/08_TRACKER.md, review anything waiting for you, then continue with your next unfinished task."*
