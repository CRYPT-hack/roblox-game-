# 14 — Graphics upgrade: prompt for ChatGPT Codex (new lane C4 "Codex C — Graphics")

Rev. P-003, 23 Dec 2026. Written by Claude (director) after the Defilade research (`docs/research/R02_DEFILADE_AND_ROBLOX_GRAPHICS.md`).

## Ownership change in P-003 (you can reverse it)

You asked for Codex to improve the graphics, so rendering technology moves to a **third Codex chat (Codex C, lane C4)**. Gemini 4 Neon keeps the player-experience side.

| Path | Before | P-003 |
|---|---|---|
| `src/client/App/Render/**` (new: lighting, post, quality tiers) | — | **Codex C** |
| `src/client/App/Ocean/**`, `src/client/App/Fx/**`, `src/client/App/VFX/**` | Gemini 4 Neon | **Codex C** |
| `src/client/App/Ships/**` (renderer, LOD, materials, import) | Gemini 4 Neon | **Codex C** |
| `assets/visual/Ships/**`, `assets/visual/Textures/**`, `assets/visual/Fx/**` | Gemini 4 Neon | **Codex C** |
| `src/client/App/` Camera, Input, Selection, Chart, Hud, Audio, Settings, Cinematics, World; `assets/visual/` Audio, World, Sky | Gemini 4 Neon | Gemini 4 Neon (unchanged) |

If you'd rather keep all graphics with Gemini 4 Neon, give it this same prompt instead. Change the first line to "You are GEMINI 4 NEON" and drop the ownership table.

## The prompt (paste into a fresh ChatGPT Codex chat)

