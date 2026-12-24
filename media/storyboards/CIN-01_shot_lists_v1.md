# CIN-01 — Cinematics shot lists, v1 (Gemini Omni)

Source: Gemini Omni's Google Doc `tidewatch-cinematics.md`, transcribed on 24 Dec 2026 by Claude (director) for the repo. A machine-readable copy with stud conversions is in `CIN-01_shots_v1.json`. **Director's review notes are at the end.** The text above them is Omni's work, unchanged except for layout.

**Mission 1:** Before the Strait Closes.

**Coordinates:** all camera positions and look-at points are relative to *Lantern*'s hull centre at the waterline, in metres, as (right, up, forward).
- +right = starboard, −right = port
- +up = above the waterline
- +forward = toward the bow (bow tip +42 m, stern −42 m)
- Look-at points use the same frame unless they are anchored to a harbour landmark.

**World:** the Tidewatch Isles, a cold green-grey archipelago of basalt islands and lighthouses. Halden Port has slate roofs and a red-and-white light tower.

**Factions:**
- *Tidewatch Relay Company* (player): navy hulls #1E2F4A, white superstructure, amber stripe #E0A23B. Ships: *Lantern* (84 m) and *Swift Tern* (40 m).
- *Corvane Lines* (rival): charcoal hulls #2B2B2E with rust-red trim #9C3B26. Ships: *Kestrel* and *Bulwark*.

**Hard rules for this mission's cinematics:**
- Civilian relay and supply ships only.
- No weapons, combat, damage or military insignia.
- No real navies, brands, places or people.
- No on-screen text except the end card.
- Ships move slowly and heavily.

## A. Intro cutscene — "Before the Strait Closes" (20.0 s, skippable)

| Shot | Dur. | Subject | Camera start → end (m) | Look-at (m) | FOV | Move / easing | Mood and lighting | Radio |
|---|---|---|---|---|---|---|---|---|
| A1 | 3.5 s | Lantern's navy bow and amber stripe parting long green-grey swells; heavy spray off the forefoot | (−12, 3.5, 56) → (−16, 4.0, 50) | (0, 4.0, 32) bow flare and forward deck | 42° | Drift / Linear | Low cold dawn light through grey cloud; light mist; warm amber glow from the forward navigation lamp | None (low diesel thrum, heavy bow wash) |
| A2 | 3.5 s | White superstructure, warm bridge windows, lashed supply containers; Swift Tern off the port quarter | (−32, 9.0, 12) → (−35, 9.5, 2) | (0, 11.0, −6) bridge house and midship deck | 38° | Drift / Sine In-Out | Overcast dawn side-light on white paint and amber stripe; cool slate shadows; light rain streaks begin | None (radio squelch click at 3.2 s) |
| A3 | 3.5 s | Forward past bridge and bow to the basalt isles: the Narrows dead ahead, the Lee passage curving to port, a rain curtain advancing from the east | (14, 14.0, −10), static | (8, 6.0, 180) Narrows entrance and squall line | 50° | Static / none | Heavy storm front darkening the starboard horizon; pale dawn sliver to port; wind-driven rain across the bow | Harbourmaster (filtered VHF): "Storm's coming in from the east." |
| A4 | 3.5 s | Across the choppy strait to Halden Port's slate roofs and blinking light tower in fog; Corvane's Kestrel far off on the eastern flank | (6, 16.0, 60) → (12, 16.5, 64) | (0, 18.0, 320) Halden light tower | 32° | Drift / Sine In-Out | Thickening sea fog on basalt cliffs; warm beacon sweep; cold muted blues and greys | Harbourmaster: "You've got five minutes before I close the strait." |
| A5 (hero) | 6.0 s | Continuous rise from behind Lantern's starboard quarter to a high overhead view of Lantern, Swift Tern, the Narrows and the Lee passage | (24, 10.0, −48) → (30, 135.0, −85) | (−10, 0.0, 60), tracking forward to centre the fleet and the split channel | 55° | Rise / Cubic In-Out, settling into the player command camera | Rain bands across the dark sea; amber stripes read against cold water; low dawn rim light on basalt ridges | None (engine hum fades under wind; control hands to the player at 6.0 s) |

## B. Sting and endings

### Strait-closing sting (3.0 s)

