# 01 — Design numbers: scale, routes, motion and weather

Rev. P-001, 14 Dec 2026. Every number here is an **adjustable design assumption** unless marked as a fact. All arithmetic was checked with a script (results below).

## 1. Scale convention (one convention for the whole project)

| Quantity | Real | Game | Rule |
|----------|------|------|------|
| Length | 1 m | 3.5714 studs | 1 stud = 0.28 m (Creator Hub fact) |
| M 08 hull | 84 m | **300 studs** | |
| M 08 cruise | 8 m/s | **28.571 studs/s** | |
| C 02 hull / cruise | 40 m / 18 m/s | 142.9 studs / 64.29 studs/s | |
| Shortcut (Narrows) | 1.8 km | 6,428.6 studs | |
| Sheltered (Lee passage) | 2.1 km | 7,500 studs | |
| Gravity in **our** sim | 9.81 m/s² | 35.036 studs/s² | Our Luau integrator only. `Workspace.Gravity` is not changed |
| Time | 1 s | 1 s | No time compression in M0–M4 |
| Mass | t | t (stored in config as tonnes) | Our sim never feeds mass into the Roblox solver, so RMU conversion is not needed |

**Axes:** +Y is up. **North = −Z**, **East = +X**. Heading is in degrees, clockwise from north, in the range [0, 360). Heading 0 points along −Z, heading 90 along +X. Direction vector for heading θ: `(sin θ, 0, −cos θ)`. Chart coordinates: chartX = worldX, chartY = worldZ (the chart draws north up, so screen-up = −Z).

**Sea level:** `SEA_LEVEL_Y = 0`. The map is centred on the origin. Its largest coordinate is about 5,400 studs, where float32 spacing is about 0.0005 stud. Precision is not a risk at this map size (re-check if the map grows past about 16,000 studs).

**Avatars:** players do not walk on deck in M0–M5. An R15 avatar (about 5 studs tall, roughly 1.4 m) beside a 300-stud hull would look tiny but correct, so no avatar rescaling is needed.

**Map:** 3.0 × 2.6 km = 10,714 × 9,286 studs, centred on the origin (x ∈ [−5357, 5357], z ∈ [−4643, 4643]).

## 2. Mission layout (Mission `STRAIT_01`)

| Feature | Position (x, z) studs | Size |
|---------|----------------------|------|
| Fork Buoy (M 08 start, heading 0) | (0, 3214.3) | — |
| Halden Port dock zone | (0, −3214.3) | radius 250 |
| Narrows shortcut | straight line Fork → Port | 6,428.6 long |
| Lee passage waypoint W | (−1931.5, 0) | legs of 3,750 each → 7,500 total |
| Gull Rock (island) | centre (−700, 0) | radius 450 |
| Kessel Isle (island) | centre (900, 200) | radius 600 |
| Narrows gap | x from −250 to 300 at z ≈ 0 | 550 studs (154 m) wide |
| Relay Alpha | (2200, −800) | radius 400 |
| Relay Bravo | (−3200, −2000) | radius 400 |
| Rival spawn (R 11 courier, R 14 support) | (3800, 3200) | — |
| Lee shelter region (exposure 0.35) | x < −1100, \|z\| < 2600, 300-stud blend | |

Course change at W: the leg bearings are 329° then 031°, a 62° turn.

## 3. Route timing (fact-checked arithmetic)

Assuming a steady 8 m/s, no acceleration and no turning:

| Case | Time |
|------|------|
| Shortcut, calm | 1800 / 8 = **225.0 s** |
| Sheltered, calm | 2100 / 8 = **262.5 s** |
| Shortcut, 20% slower (6.4 m/s) | **281.25 s** |
| Break-even shortcut speed | 1800 / 262.5 = **6.857 m/s**, a speed loss of **14.29%** |

A shortcut loss above 14.3% (averaged along the route) makes the sheltered route faster. The storm closes the strait at **300 s**. In calm water the sheltered route has 37.5 s of slack.

## 4. How ship motion changes the decision

The ship model (owned by Codex 2) is a fixed-step Luau integrator. Its parameters are design assumptions.

**Surge (forward speed):** `du/dt = T/m − a·u − b·u·|u| − k_turn·|r|·u`
- a = 0.02 s⁻¹, b = 0.004 m⁻¹. At cruise, thrust per unit mass = 0.02·8 + 0.004·64 = 0.416 m/s².
- Engine response is a first-order lag with τ = 8 s, so throttle changes take tens of seconds to show.
- **Coasting stop** (thrust 0, from 8 m/s to below 0.25 m/s): x = (1/b)·ln((a + b·8)/(a + b·0.25)) = **226.7 m (809.6 studs, about 2.7 hull lengths)** in t = **128 s**.

**Yaw (turning), first-order Nomoto model:** `τ_r·dr/dt + r = K·δ·u`, with δ ∈ [−1, 1] the rudder.
- Steady turn radius R = 1/(K·δ). With K = 1/168 m⁻¹ at full rudder, R = 168 m, so the tactical diameter is 336 m = **4 hull lengths (1,200 studs)**. τ_r = 6 s.
- k_turn is chosen so that a steady full-rudder turn loses about 15% speed.

