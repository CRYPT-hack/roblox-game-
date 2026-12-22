# TIDEWATCH • M1-C3-01 visual review

Branch `c3/M1-C3-01-vfx` from GitHub `d49abe2` (C3 M0). Local ZIP tracking base `5f0c24a`. **Studio runtime and 60 fps target UNVERIFIED.**

## Scope and integration

ClientApp starts and cleans up a weather-driven late-afternoon grade, procedural cloud banks, rain, distant gulls, glints, foam and spatial dressing. Hulls retain the existing keel pivot, dimensions and interpolation. Added deck equipment, running lights, wake, spray, exhaust, flag and overhead outline. Camera uses eased movement, pose feedback and throttle FOV. Chart retains the store's per-frame interpolated positions and adds a fade, textured gradient, active ID glow and HUD styling. F8 includes the tier. Automatic starts at High. Manual levels 1–2, 3–5, 6–8 and 9–10 cap Low through Ultra. Every four seconds, mean frame time above 20 ms drops one tier and below 17 ms recovers one within the cap. Effects blend toward that target. Shadow and focus enablement change discretely.

No server, entry, physics, network, contract, project file or integrated place edits. The base lacks README.md, docs including 07_REPORT_TEMPLATE.md, and ownership.json. This standalone report follows the supplied brief. No debug getters were present in the source snapshot. Camera consumes the renderer's existing step result. Surface uses WaveField.heightAt with the renderer's parameters. WeatherWaves currently returns FLAT. No independent sea displacement. The lab's existing plane and shore tint stay flat. Integrated water rendering remains dependent on the future OceanRenderer. Relay foam is faint decoration around mission zones.

## Checks

- lune run tools/test passed 13 spec files with zero failures or purity violations, including tier limits, hysteresis, tint, foam, glints, finish and speed.
- selene src/client/App passed with zero warnings or errors. stylua --check passed for App, visual unit specs and the visual harness.
- rojo build lab/visual/visual.project.json -o build/VisualLab.rbxl passed. No binary place in Git.
- lune run lab/visual/check_visual passed 3,601 simulated frames, launch rig/effects, selection, chart, camera and F8. Injected 16.67 ms deltas yielded High and p95 16.67 ms. This is a logic test with mocked services, not a hardware benchmark.
- lune run tools/check_ownership 5f0c24a HEAD --as c3 blocked at line 5 by missing ownership.json. Check the diff against the supplied allowed paths. Request planner restore policy and reference docs.

## Studio acceptance procedure

1. Build using the command above and open build/VisualLab.rbxl in Studio. Use a disposable lab copy. Select Lighting and set Technology to Future if available, or LightingStyle to Realistic with PrioritizeLightingQuality enabled on newer Studio. LocalScripts cannot set the protected renderer technology. No project changes made.
2. For sound, import the original seven-second mono Vorbis loops in assets/visual/audio via Asset Manager under the experience owner. Grant experience access. Set SoundService string attributes TidewatchWind, TidewatchSurf and TidewatchCreak to the corresponding rbxassetid:// values before Play. With no IDs those channels remain silent. No master settings hook exists.
3. Open Output and press Play (F5). Expect M08, blue haze, banked clouds developing over several seconds, glints, a pale wake and wind/surf audio. Right-drag and wheel orbit and zoom. Inspect the rails, bridge glazing, funnel and fluttering flag.
4. Press 1 for C02. Look for a brighter wake at speed, spray, smoke and pulsing port red/starboard green lights. Press 2 to return to M08. Check no client hull can collide.
5. Press Tab once, wait one second, then repeat twice. Expect north-up Overhead with outlines, Chart with a fading overlay, then Ship with bow focus. Verify FOV responds to throttle. With flat M0 seas, rough-water bob, crest foam and roll creaks may be absent. Repeat with a planner-approved nonflat shared preset when available.
6. Reopen Chart with two Tab presses. Switch 1/2. Confirm glowing active ID, continuous movement, remaining route where available, islands, bounds, wheel zoom, drag and Home fit. No targeting overlays.
7. Run for 60 seconds. Check Output for errors and press F8 for median, p95, p99, graphics and tier. Press F8 again to reset. Test manual levels 1 and 10 for at least 16 seconds each. Check reduced particles and shadows on Low. Record actual hardware and frame times. Continue through 210 seconds to see rain and haze rise. Verify no accumulating duplicate effects after stopping and replaying.

## Planner requests

Optional future WeatherState.clockTimeHours for synchronized sun time. Until then intensity drives a local 16.85–17.70 hour range. Supply approved audio IDs, renderer settings and nonflat lab inputs for acceptance. No gameplay work or merge included.