| Shot | Dur. | Subject | Camera start → end (m) | Look-at (m) | FOV | Move / easing | Mood and lighting | Radio |
|---|---|---|---|---|---|---|---|---|
| B1 | 3.0 s | Halden's floating boom gate starts to swing across the strait mouth beneath the light tower; the warning lamp turns steady amber-red | (−18, 7.0, 95) → (−13, 7.5, 98), near the channel entrance ahead of Lantern | (4, 6.0, 155) boom pivot and tower base | 40° | Drift / Linear | Driving rain, dark storm sky, cold slate water; amber-red lamp reflecting off wet basalt | None (deep foghorn blast over distant rain) |

### Win ending (9.0 s)

| Shot | Dur. | Subject | Camera start → end (m) | Look-at (m) | FOV | Move / easing | Mood and lighting | Radio |
|---|---|---|---|---|---|---|---|---|
| B2 | 4.0 s | Lantern easing heavily alongside the stone quay in sheltered water; mooring lines taut; amber stripe reflected on calm dark water | (−22, 4.5, 48) → (−26, 5.5, 40) | (−4, 6.0, 10) port bow and bridge | 42° | Drift / Quad Out | Rain thinning to drizzle; soft dawn light through low cloud; warm lamp glow on wet cobbles | None (throttles cut back, water slapping the quay) |
| B3 | 5.0 s | Slow rise over the docked Lantern revealing the town as quay lamps and windows switch on beneath the tower | (−28, 12.0, −25) → (−42, 58.0, −55) | (15, 14.0, 45) Lantern against the waterfront | 48° | Rise / Cubic In-Out | Rain easing to pale mist; warm gold lamps against cold green-grey water and wet slate | Harbourmaster: "Lines fast. Welcome in, Lantern." |

### Loss ending (8.5 s)

| Shot | Dur. | Subject | Camera start → end (m) | Look-at (m) | FOV | Move / easing | Mood and lighting | Radio |
|---|---|---|---|---|---|---|---|---|
| B4 | 4.0 s | The timber-and-steel boom completes its swing and latches shut; calm lit harbour water behind it | (16, 6.5, 70) → (20, 7.0, 66) | (0, 4.0, 115) latch point and tower | 38° | Drift / Quad Out | Heavy rain and mist; dim grey storm light; warm lamps distant behind the boom | None (mechanical latch clunk, steady wind) |
| B5 | 4.5 s | Lantern holding station outside the closed boom in slow grey swells: hull intact, lights steady, safe but locked out | (−26, 8.0, 35) → (−34, 34.0, 18) | (0, 7.0, 0) Lantern, closed boom behind | 46° | Rise / Sine In-Out | Sombre storm atmosphere; steady rain; warm bridge and mast lights; no distress | Harbourmaster: "Strait's closed, Lantern. Hold outside the outer buoy till it clears." |

---

## Director's review (Claude, 24 Dec 2026)

**Verdict: CIN-01 PASS, with two notes.**

**Checks passed:**
- **Durations add up:** intro 3.5 × 4 + 6.0 = 20.0 s; sting 3.0 s; win 4.0 + 5.0 = 9.0 s; loss 4.0 + 4.5 = 8.5 s.
- **No cut under 2 s.** Every move is drift, static or rise, so all of it can be built with camera tweens.
- **Coordinates fit the ship.** They use the agreed frame and stay inside *Lantern*'s 84 m length.
- **Tone and rules respected:** no damage, no danger, no real-world references, and the loss ending is safe but late.

**Note 1, required fix: A5's hand-off into gameplay.**
- Omni's end pose looks down at **41.9°** with a **55°** field of view. The RTS command camera (decision D-009) runs at **50–55°** pitch with about **35°** FOV, so the "seamless" hand-off would visibly jump.
- The corrected end pose for Gemini 4 Neon to build:
  - end position **(18.0, 135.0, −41.7) m**, same look-at (−10, 0, 60)
  - pitch 52°
  - FOV blends 55° → 35° over the last 2.0 s
- At t = 6.0 s the pose must equal `CameraController`'s RTS pose for the selected ship. This correction is recorded in `CIN-01_shots_v1.json` under `director_correction`.

**Note 2, a story decision for you:** these cinematics follow the civilian story bible (P-002). Since D-009, TIDEWATCH is a military-sim RTS. My recommendation: keep "Before the Strait Closes" as **Mission 1, a logistics and tutorial mission** (*Lantern* is a support ship). That way this work stays usable as is. The "civilian only" rule then applies to Mission 1, and later combat missions get their own storyboards once the military story bible (P-004) is written.

**Stud conversion:** 1 stud = 0.28 m. In Roblox hull space forward is −Z, so a point (right, up, forward) in metres becomes (right/0.28, up/0.28, −forward/0.28) studs. The JSON file already contains both.
