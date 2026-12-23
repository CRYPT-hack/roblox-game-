# 12 — Combat design and maths (weapons, ballistics, damage)

Rev. P-003 draft, 23 Dec 2026. Combat worker of the swarm, for review by the director. Contract target: **v0.2.0** (minor: new messages only, nothing in v0.1.0 changes).

Conventions are unchanged from `docs/01`–`03`:
- **Units and axes:** studs (1 stud = 0.28 m); heading 0 = north = −Z, clockwise; +Y up; `SEA_LEVEL_Y = 0`.
- **Time:** `serverTime = workspace:GetServerTimeNow()`. The server steps at a fixed 20 Hz; projectiles sub-step at 1/60 s.
- **Gravity:** `G_STUDS = 35.036` studs/s².
- **Purity:** all combat maths is pure Luau on plain `{x, y, z}` tables, so it runs in Lune and in Studio.
- **Fictional weapons:** every weapon is invented, and every number is play tuning, never data about a real system. Physics is textbook only: projectile motion, quadratic drag, Gaussian scatter and proportional navigation as found in game-development texts.

Reference implementation (all green, see §10):
- 7 modules in `src/shared/Combat/`
- 4 spec files in `src/tests/unit/combat/`
- numeric cross-checks in `verify/`

---

## 1. Weapon families

Match target: **5–15 minutes** with **4–12 ships**. Main guns decide most fights. Torpedoes punish predictable movement. Missiles are rare and powerful. Point defence is the counter.

| Weapon (fictional) | Role | Range (studs) | Flight | Reload | Scatter at max | Damage | Counter | Read from the isometric camera |
|---|---|---|---|---|---|---|---|---|
| **Breaker** main battery | Workhorse direct fire | 250–4,500 | 650 studs/s muzzle; 1.6 s at 1,000, 7.1 s at 4,000 | 6 s, 2 shells per mount | σ along 105, σ cross 42 at 4,500 | 850 on penetration, 212 on shatter, 0 on ricochet; 10% fire | Dodge (change speed or heading within the 7 s flight), angle the armour (ricochets), range | Bright tracer arc (apex ≈ 200 studs at 4,000), muzzle flash plus smoke puff, white splash columns that bracket the target |
| **Wasp** point defence | Anti-missile, anti-small-craft | ≤ 900 | 900 studs/s, flat | Continuous, 8 rounds/s | small | 30 per round | Overwhelm with 2+ missiles, stay outside 900 | Dense yellow tracer stream; missile pops mid-air |
| **Longfin** torpedo | Area denial, ambush | 150 (arming) to 3,600 | 45 studs/s straight run (80 s max) | 40 s, 2 tubes, 4° spread | none (straight line) | 4,200 plus a 12 t/s flooding breach | Turn into or away from the wake; keep speed up | Long pale wake line visible from far above; a ring at the arming distance |
| **Skylark** guided missile | Long-range strike | ≤ 5,400 (30 s × 180) | 180 studs/s, cruise height 12 | 25 s | — (guided) | 2,200; 35% fire | Point defence, islands (line of sight) | Small bright body with a smoke trail weaving toward the target |
| **Thumper** canister (optional) | Close-in vs small craft | ≤ 300 throw, 45 radius | lobbed, 2.5 s fuse | 15 s | — | 900 in the radius | Distance | Splash dome plus spray ring |

