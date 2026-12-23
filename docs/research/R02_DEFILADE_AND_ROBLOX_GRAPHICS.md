# R-02 — Defilade as a feel reference, and what Roblox can render

Research worker, 23 Dec 2026. Scope: inspiration for TIDEWATCH's turn toward a naval military-sim RTS. **Defilade is a feel reference only.** Copy nothing from it: no assets, UI, names, sounds or layouts.

Evidence key: ✅ fetched from the cited page · 🔎 seen in a search-result snippet only (page fetch blocked or not done) · ⚠️ not verified / inference.

---

## 1. Defilade reference breakdown

### What the sources establish

| Area | Finding | Evidence |
|---|---|---|
| Genre and engine | Isometric modern-warfare RTS by solo studio RBGames, built on the open-source Godot engine. Steam early access launched 15 Dec 2026 at about $19 | 🔎 [PC Games](https://www.pcgames.de/Steam-Software-69900/News/Defilade-RTS-Real-Time-Strategy-Demo-Early-Access-1561696/) (fetch blocked by robots, so snippet only); ✅ [Steam](https://store.steampowered.com/app/5246700) |
| Camera | Fixed isometric overhead view. You can **rotate and zoom but not tilt**; the angle never changes, so the battlefield stays as readable as classic RTS games | 🔎 PC Games snippet |
| Visual lineage | The developer names Red Alert 1 and Sudden Strike 2 as inspirations and chose a "2D isometric look" built in 3D | 🔎 Steam store text in a search snippet; 🔎 [gg.deals](https://gg.deals/game/defilade/) |
| Explosions | Reviewers single out the explosions. The developer simulated explosions and smoke in their own particle software, tuned against footage of real explosions | ✅ Steam; 🔎 PC Games |
| Destruction | "Fully destructible" battlefields | ✅ [games.gg](https://games.gg/defilade/) |
| Unit reactions | Soldiers use nearly any object as cover, dive from grenades and vault walls. Blasts knock soldiers over, and some stagger around dazed afterwards. Medics carry or drag the wounded | ✅ Steam, games.gg; 🔎 Steam snippet for the dazed stagger |
| Mil-sim systems | Supply lines, a forward base that units must physically build out from, trenches, mines, wire, tank traps, bunkers, anti-drone netting; tanks, helicopters and drones | ✅ Steam, games.gg; 🔎 gg.deals |
| Settings | Trench, urban and desert maps, plus a winter village shown in a developer AI-vs-AI video | ✅ Steam; 🔎 [Shazoo](https://shazoo.ru/2026/10/02/191756/realisticnoe-srazenie-za-zimniuiu-derevusku-v-geimplee-strategii-defilade) |
| Content | Rated as a realistic war game: wounded and killed soldiers, blood. The developer says there is no mutilation or torture | ✅ Steam |
| Hardware | Minimum GTX 1650 / RX 570 with 4 GB and Vulkan. Recommended RTX 3060 / RX 6700 XT | ✅ Steam (an older snippet listed lower specs) |
| UI / HUD | **Not described in any fetched source.** Palette, minimap and selection style are unverified | ⚠️ |

The screenshot alt texts on gg.deals describe tanks firing in a desert, seen top-down through smoke and debris (🔎). That points to a dusty, desaturated palette with bright muzzle flashes and explosions, but this is ⚠️ inference.

### Rules to carry over into naval combat on Roblox

These are our own design rules, inspired by the sources above.

1. **Fixed-pitch isometric camera.** Pitch about 50–55° down, FOV about 30–40° (near-orthographic look). Rotation snaps in 45° or 90° steps, zoom from roughly 250 to 3,000 studs above the sea. No free tilt. *(No tilt and rotate + zoom come from the source; the angle and numbers are ours ⚠️.)*
2. **Read first, pretty second.** Ships need chunky silhouettes, exaggerated turrets and masts, and team-coloured deck stripes visible at maximum zoom.
3. **Muted world, loud action.** Slate sea and grey hulls, with saturated muzzle flashes, tracers, fire and foam carrying the colour.
4. **Explosions are the hero effect.** Layer each one: a flash, a fireball flipbook, a dark smoke column that lingers 10–20 s, and spray or debris. Tune them against reference footage (the source does this).
5. **Persistent battle scars.** Smoke from damaged ships, oil slicks, burning wreckage and floating debris stay on the map so the battlefield tells its history.
6. **Units visibly react.** Ships heel in hard turns, crew lights flicker on hits, damaged ships list and slow, and smoke screens hide ships from view.
7. **Command-level physicality.** Orders go through limits the player can see: turning circles, reload bars, ammunition and supply.
8. **Supply matters.** Support ships and ports resupply ammunition and fuel (mirrors the supply lines in the source).
9. **Destructible scenery where it is cheap.** Harbour cranes, piers, buoys and light towers can break (pre-fractured models swapped on hit).
10. **One camera grammar for all action.** No cinematic cuts during play. A short camera shake scaled by distance to the explosion.
11. **Minimal diegetic HUD.** Selection rings on the water, order lines, a compact unit card. *(Our choice, because the Defilade HUD is unverified.)*
12. **Violence through hardware, not gore.** Show damage to ships, never people. This also keeps the Roblox maturity label lower (§2.10).

---

## 2. Roblox capabilities (Creator Hub, checked 18–23 Dec 2026)

### 2.1 Lighting
- `Lighting.Technology` is marked **deprecated** on the class page ✅ [Lighting class](https://create.roblox.com/docs/reference/engine/classes/Lighting). Use `LightingStyle` and `PrioritizeLightingQuality` instead.
- `LightingStyle` is **Realistic** (most advanced lighting and shadows) or **Soft** (flat, retro look) ✅ [Global lighting](https://create.roblox.com/docs/environment/lighting).
- `PrioritizeLightingQuality = true` keeps advanced shadows and quality shaders up close as quality drops; `false` favours view distance ✅. For a far-zoom RTS, test both (view distance may matter more) ⚠️.
- `ShadowSoftness` ranges 0–1 and only applies with Realistic ✅. `ExposureCompensation` has no range on the page; the examples are −1 to 1.25 ✅.
- A Roblox staff reply says `PrioritizeLightingQuality` **cannot be changed from scripts** 🔎 ([DevForum](https://devforum.roblox.com/t/prioritizelightingquality-not-accessible-in-scripts/3826475)). Set it in the place file (in Rojo project properties, owned by C1).

### 2.2 Post-processing ✅ [Post-processing effects](https://create.roblox.com/docs/environment/post-processing-effects)
- Available: Bloom, Blur, ColorCorrection, DepthOfField, SunRays and a new **ColorGradingEffect** (tonemapper presets Default and Retro). No numeric ranges are documented.
- Effects parented to **Lighting** apply to everyone; effects under the **Camera** apply only to that player. Some only show at a high editor quality level.
- Use DepthOfField sparingly at RTS zoom (tilt-shift miniature look). That is a design choice ⚠️.

### 2.3 Meshes and textures
- **Each mesh is capped at 20,000 triangles** ✅ [Specifications](https://create.roblox.com/docs/art/modeling/specifications). Split hulls into hull, superstructure and turrets.
- The 3D Importer accepts **.fbx, .obj and .gltf/.glb**. Only FBX and glTF keep hierarchies, rigs and PBR textures ✅ [3D Importer](https://create.roblox.com/docs/art/modeling/3d-importer). Use FBX or glTF for ships with turrets.
- Textures up to 4096² are supported. The UV-mapping section cites 1024² texture maps, and the two statements aren't reconciled. PBR maps: albedo RGB, OpenGL tangent-space normal, roughness/metalness/emissive 8-bit greyscale; one UV set within 0–1; one material per mesh for SurfaceAppearance; textures stream in at lower quality first ✅ [Texture specifications](https://create.roblox.com/docs/art/modeling/texture-specifications).
- LOD and `RenderFidelity` limits were **not found** on the pages checked ⚠️.

### 2.4 Particles (explosions, smoke, spray) ✅ [Particle emitters](https://create.roblox.com/docs/effects/particle-emitters)
- Flipbooks: `FlipbookLayout` is None, Grid2x2 (4 frames), Grid4x4 (16), Grid8x8 (64) or Custom; **max 30 fps** playback. The example sheet is 1024² with an 8×8 grid.
- **Rate is capped at 400 particles/s per emitter (100/s on mobile). Lifetime is capped at 20 s.**
- `LightEmission` 1 = additive (fire, flashes); `LightInfluence` 0 = unaffected by world light. `Squash` stretches particles (useful for spray and debris streaks).
- Clients disable flipbooks when memory is low. Reuse a few shared sheets.
- `Emit(n)` gives one-shot bursts (default 16) ✅ [ParticleEmitter class](https://create.roblox.com/docs/reference/engine/classes/ParticleEmitter).

### 2.5 Highlights (selection) ✅ [Highlighting](https://create.roblox.com/docs/effects/highlighting)
- **Max 255 Highlights shown at once per client.** Disabled ones still count. The first costs up to 1 ms of GPU on mobile; more add little.
- Adding or removing a Highlight can cause hitches, so keep a pool and toggle properties instead.
- DepthMode is AlwaysOnTop or Occluded.

### 2.6 Hit detection
- A raycast can be at most **15,000 studs** long. RaycastParams: Include/Exclude filter, IgnoreWater, CollisionGroup. `CanQuery = false` removes parts from hits ✅ [Raycasting](https://create.roblox.com/docs/workspace/raycasting).
- **Streaming caveat:** a client may not have distant parts, and imposters can't be hit. Run hit detection **on the server** ✅.
- Shape casts exist: `Blockcast`, `Spherecast` (both Write Parallel), `Shapecast(part, …)`, plus `GetPartBoundsInBox/InRadius` for blast-radius queries ✅ [WorldRoot](https://create.roblox.com/docs/reference/engine/classes/WorldRoot). No maximum distance is documented ⚠️.

### 2.7 Camera
- FieldOfView is clamped to **1–120°** (default 70). `CameraType = Scriptable` gives full control ✅ [Camera guide](https://create.roblox.com/docs/workspace/camera) (search snippet of the same page 🔎).
- `ViewportPointToRay` and `WorldToViewportPoint` exist for click-to-world and box selection. The class page gives no examples ✅ [Camera class](https://create.roblox.com/docs/reference/engine/classes/Camera).

### 2.8 EditableMesh / EditableImage
- EditableMesh **fails by default in published experiences** unless the creator is 13+ age verified and ID verified, and it is subject to memory limits ✅ (class page, fetched earlier in this project).
- The EditableImage class page documents drawing, compositing and projection APIs but **no size, memory or publishing limits** ⚠️ [EditableImage](https://create.roblox.com/docs/reference/engine/classes/EditableImage). Possible use: scorch-mark decals and a live tactical-map texture (needs testing).

### 2.9 Not checked this round ⚠️
Atmosphere and Clouds properties, MaterialVariant limits, the Beam/Trail pages, the built-in `Explosion` instance (we recommend custom effects anyway, because the built-in one applies physics forces), mobile graphics-level behaviour, and MicroProfiler usage.

### 2.10 Content maturity ✅ [Content maturity](https://create.roblox.com/docs/production/promotion/content-maturity)
- Labels: Minimal, Mild, **Moderate** (moderate violence, light realistic blood), Content May Vary (16+), Restricted (strong violence, heavy realistic blood; 18+ age-verified).
- The questionnaire asks whether the world is **realistic** (real-world logic and weaponry) or fantastical, about the art style, and whether character reactions are realistic (pain, blood, wounds) or cartoonish.
- Moderate games are shown to ages 9–15 (Select) and standard 16+. Games without a rating may be restricted for everyone. Extreme violence and gore are banned outright.
- **Implication ⚠️:** realistic warships, guns and explosions in a realistic world probably need at least the **Mild–Moderate** band. Keeping people off-screen (no crew deaths, no blood) avoids the higher labels. Fill in the questionnaire honestly before publishing.

---

## 3. Defilade trait → Roblox technique → cost / risk

| # | Trait (from §1) | Roblox technique | Cost / risk |
|---|---|---|---|
| 1 | Fixed-pitch isometric camera, rotate and zoom | `CameraType.Scriptable`, fixed pitch, FOV about 35°, 45° rotation snaps, zoom by distance | Low. Narrow FOV raises the far-clip distance; check streaming radius |
| 2 | Readable from far away | Chunky silhouettes, team colour stripes, `Highlight` on selection (≤ 255) | Low. Pool Highlights to avoid rebuild hitches |
| 3 | Muted world, saturated action | `ColorCorrectionEffect` (lower saturation) + emissive particles with `LightInfluence = 0` | Low |
| 4 | Hero explosions | Layered emitters: flash (additive, `Emit`), fireball flipbook 8×8, smoke flipbook, spray with Squash | Medium. 400/s cap, flipbooks drop on low memory; budget about 3 live big explosions |
| 5 | Lingering smoke columns | Long-life (≤ 20 s) large soft particles, low Rate | Medium fill-rate cost on mobile (big particles = overdraw) |
| 6 | Persistent battle scars | Pooled oil-slick and scorch decals, debris MeshParts with a despawn timer | Low–medium. Cap the count |
| 7 | Units react visibly | Seakeeping heel/list from damage state, flicker lights, smoke screens as emitter walls | Low. Uses the existing pose model |
| 8 | Tracers and muzzle flashes | `Beam` or `Trail` on client-side projectile visuals + PointLight flash | Low–medium. Lights are costly in bulk; cap active lights |
| 9 | Server-truth hits | Server-side ray or `Spherecast` per projectile step; clients only draw | Medium server CPU; batch per tick |
| 10 | Blast-radius damage | `GetPartBoundsInRadius` on simplified hit boxes | Low |
| 11 | Destructible props | Pre-fractured models swapped on hit, anchored debris tweened | Medium art cost |
| 12 | PBR hull detail | SurfaceAppearance (albedo, normal, roughness, metal), 1024² per ship | Medium memory. 20k triangles per mesh, so split meshes |
| 13 | Box selection and order lines | `ViewportPointToRay` + `ScreenGui` frames; water rings as decals or parts | Low |
| 14 | Dramatic lighting | `LightingStyle = Realistic`, shadows, ColorGrading preset; `PrioritizeLightingQuality` set in the place file only | Low. The property can't be scripted |
| 15 | Tilt-shift "miniature" feel | `DepthOfFieldEffect` with the far focus at the zoom distance | Low. Optional; can blur the UI focus area |
| 16 | Camera shake on big blasts | Scripted camera offset scaled by 1/distance², with a cap | Low. Provide a setting to turn it off |
| 17 | Water impacts and splash columns | Tall Squash particles + foam rings | Low |
| 18 | Dynamic tactical map | `EditableImage` texture or plain GUI | Medium. Limits undocumented; GUI fallback |
| 19 | Fog of war and smoke screens | Atmosphere density + local smoke volumes | Medium. Gameplay visibility must be server-side, not visual-only |
| 20 | Maturity-safe violence | Damage to ships only; no crew gore | Low. Keeps the Mild–Moderate label |

---

## Sources
- Steam — Defilade store page: https://store.steampowered.com/app/5246700
- games.gg — Defilade overview: https://games.gg/defilade/
- PC Games — Defilade demo article (snippet only; fetch blocked): https://www.pcgames.de/Steam-Software-69900/News/Defilade-RTS-Real-Time-Strategy-Demo-Early-Access-1561696/
- gg.deals — Defilade: https://gg.deals/game/defilade/
- Shazoo — winter village gameplay video: https://shazoo.ru/2026/10/02/191756/realisticnoe-srazenie-za-zimniuiu-derevusku-v-geimplee-strategii-defilade
- Roblox Lighting class: https://create.roblox.com/docs/reference/engine/classes/Lighting
- Roblox Global lighting: https://create.roblox.com/docs/environment/lighting
- DevForum, PrioritizeLightingQuality not scriptable: https://devforum.roblox.com/t/prioritizelightingquality-not-accessible-in-scripts/3826475
- Roblox Post-processing effects: https://create.roblox.com/docs/environment/post-processing-effects
- Roblox Mesh specifications: https://create.roblox.com/docs/art/modeling/specifications
- Roblox 3D Importer: https://create.roblox.com/docs/art/modeling/3d-importer
- Roblox Texture specifications: https://create.roblox.com/docs/art/modeling/texture-specifications
- Roblox Particle emitters guide: https://create.roblox.com/docs/effects/particle-emitters
- Roblox ParticleEmitter class: https://create.roblox.com/docs/reference/engine/classes/ParticleEmitter
- Roblox Highlighting: https://create.roblox.com/docs/effects/highlighting
- Roblox Raycasting: https://create.roblox.com/docs/workspace/raycasting
- Roblox WorldRoot (shape casts, overlap queries): https://create.roblox.com/docs/reference/engine/classes/WorldRoot
- Roblox Camera guide: https://create.roblox.com/docs/workspace/camera
- Roblox Camera class: https://create.roblox.com/docs/reference/engine/classes/Camera
- Roblox EditableImage: https://create.roblox.com/docs/reference/engine/classes/EditableImage
- Roblox EditableMesh: https://create.roblox.com/docs/reference/engine/classes/EditableMesh
- Roblox Content maturity: https://create.roblox.com/docs/production/promotion/content-maturity