**What this means for the player:**
- The 550-stud Narrows gap is narrower than M 08's turning circle (1,200 studs). The approach must be lined up early. A late correction risks **"Grounded — delayed 30 s"** (a game-only setback).
- The Lee passage has one 62° turn at W, costing an estimated 3–5 s of turn speed loss. This is included in the ETA once calibrated in M2 (task M2-C1-04).
- Because the ship coasts 227 m and its engine lags 8 s, the player has to commit to a route. Changing their mind halfway costs far more than the straight-line ETAs suggest.

## 5. How weather changes the decision

The weather timeline is mission data owned by Codex 1. Intensity is I(t) = 0.15 up to t = 30 s, rises linearly to 1.0 at t = 210 s, then holds.

Wave amplitude is scaled by `(0.1 + 0.9·I) × exposure(x, z)`. Exposure is 1.0 in open water (including the Narrows) and 0.35 in the Lee shelter region.

Storm wave components (exposure 1, I = 1). Waves come **from the east** (they travel toward heading 270):

| # | Amplitude | Wavelength | Travel heading | Period (deep water ω² = g·k) |
|---|-----------|-----------|----------------|-------------------------------|
| 1 | 1.40 m (5.00 studs) | 100 m (357.1 studs) | 270° | 8.00 s |
| 2 | 0.60 m (2.14 studs) | 60 m (214.3 studs) | 250° | 6.20 s |
| 3 | 0.35 m (1.25 studs) | 40 m (142.9 studs) | 290° | 5.06 s |

Smaller detail (ripples, chop) is visual only (a normal map) and is **never** part of the height function.

**Speed loss in waves:** L = L_max · I · exposure · h(rel), with L_max = 0.30 and h = 1.0 for beam seas, 1.2 for head seas and 0.6 for following seas (blended by the cosine of the relative wave heading). Speed = commanded × (1 − L).

**Roll:** M 08 heading north on the Narrows meets these waves on the beam. Roll grows with I × exposure. If roll exceeds 12° while in exposed water, the setback **"Cargo shifted"** applies: speed is capped at Slow (4 m/s) for 20 s, costing about 10 s. It can happen at most once per 60 s. The Lee passage (exposure 0.35) almost never triggers it.

**Simulated result** (fixed-step script, M 08 underway at 8 m/s, speed loss only, no setbacks):

| Decision made at | Shortcut arrives | Lee arrives | Shortcut ahead by |
|------------------|------------------|-------------|-------------------|
| t = 0 s | 260.8 s | 276.9 s | 16.1 s |
| t = 20 s | 289.4 s | 299.2 s | 9.9 s |
| t = 40 s | 317.8 s (misses) | 321.5 s (misses) | 3.7 s |

**Design reading:**
- A prompt shortcut is about 16 s faster *only if* M 08 suffers no cargo setback. **Two setbacks** (about 20 s) make the Lee passage the better choice.
- The setback chance depends on the storm's timing, so the decision is a real gamble on weather, not a lookup.
- Indecision is punished hard. The mission clock therefore starts only when the player presses **Begin** or gives a first order, after a briefing of at most 20 s.
- **Tuning knobs**, in order of preference: L_max, the roll threshold, the storm ramp start and end times, and the Lee exposure.

## 6. Seakeeping (heave, pitch, roll) — one model, one place

Hull sampling uses 6 points given as (starboard, forward) offsets in studs from the hull centre. The beam is assumed to be 14 m (50 studs), so the side points sit 22 studs out: (0, 135), (−22, 70), (22, 70), (−22, −70), (22, −70), (0, −135).

1. Sample η at each point with `WaveField.heightAt(x, z, t, params)`.
2. Fit a plane by least squares to get the target heave z*, pitch θ* and roll φ*.
3. Low-pass each with a second-order spring-damper: `x'' + 2ζω·x' + ω²·(x − x*) = 0`.
   - Heave: T = 3 s, ζ = 0.70. Pitch: T = 3 s, ζ = 0.70 (D-014; was 6 s, 0.30, which overshot beam waves by 37%). Roll: T = 10 s, ζ = 0.10, with roll excitation gain G_roll = 1.6 applied to φ*.
   - A turn adds outward heel: φ_turn = −k_heel·u·r, about 3° in a steady cruise turn.
4. Integrate with semi-implicit Euler at a fixed 1/60 s substep (accumulator), so motion does not depend on frame rate.

**Mass and buoyancy balance at rest.** With hydrostatic stiffness k = ρ·g·A_wp and ω² = k/m_eff, the model works in deviations from the resting waterline (draft 4.5 m = 16.07 studs). Equilibrium is exact by construction. Test P-01 checks for drift.

**Roll decay check.** With ζ = 0.10, successive peaks shrink by e^(−2πζ/√(1−ζ²)) = 0.532 per cycle, so a 10° roll falls below 0.8° after 4 cycles.

**No double buoyancy.** No Roblox buoyancy acts on any ship. Ships use no Terrain water in the baseline. Visual hulls are anchored and placed by CFrame. Collision hulls are anchored and moved by the server. Buoyancy exists only in `Seakeeping.luau`.

## 7. Clock

- `serverTime = workspace:GetServerTimeNow()` is the single time source for waves, weather and mission timing on both sides.
- The server simulation steps at a fixed 0.05 s, with tick n at `simEpoch + n·0.05`.
- The client draws water at `t_now = GetServerTimeNow()`. It draws ship *planar* positions interpolated at `t_now − 0.2 s`, but evaluates seakeeping at `t_now` at the drawn position. This keeps the hull on the visible water. The planar lag of 0.2 s × 8 m/s = 1.6 m (5.7 studs) is identical for every client.