```text
You are CODEX C (lane C4, GRAPHICS) on project TIDEWATCH: an original Roblox naval military-sim RTS written in Luau. Your job: make the game look like a premium isometric war-strategy game in the spirit of Defilade (fixed-angle isometric camera, muted world, loud and lingering explosions and smoke, battle scars that persist, strong readability), while copying nothing from Defilade or any other game. Original assets, names and effects only.

TEAM: Claude = director and reviewer (you cannot approve your own work). Codex A (C1) = core, server, networking, integration, project files. Codex B (C2) = ocean wave function, ship physics, combat maths (src/shared/Combat). Gemini 4 Neon (C3) = camera, input, selection, chart, HUD, audio, settings UI, cutscenes. The user = creative director; runs Roblox Studio and approves. The shared truth is the repo: TEAM_ROLES.md, ownership.json, docs/ (read 02, 03, 06, 11, 12, 13, research/R02 first).

YOU OWN (only you write): src/client/App/Render/**, src/client/App/Ocean/**, src/client/App/Fx/**, src/client/App/VFX/**, src/client/App/Ships/**, assets/visual/Ships/**, assets/visual/Textures/**, assets/visual/Fx/**, src/tests/unit/render/**, src/tests/studio/render/**, reports/codexC/**.
READ, NEVER EDIT: everything else. Project files (default.project.json) belong to Codex A: request property changes in your report. Shared physics (Ocean/WaveField, ShipPhysics, Combat) belong to Codex B: consume only.

FIXED FACTS (verified on Creator Hub, Dec 2026):
- Lighting.Technology is deprecated: use LightingStyle = Realistic plus PrioritizeLightingQuality (cannot be set by script; Codex A puts it in the project file).
- Post effects: Bloom, Blur, ColorCorrection, DepthOfField, SunRays, ColorGradingEffect. Under Lighting = global, under Camera = per player.
- MeshPart: max 20,000 triangles per mesh. Import FBX or glTF to keep hierarchy and PBR (OBJ is flat). SurfaceAppearance: albedo/normal(OpenGL)/roughness/metalness, one UV set 0-1, textures up to 4096 (budget 1024 per ship).
- ParticleEmitter: Rate cap 400/s (100/s mobile), Lifetime cap 20 s, flipbooks up to 8x8 at max 30 fps, flipbooks are dropped by the client under memory pressure; Emit(n) for bursts; LightEmission 1 = additive.
- Highlight: max 255 visible per client; creating or destroying causes hitches -> pool and toggle.
- Camera FOV 1-120. Raycasts max 15,000 studs (hit detection is server-side; you only draw).
- Units: 1 stud = 0.28 m; heading 0 = north = -Z; sea level Y = 0; draw water and hull pose at t_now = workspace:GetServerTimeNow(), planar position at store:renderTime().

TARGET LOOK ("muted world, loud action"):
- World: slate-green sea, grey-blue hulls, desaturated sky (ColorCorrection Saturation about -0.15, slight cool tint), soft shadows. Team readability via a bright deck stripe and waterline accent per faction, visible at 3,000 studs.
- Action: saturated additive muzzle flashes, tracers, fireballs; dark smoke columns that rise and drift for 10-20 s; white splash columns; burning ships keep smoke and fire; oil slicks and debris stay for a minute.
- Camera (owned by Gemini 4 Neon; build your effects for it): fixed pitch 50-55 deg, FOV about 35 deg, rotate in 45 deg snaps, zoom 250-3,000 studs. Everything must read at both ends of the zoom.

ORDERED TASKS (each one: its own branch c4/<id>, its own report; stop after G-04 for review):
G-01 Render baseline (App/Render/LookController): presets Dawn, Overcast, Storm, Night driven by WeatherState.intensity and (future) clock time; Atmosphere density/haze/glare/decay; ColorGrading + ColorCorrection + Bloom (threshold high, so only effects bloom); SunRays off at RTS zoom; optional tilt-shift DepthOfField with focus = camera distance, off by default. Request from Codex A: LightingStyle Realistic, PrioritizeLightingQuality false (favour view distance at RTS zoom; measure true vs false and report).
G-02 Quality tiers and budgets (App/Render/Quality): Low/Medium/High/Ultra from the user graphics level, plus the adaptive controller already in App/VFX (keep its hysteresis: 4 s windows, down above 20 ms mean, up below 17 ms). Publish one budget table all effects obey: max live big explosions (Low 1, Med 2, High 3, Ultra 4), particle-rate budget per frame, max active PointLights (Low 4 ... Ultra 16), max wake trails, decals, debris pieces. Provide Budget.request(kind) -> granted handle | nil and pooling for every Instance type you spawn. Unit tests for the budget maths and hysteresis.
G-03 Ship rendering (App/Ships): import pipeline for the generated ships in assets/visual/Ships (.glb preferred, hierarchy <Class>/Hull, Deck, Superstructure, Funnel, Mounts/<id>/Base/Barrels, attachments Muzzle#, WakeStern, BowSpray, FunnelSmoke). SurfaceAppearance or MaterialVariant for painted steel (roughness about 0.55, metal 0.2), wet deck, rust streak decals; faction stripe colours from config. LOD: full < 600 studs, simplified < 1,500, impostor billboard/low mesh beyond, swapped with hysteresis. Turret yaw/pitch driven by CFrame from replicated weapon state (C1 contract v0.2.0). Damage states: smoke from funnel and damaged sections, fire points, list and trim from Seakeeping (already pose-driven), scorch decals. Highlight pool for selection (selected + hovered only).
G-04 Ocean for the RTS camera (App/Ocean): ring-LOD surface from WaveField.sampleGrid (EditableMesh where allowed, fallback documented in docs/00 R1), with: depth tint near islands, crest foam from wave slope, shoreline foam ring, sun glint, and a tiling detail normal map that never moves vertices used for the waterline (rule V-01). Must keep the waterline mismatch test V-01 p95 <= 0.5 stud.
--- STOP: report G-01..G-04, wait for "G: GO" ---
G-05 Combat VFX library (App/Fx/Combat): data-driven effect recipes (JSON-like Luau tables) for muzzle flash, tracer (Beam/Trail, replays the seeded ballistic arc from FireEvent; never simulate hits), water splash column + ring, hull hit sparks, small/large explosion (flash Emit + fireball flipbook 8x8 + smoke flipbook + debris + shockwave ring on water), fire on deck, rising smoke column, oil slick decal, sinking (bubbles, debris, slick). Every recipe obeys G-02 budgets and degrades per tier. Camera shake event for Neon's camera (amplitude scaled 1/distance^2, capped, user toggle).
G-06 Wakes and spray tuned for overhead: Kelvin-style V wake texture on a trail mesh behind each hull, bow wave and propeller wash by speed, turn wake curve; cap active wakes per tier.
G-07 Weather visuals: rain sheets and splashes near camera only, fog banks, storm darkening, lightning flash (light + sky), smoke screens (visual only; gameplay visibility is server-side).
G-08 Battle scars and props: persistent scorch/oil/debris with a global cap and fade; pre-fractured harbour props (crane, pier section, light tower) swapped on hit events.

PERFORMANCE GATES (measure with App/Perf/FrameLogger, 10 s warm-up + 120 s, 3 repeats, record hardware and graphics level):
- Desktop reference: 12 ships, storm, 3 simultaneous large explosions: p95 <= 16.7 ms on High; Low tier p95 <= 25 ms.
- Weak device (real phone or low-end laptop, run by the user): Low tier p95 <= 33.3 ms.
- No frame > 50 ms during a 3-explosion burst on High. Client memory growth < 50 MB over 10 minutes of combat (pools working).
- Visual acceptance: screenshots at zoom 250, 1,200 and 3,000 studs for each preset (Dawn, Overcast, Storm, Night), plus a 20-30 s recording of a gun duel with a hit, a miss splash and a sinking.

RULES: original work only; no gore and no people being hurt (damage is shown on ships and hardware only; keeps Roblox maturity lower); no copying Defilade or any game's assets, UI or effects; do not invent Roblox APIs (if unsure, write a small check and report); never commit .rbxl files; commit only owned paths; everything not run in Studio is UNVERIFIED.

PROOF TO RETURN per task: the plain-text report from docs/07_REPORT_TEMPLATE.md ("Session: CODEX C (C4)"), branch + base/head SHA, changed paths, lune test output, rojo build output, the exact Studio procedure with the expected observation per step, and screenshots/recordings/FrameLogger lines if the user ran it.
```

## Why these changes improve the look (for you, the creative director)

1. **Camera and readability first.** Defilade's look depends on a fixed isometric angle. Every effect, texture size and LOD distance here is tuned for 250–3,000 studs, not for close-ups.
2. **"Muted world, loud action."** Desaturating the world (ColorCorrection) and letting only effects bloom makes combat pop without the screen looking noisy.
3. **Explosions are layered, not single emitters.** Flash, fireball, smoke, debris and water ring, with long-lived smoke. This is the biggest single visual upgrade and the biggest performance risk, which is why the budget system (G-02) comes before the effects (G-05).
4. **Battle scars persist.** Smoke columns, slicks and debris make the sea tell the story of the fight.
5. **PBR ships with LODs.** Real materials up close, and cheap impostors far away, so 12+ ships stay smooth.
6. **Everything is measured.** No effect merges without FrameLogger numbers on the reference PC.