Ship archetypes (the ship-model worker's classes should map onto these):

| Archetype | HP | Length (studs) | Beam | Freeboard | Displacement | Armour, mid side / deck / turret (AU) |
|---|---|---|---|---|---|---|
| CORVETTE | 4,500 | 214 | 32 | 14 | 900 t | 15 / 6 / 20 |
| FRIGATE | 7,500 | 339 | 43 | 18 | 2,200 t | 25 / 10 / 30 |
| DESTROYER | 10,000 | 429 | 50 | 20 | 3,500 t | 35 / 12 / 45 |
| CRUISER | 16,000 | 589 | 64 | 25 | 9,000 t | 60 / 25 / 70 |
| SUPPORT (M 08) | 8,000 | 300 | 50 | 18 | 3,000 t | 15 / 8 / 20 |

**Time-to-kill check** (destroyer against destroyer, both shooters at 4 shells per 6 s):

| Range | Hit chance | Mean damage per hit | Kill time |
|---|---|---|---|
| 4,000 studs | about 30% (moving target) | about 600 (penetration mix) | ≈ 3.3 min, before fires |
| 2,000 studs | about 70% | about 600 | ≈ 1.4 min |

Two torpedo hits on one side either sink the ship through the reserve-buoyancy limit or leave it badly listed. This gives the right rhythm: a 5–15 minute match, decided by positioning.

## 2. Ballistics

### 2.1 Equations of motion

With position **p** and velocity **v** in studs and studs/s:

  d**v**/dt = −k ‖**v**‖ **v** − g **ŷ**,  d**p**/dt = **v**

- `k` is one per-shell tuning coefficient (1/stud). It stands in for ½ρC_dA/m, so it plays the part of quadratic air drag. Breaker uses k = 6×10⁻⁵, which loses about 21% of its speed over a 4,000-stud flight.
- `g = 35.036` studs/s².

**Integrator:** Heun (explicit RK2), fixed **dt = 1/60 s**. This is deterministic (same inputs give bit-identical outputs on every peer), costs 0.08 µs per step, and is exact for the no-drag parabola apart from rounding.

**Impact:** the step in which the shell descends through the target plane is found, and the crossing is interpolated linearly inside that step.

**Measured dt sensitivity:** changing dt from 1/60 to 1/120 moves the impact by 9×10⁻⁷ of the range (test threshold: 0.5%).

### 2.2 Closed form without drag (initial guess, sanity check)

For horizontal range R and height difference Δy = y_target − y_muzzle:

  tan θ = ( v² ∓ √( v⁴ − g(gR² + 2Δy v²) ) ) / (gR)

- The minus root gives the low arc; the plus root gives the high arc.
- A negative discriminant means the target is out of reach.
- Time of flight is R / (v cos θ).

### 2.3 Firing solution with drag

`Ballistics.solveElevation` works in four steps:
1. **Maximum range:** golden-section search on [0°, 60°], about 40 flights. The result is memoised per (speed, k, Δy rounded to 1 stud, g, dt).
2. **Out of range:** if R exceeds the maximum range, the function returns `nil`.
3. **Bracket:** the low arc searches [−10°, θ_max]; the high arc searches [θ_max, 89°]. Range is monotonic on each bracket.
4. **Root:** Illinois (modified regula falsi) on f(θ) = range(θ) − R. It stops when |f| ≤ 0.25 stud, typically in 4–8 flights.

Cost on the cloud test machine: **0.24 ms per solution** (Roblox's native code generator should be similar or faster; to be measured).

### 2.4 Worked example (verified in Python and Lune)

Breaker gun: muzzle 20 studs above the sea, target on the sea 4,000 studs away (Δy = −20).

| Quantity | Drag (k = 6e-5) | No drag |
|---|---|---|
| Low-arc elevation | **11.252°** | 9.391° |
| High-arc elevation | 74.641° | 80.323° |
| Time of flight (low) | **7.098 s** | 6.24 s |
| Impact speed | **515.2 studs/s** (79% of muzzle) | 650 |
| Fall angle at impact | **13.74°** | — |
| Maximum range | **8,002 studs at 41.7°** | 12,059 at 45° |
| Iterations to 0.25 stud | 6 | closed form |

Range against flight time (low arc, with drag):

| Range | Elevation | Time of flight | Impact speed | Fall angle |
|---|---|---|---|---|
| 1,000 | 1.33° | 1.59 s | 613 | 3.7° |
| 2,000 | 4.61° | 3.28 s | 578 | 6.2° |
| 3,000 | 7.79° | 5.11 s | 545 | 9.6° |
| 4,000 | 11.25° | 7.10 s | 515 | 13.7° |

The **play cap** is 4,500 studs ("fire-control limit"). The physical maximum of 8,002 would mean 20 s flights, which are not fun.

### 2.5 Lead for a moving target

The target moves with constant horizontal velocity **u**. The lead uses fixed-point iteration on the intercept time:
1. Start with t₀ = 0.
2. Aim point a = target + **u**·tₙ.
3. Solve for a, which gives tₙ₊₁.
4. Repeat until |tₙ₊₁ − tₙ| < 1 ms (at most 12 iterations).

This converges quickly because the target's speed (≤ 64 studs/s) is far below the shell's horizontal speed (≥ 500).

**Example:** target 3,000 studs north, crossing east at 28.571 studs/s (8 m/s).

| Result | Value |
|---|---|
| Aim point | (146.1, −3000) |
| Heading | 2.787° |
| Elevation | 7.801° |
| Time of flight | 5.112 s |
| Iterations | 3 |
| Cost | 0.37 ms |
| Simulated miss distance | < 2 studs (test) |

AI and the manual "lead" order both use this. Players giving a point order get no automatic lead: dodging stays meaningful.

## 3. Dispersion (scatter)

- **Deterministic RNG:** `Rng` is xoshiro128** on 32-bit words using `bit32` and small multipliers. Every product is below 2⁵³, so doubles stay exact and the stream is identical on the server, all clients and Lune. `Rng.derive(seed, i)` gives an independent stream per shell.
- **Gaussian:** Box–Muller, z = √(−2 ln u₁)·cos(2πu₂), with u₁ ∈ (0, 1].
- **Ellipse growing with range:**
  - σ_along(R) = 15 + 0.020 R
  - σ_cross(R) = 6 + 0.008 R
  - At 4,000 studs this gives **σ_along = 95, σ_cross = 38**.
- **Modifiers** (multiplying both sigmas): (1 + 0.6·speed fraction) · (1 + 0.8·turn fraction) · crew · (1 − 0.1·ranging salvos, capped at 3).
  - crew = 1.3 while the bridge is disabled
  - "Ranging in" on the same target tightens the spread to 0.7× after 3 salvos.
- **Applied at the muzzle:** each shell's ground offset (along, cross) becomes Δheading = atan(cross / R) and Δelev = along / (dR/dθ). Here dR/dθ is the range slope from the solution, measured by finite difference once per salvo. The shell then flies normally and is hit-tested like any other, so no hit is ever pre-decided.

### 3.1 Hit probability (stationary target, aim at the window centre)

A falling shell hits the near side if it would land up to D = freeboard / tan(fall angle) beyond the near edge (the "danger space"). The along-range window is therefore [−depth/2, max(depth/2, −depth/2 + D)].

P = (2Φ(across / 2σ_c) − 1) · (Φ((hi − c)/σ_a) − Φ((lo − c)/σ_a))

Φ uses an `erf` approximation (Abramowitz–Stegun 7.1.26, error < 1.5e-7). The analytic value matches a 200k-sample Monte Carlo run (0.334 against 0.333).

| Range | Target | σ cross | σ along | Broadside | Bow-on |
|---|---|---|---|---|---|
| 1,000 | Destroyer (429 × 50, freeboard 20) | 14 | 35 | 100% | 93% |
| 1,000 | Corvette (214 × 32, freeboard 14) | 14 | 35 | 100% | 75% |
| 2,000 | Destroyer | 22 | 55 | 91% | 74% |
| 2,000 | Corvette | 22 | 55 | 76% | 51% |
| 3,000 | Destroyer | 30 | 75 | 57% | 59% |
| 3,000 | Corvette | 30 | 75 | 42% | 34% |
| 4,000 | Destroyer | 38 | 95 | 33% | 48% |
| 4,000 | Corvette | 38 | 95 | 24% | 24% |

These figures are per shell for a perfectly led, stationary target. A target that changes course or speed during the 5–7 s flight loses roughly another half. Bow-on presentation is not safer against scatter, because along-range σ is large. Its benefit is armour angle: steep side impacts ricochet (§5). This is the intended trade-off.

## 4. Hit detection on Roblox

**Authority.** The server owns every projectile. Clients never report hits.

**Server tick loop** (20 Hz, with 3 sub-steps of 1/60 inside each tick for every live shell):
1. Integrate with `Ballistics.step`.
2. **Broad phase** (pure, cheap): skip the cast unless the segment's lowest point is below 60 studs (the tallest superstructure) **and** within (hull half-length + 50) of some ship centre or island.
3. **Narrow phase:** `workspace:Raycast(prev, next − prev, params)` with `RaycastParams.FilterType = Include` over the hull collision proxies (`Workspace.Ships.*.CollisionHull`) and `Workspace.NavBlockers`.
   - Use `workspace:Spherecast` with radius 1.5 only for point-defence rounds, which need a fat hit volume against missiles. Missiles themselves use the analytic closest-approach test in `Guidance.step`.
4. **Sea test:** if the shell's y falls below `WaveField.heightAt(x, z, t)`, it splashes (a miss). The interpolated sea crossing gives the splash point.
5. **Hull hit:** convert the hit point into hull-local (forward, starboard, up). Then:
   - `Damage.zoneAt` gives the zone.
   - `Damage.armourKey` (side or deck, from the ray normal) gives the armour.
   - `Damage.impactAngle` and `Damage.resolve` give the outcome.
   - `Damage.applyHit` applies the damage.

**Collision proxy upgrade.** The v0.1.0 CollisionHull (one box) becomes three parts: a hull box, a superstructure box and one box per turret. Parts are named so zones and modules can be read from `RaycastResult.Instance.Name`. The heave, pitch and roll of hulls stay cosmetic: proxies follow only the planar pose at 20 Hz. A ±2-stud visual mismatch is acceptable and is hidden by the splash and hit effects.

**Seed-based replay (no per-frame replication).** One **FireEvent** per salvo carries {weaponId, seed, t0, origin, base velocity, n}. Every client:
1. Rebuilds each shell's velocity with `Rng.derive(seed, i)` and the same `Dispersion.perturb`.
2. Integrates the same RK2 at 1/60 s from t0.
3. Draws the tracer at `renderTime`.

The server and the clients therefore produce bit-identical arcs (test: *same seed gives a bit-identical shell path*). **ImpactEvent** is still sent, because the server is the only judge of what was hit; the client plays it when its render clock reaches the impact time.

**Latency and moving targets.** Orders are target-based (RTS style: "fire at ship R11" or "fire at this point"). The server aims with its own current state, so a ship-target order needs no rewind.

For point orders clicked on a moving view, the server:
- keeps a 1 s ring of planar poses per ship (20 Hz)
- reconstructs where the clicked point sat relative to the nearest ship at the click's render time
- clamps the rewind to **min(RTT/2 + 0.20, 0.35) s**
- transfers that relative offset to the current pose

Impacts are always judged against the server's live poses. Clients see hulls 0.2 s late and play impacts on their own delayed clock, so the hit lines up visually.

## 5. Damage model

**State per ship** (`Damage.newShip`):
- HP
- modules (gun turrets, tubes or launcher, engine, rudder, bridge), each with HP and a zone
- fires per zone
- **12 compartments**: 6 sections along the hull × port/starboard, each holding 5% of displacement
- damage-control cooldown and pump timer

**Zones**, from the hull-local hit point:

| Zone | Rule |
|---|---|
| SUPER | above the freeboard and within ±20% of length from midships |
| BOW | outer quarter forward (forward > 0.25 L) |
| STERN | outer quarter aft (forward < −0.25 L) |
| MID | everything else |

Armour key = zone + `_DECK` if |normal.y| > 0.7, else `_SIDE`.

**Penetration:**
- pen(v) = pen₀ · (v_impact / v_muzzle)^1.1. Breaker: pen₀ = 90 AU, about 70 AU at 4,000 studs.
- Effective armour = t / cos(α), where α is measured from the surface normal (cos is floored at 0.05).
- **Ricochet:** always at α ≥ 60°. Between 45° and 60° the chance is (α − 45)/15.
- **Penetrate:** pen ≥ effective armour gives 100% damage.
- **Shatter:** otherwise 25% damage.

Example: a destroyer's mid side (35 AU) struck at 30° is 40.4 AU effective, so a 4,000-stud shell (69.7 AU) penetrates. At 55° it has a 67% ricochet chance.

**Module damage:**
- 40% of each hit goes to one random live module in that zone.
- A module at 0 HP is disabled for 25 s, then comes back at 50% HP.

| Disabled module | Effect |
|---|---|
| Engine | speed capped at 35% |
| Rudder | jammed for the repair time |
| Bridge | dispersion ×1.3, orders delayed 1 s |
| Turret, tubes or launcher | cannot fire |

**Fires:**
- start on a hit with the weapon's fire chance, at most one per zone (so 4 at most)
- each burns **0.3% of max HP per second for 40 s** (12% of HP per fire)

**Flooding:**
- A torpedo hit opens a 12 t/s breach in the struck compartment.
- An open breach also drains **0.2% HP/s**.
- Water stops at the compartment's capacity.

**Damage control** (60 s cooldown) puts out all fires, seals all breaches and pumps 3 t/s per compartment for 20 s.

**List and trim** (small-angle hydrostatics):
- roll = atan( Σ mᵢ yᵢ / ((Δ + W) · GM) ), positive = starboard down
- pitch = −atan( Σ mᵢ xᵢ / ((Δ + W) · GML) ), positive = bow up
- Here mᵢ is the water in compartment i (t), yᵢ = ±B/4, xᵢ is the section centre, W = Σ mᵢ, GM = 1.5 m (5.36 studs), and GML = L.

**Feed into Seakeeping.** Roll and pitch are added to the Seakeeping roll and pitch **targets**, so the springs settle the hull into the list. Buoyancy still lives only in Seakeeping, so it is never counted twice.

Example: one full starboard-midships compartment on a destroyer (175 t) gives **6.34° starboard list** (test).

**Sinking:**
- Triggered when HP ≤ 0, **or** when W > 35% of displacement (the reserve buoyancy is gone).
- An 8 s scripted settle follows: list +35° toward the low side, pitch −8°, and the hull sinks by freeboard + superstructure height.
- The ship then becomes a `ShipDestroyed` event and the wreck despawns after 30 s.

## 6. Torpedo and missile

**Torpedo** (`Torpedo.luau`):
- Position(t) = launch point + heading unit vector · clamp((t − t₀)·s, 0, maxRun). It is fully determined by its launch, so it is replicated once.
- Armed after 150 studs. An unarmed contact is a harmless "dud bump".
- Expires at 3,600 studs.
- **Hit test:** 2D segment against the hull rectangle (slab method in hull-local axes) every server tick.
- **Intercept heading** for AI or "lead" orders: smallest t > 0 solving |**r** + **u**t| = s·t (a quadratic).
  - Example: target at (1500, −2000) crossing west at 28.57 studs/s, torpedo 45 studs/s. Result: **heading 6.345°, t = 44.72 s**.

**Missile** (`Guidance.luau`, a play abstraction):
- Constant speed of 180 studs/s, at a fixed cruise height.
- **Proportional navigation:** a = N·V_c·λ̇ with N = 4.
  - λ̇ = (r × v_rel)/|r|²
  - V_c = −(r·v_rel)/|r|
  - turn rate ω = a / V, capped at **20°/s**
- If the line-of-sight error exceeds 60°, it uses pure pursuit at the cap rate. This lets it turn around after launch.
- The hit test uses the closest approach inside each step with a 15-stud radius, so the missile cannot tunnel through a target.
- It expires at 30 s.
- Tests: hits a target crossing at 27 studs/s from every launch heading (0/90/180/270°) in under 30 s (about 21 s from a 40° launch).

**Point defence** (hazard model):
- λ(r) = λ₀(1 − r/R_pd) with λ₀ = 0.6/s and R_pd = 900.
- Kill chance per tick = 1 − e^(−λ dt), drawn from the deterministic RNG.
- Survival flying straight in = e^(−λ₀R/(2V)) = **22% against one defender, 5% against two**.
- Each extra defending ship within 900 studs adds its own hazard.

## 7. Network and contract additions (v0.2.0, owner C1)

| Message | Direction / transport | Fields |
|---|---|---|
| **FireOrder** | client → server, RemoteEvent | `{v, orderId, shipId, weapon: "MAIN"\|"TORP"\|"MISSILE"\|"DC", target: {kind="ship", id} \| {kind="point", x, z, clickRenderTime}, mode: "single"\|"hold"\|"auto"}` |
| **FireEvent** | server → all, RemoteEvent (reliable, because one event draws a whole salvo) | `{v, salvoId, shipId, mount, weaponId, seed: u32, t0, origin: {x,y,z}, vel: {x,y,z}, n, dRdTheta, range}` |
| **ImpactEvent** | server → all, RemoteEvent | `{v, salvoId, i, t, point: {x,y,z}, kind: "SPLASH"\|"HIT"\|"RICOCHET"\|"ISLAND", shipId?, zone?, outcome?}` |
| **DamageEvent** | server → all, RemoteEvent | `{v, shipId, hp, events: {ModuleDisabled\|FireStarted\|Breach\|FireOut\|ModuleRestored}}` |
| **ShipDestroyed** | server → all, RemoteEvent | `{v, shipId, t, cause}` |
| ShipState (extend) | snapshot | `hp`, `fires` bitfield, `roll_bias_deg`, `pitch_bias_deg`, `dcReadyAt` |
| Missiles | snapshot section | `{id, x, z, heading_deg}` for each live missile |

**Validation**, in order: rate limit → schema → ship owned → module alive → reload ready → target valid (ship visible, or point inside the map) → horizontal range within [min, max] → turret arc (bearing relative to hull inside the mount's arc) → line of sight (missiles only: a 2D ray against the island circles) → mission state. Failures return OrderResult codes:
- new: `E_RELOADING`, `E_OUT_OF_RANGE`, `E_NO_ARC`, `E_NO_LOS`, `E_MODULE_DOWN`
- existing: `E_RATE_LIMIT`

**Bandwidth** (12 ships, worst sustained case):
- Fire events: about 6 salvos/s × about 60 B = 0.36 KB/s.
- Impacts: about 8/s × 35 B = 0.28 KB/s.
- Damage events: about 2/s × 40 B = 0.08 KB/s.
- Missile snapshot section: ≤ 24 × 12 B at 10 Hz = 2.9 KB/s.
- Ship state additions: 12 × 8 B at 10 Hz = 1.0 KB/s.
- **Total about 4.6 KB/s per client**, inside the 15 KB/s budget from `06_TEST_MATRIX` S-05.

## 8. Server cost budget (12 ships)

| Item | Cap | Unit cost | Per 50 ms tick |
|---|---|---|---|
| Live shells | 128 | 3 sub-steps × 0.08 µs | 0.03 ms |
| Shell raycasts after broad phase | ≈ 10–20 per tick (peak 40) | ≈ 5–10 µs (estimate, measure in Studio) | 0.1–0.4 ms |
| Firing solutions | ≈ 6/s, cached max range | 0.24 ms (lead 0.37) | 0.1 ms average, spike 0.4 |
| Torpedoes | 24 | slab test × 12 hulls ≈ 0.2 µs | 0.06 ms |
| Missiles | 24 | PN step 0.16 µs × 3 + PD 12 checks | 0.02 ms |
| Damage ticks | 12 ships | < 5 µs | 0.06 ms |
| **Total combat** | | | **≈ 0.4 ms typical, ≈ 1.0 ms peak** |

This fits alongside movement (≈ 0.3 ms) inside the 2 ms p95 server-tick target. Unit costs were measured in Lune 0.11.2 on the cloud test machine; Studio numbers go in M3.

**Spike guard:** queue firing solutions and do at most 4 per tick; extra orders wait one tick (≤ 50 ms, invisible to the player).

## 9. Roblox implementation plan by lane

| Lane | Paths | Work |
|---|---|---|
| **C1 Codex A** | `src/shared/Contracts/*` (v0.2.0), `src/shared/Combat/*` (adopt the reference modules; see the note below), `src/server/Core/CombatService.luau`, `ProjectileService.luau`, `DamageService.luau`, `src/client/Net/CombatFeed.luau`, `tools/test.luau` (add `"Combat"` to the purity list) | Contract, validation, server projectile loop, raycasts, damage application, events, AI firing (lead and torpedo intercept) |
| **C2 Codex B** | `src/shared/ShipPhysics/Seakeeping.luau`, `HullProfiles.luau`, `assets/physics/HullCollision_*` | Add `rollBias_deg` / `pitchBias_deg` inputs to the Seakeeping targets; scripted sink pose; three-part collision proxies with named parts; engine and rudder module effects in ShipDynamics (speed cap, rudder jam) |
| **C3 Gemini 4 Neon** | `src/client/App/Combat/**` (new), `App/Fx/**` | Replay salvos from FireEvent (identical RK2); tracers (Beam or Trail on a pooled part); muzzle flash and smoke; splash columns and ripples; hit sparks and debris; per-zone fire and smoke emitters; torpedo wakes; missile trail; point-defence tracer streams; list and sink visuals; HUD (reload rings, HP, module icons, damage-control button); range ring and arcs on the chart |
| **DIR Claude** | `docs/12`, `docs/03` (v0.2.0 text) | Review the balance table after the first playtest |

**Ownership note:** `src/shared/Combat/` is a new path. Suggested owner: **C1**, because the server is authoritative and the contract is C1's. C2 reviews the numerical modules (Ballistics, Guidance). Add it to `ownership.json`.

**Client visual-effects hooks** (C3 subscribes through `CombatFeed`): `OnSalvo(salvo)`, `OnImpact(impact)`, `OnDamage(shipId, events)`, `OnDestroyed(shipId)`, `getMissiles()`. Pool every effect object, and cap live tracers at 96 and splashes at 48 on Medium settings.

## 10. Tests (headless, Lune) and thresholds

| Test | Threshold | Status |
|---|---|---|
| Same seed gives the same path | bit-identical doubles over 1,000+ points | PASS |
| No-drag solver vs closed form | ≤ 0.1% (low and high arcs; 800–6,000 studs) | PASS |
| Drag solution accuracy | lands ≤ 1 stud from target; ≤ 12 iterations | PASS |
| Worked example | 11.252° ± 0.02, 7.10 ± 0.02 s, 515 ± 3 studs/s, max range 8,002 ± 5 | PASS |
| Step size | impact and time change ≤ 0.5% from dt 1/60 to 1/120 | PASS (measured 9e-7) |
| Lead | miss ≤ 2 studs vs a crossing target; ≤ 8 iterations | PASS |
| RNG | repeatable; uniform mean 0.5 ± 0.01 over 20k | PASS |
| Dispersion σ | within 5% of spec over 20k samples; mean ≈ 0 | PASS |
| Hit table | analytic values ± 0.01 of the design table | PASS |
| Penetration / ricochet | square-on penetrate; under-pen shatter at 25%; ≥ 60° ricochet; 50° ricochet rate 1/3 ± 0.03 | PASS |
| Flooding | starboard compartment → +6.34° ± 0.05 list; bow flooding → negative trim | PASS |
| Sinking | > 35% flood water → Sinking event; sink pose ≥ 35° list | PASS |
| Fire and damage control | fire ends after 40 s at 12% HP cost; damage control cooldown 60 s | PASS |
| Modules | disabled at 0 HP, restored after 25 s at 50% | PASS |
| Missile | hits from 4 launch headings within 30 s; deterministic | PASS |
| Point defence | stepped survival = e^−1.5 ± 0.005 | PASS |
| Torpedo | arms at 150 ± 5 studs; expires at 80 s; intercept 6.345°, 44.72 s; slab hit test | PASS |
| Purity | `Combat` added to the guard: 0 violations | PASS |

Result: `lune run tools/test` → **16 spec files, 0 failed, 0 purity violations** (22 new combat cases). Full log: `verify/test-output.txt`. Studio tests to add in M-combat:
- raycast hit rate against a stationary target matches §3.1 within ±5 points over 200 shells
- the client tracer endpoint matches the server ImpactEvent point within 0.5 stud
- 12-ship combat soak: server tick p95 ≤ 2 ms
