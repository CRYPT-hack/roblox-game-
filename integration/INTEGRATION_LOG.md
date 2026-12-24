# TIDEWATCH I0 integration log

24 December 2026 · Codex A (C1) · M0-C1-07 · contract 0.1.0

**Director review pending.** The production unit suite, formatting, lint, four builds and default-place smoke test passed. The current C3 ownership check and the combined VisualLab harness have open issues. Studio remains **UNVERIFIED**. Main is unchanged.

## Revision record

Both branches started at `origin/main` commit `e622e00eff46b881fe1ea1fb4b825a809120b3b1`. The last merge is `ba4c53fdb106bd20f387a79835c48df115ae062c`. The default-place check was added at `b55d92a5ff7fed16998dca21542530f110e2a44f`. Only evidence follows. To identify the evidence commit itself, run `git log -1 --format=%H -- integration/INTEGRATION_LOG.md`.

All six merges used `git merge --no-ff`. Both parents were verified in order. The first parent is the previous row's merge, starting at main. The second parent is the source tip. P-003 path counts agree for each branch delta and its first-parent merge delta.

| Order | Branch | Source tip | Merge commit | Paths / denied |
|---|---|---|---|---|
| 1 | `c1/I0-FIXES` | `3aa07edf97cc46ee8d5a39e95372e21b98915b8f` | `af7add712509e33d8d850edea4a6c6d0e2a12620` | 2 / 0 |
| 2 | `c1/M0-C1-06-reports` | `f52aa87390b28adbb8c18bfdb21e9470cb5c7c53` | `adbc504eb1de5c49228cfea9306672b2c12699a3` | 2 / 0 |
| 3 | `c2/M0-C2-02-reports` | `f72094b29a557022ded6213cd54b5836c8f63513` | `9244d3384ace731f5e24ba92f6c56acb1262c749` | 2 / 0 |
| 4 | `c3/M0-C3-01` | `0678dc9260eb703a2c6a9aec8855f669a437523d` | `93ec09b10f42c13b436948802066a097c0ee8237` | 3 / 2 |
| 5 | `c3/M0-C3-03` | `12f90c9d1f29d453134027a5543cb9c2c378e36c` | `ce33f879f79eeb698026bbd005614ba55e41e07d` | 2 / 0 |
| 6 | `c4/G-04` | `4b195f9c77f93c16612242b311d797689d2f4a78` | `ba4c53fdb106bd20f387a79835c48df115ae062c` | 85 / 0 |

### Merge bases for source checks

- `c1/I0-FIXES` uses `e622e00eff46b881fe1ea1fb4b825a809120b3b1`.
- `c1/M0-C1-06-reports` uses `206d634403c84d1b2a3a84894a4f81a7af1690c9`.
- `c2/M0-C2-02-reports` uses `206d634403c84d1b2a3a84894a4f81a7af1690c9`.
- `c3/M0-C3-01` uses `6bd53c271fadd9854468da3f8d90f1c4dc488c87`.
- `c3/M0-C3-03` uses `0678dc9260eb703a2c6a9aec8855f669a437523d`.
- `c4/G-04` uses `206d634403c84d1b2a3a84894a4f81a7af1690c9`.

### All incoming non-merge commits and the integration check

```text
0678dc9260eb703a2c6a9aec8855f669a437523d M0-C3-01 Align placeholder hull palette to Tidewatch navy and expose read-only getVisualPose
12f90c9d1f29d453134027a5543cb9c2c378e36c M0-C3-03 Record GEMINI 4 NEON (C3) M0 report, fallback checks and Studio procedure
732f80fb078d53c8ed19cd31418ba074e924415a G-01 Drive reversible lighting presets from weather and optional clock
91990977c5afc89462d7ab8dbbd12fddf401219a G-02 Unify adaptive tier limits, frame allowances and reusable effect pools
8a8e5efd00e37204d184cbecaaf25ee93e5d891c G-03 Render the P-003 fleet with manifest pivots, pooled LOD rigs and state adapter
ca21c85abc18def0ee7a5cdbe732999b9a6cfdb8 G-04 Stitch sampled ocean rings, add surface detail, fallback and review probes
f52aa87390b28adbb8c18bfdb21e9470cb5c7c53 M0-C1-06 Archive core task reports and check transcript
605bab351a4ee91d56a928f4c88c9a3e27dbe82e G-04 Include the four graphics reports and reproducible VisualLab checks
f72094b29a557022ded6213cd54b5836c8f63513 M0-C2-02 Archive physics task reports and benchmark transcript
47a78f0a2ad23e3dbf4dd9826fed695e3779b573 G-04-1 Match drawn hull motion to the scaled ocean and flat plane
4b195f9c77f93c16612242b311d797689d2f4a78 G-04-1 Record G-01 through G-04 review and Studio procedures
3aa07edf97cc46ee8d5a39e95372e21b98915b8f I0-FIXES Accept C4 ownership checks and set realistic lighting in TideWatch
b55d92a5ff7fed16998dca21542530f110e2a44f I0 Check server startup and C4 ship poses in the default place
```

### Conflict resolution and scope

The only conflict was `src/client/App/Ships/ShipRenderer.luau`. Restored the entire file from C4, including `getVisualPose`. Its Git blob is `4ba9cab8ec9cf5200d5bff17f281b7847db4b77a` in both trees. The retained C3 PlaceholderHull palette has blob `ab9e8acd980db1cb8a598723e9a4126ef02880fe`.

Skipped a separate merge of `c3/M1-C3-01-vfx` (`ff12fa116ef9252deaa4455552acf48c74c3cf28`). C4 supplies Adaptive, Look, Rig and Surface. The VFX tip itself is outside the ancestry, and its extra environment and audio files are absent. No M1 physics merge, prototype port, contract edits or policy changes.

## Verification

| Check | Result |
|---|---|
| Toolchain | Rokit install succeeded. Rojo 7.8.1, Lune 0.11.2, StyLua 2.7.0, Selene 0.33.0. |
| Lighting | Replaced Technology in default.project.json. Read Enum.LightingStyle.Realistic and PrioritizeLightingQuality=false from the built binary. The test project retains its original settings. |
| Tests | 57 cases in 17 specs passed. Purity scan clean for 21 shared files. Another 22 prototype cases passed in an isolated directory. |
| Formatting and lint | StyLua and Selene passed on src, tools, lab and integration. No warnings. Git whitespace checks passed. |
| Default place | Both entry points ran with simulated services. Verified seven remotes, fake feed, northwest motion, chart controls, C4 models, ocean, pose copy isolation and the separate C3 placeholder palette. The mock supplies noon because Lune lacks a ClockTime default. |
| PhysicsLab | 23 scripts compiled, 17 distinct buoy positions and no terrain. |
| Ownership | Five of six ranges passed P-003. The C1 smoke test passed separately. The checker accepted all 85 C4 paths and correctly rejected both an unknown c5 and an intentional C4 check on C1 files. |
| Assets | All 12 GLBs matched the packer. glTF validation reported zero errors or warnings. |
| Studio | No live render, memory, FPS, network observations, screenshots or recordings. Simulated frame durations are injected values. |

### Open checks

1. **Current ownership.** Both P-003 checks for `c3/M0-C3-01` flag `src/client/App/Ships/PlaceholderHull.luau` and `src/client/App/Ships/ShipRenderer.luau` as C4-owned. The historical P-001 policy passes all three paths. The final C4 renderer supersedes the C3 renderer. The C3 placeholder remains. The director can review this historical change without weakening the current policy.
2. **Combined VisualLab check.** The direct `lune run lab/visual/check_visual` and C4's wrapper both stop at the old `M08.Bridge` assertion. C3 also expects `M08.Bow`. G-04 uses `M08.AX_LANTERN.BridgeGlass` and a class-specific superstructure. C3 can check the legacy palette on an explicit PlaceholderHull instance, then check live class models separately, as in `integration/check_i0.luau`. The lab and renderer files remain as merged.
3. **Separate checks.** The original C3 test passed against the pre-C4 build. C4's harness passed 60 simulated seconds on the byte-identical I0 VisualLab binary, plus the mock fleet, 20 blend probes, waterline at 0/700/928/2000 studs, mesh denial and teardown. Those results supplement the failed combined check.

## Reproduction and evidence

[Worker report](../reports/codex1/I0.txt) and [full commands, exit statuses and output](../reports/codex1/I0-checks.txt). Place files are local artifacts excluded from Git. Each built twice with identical SHA-256.

```text
build/TideWatch.rbxl 194028 bytes, SHA256 56a224a31151dfcec2308e0ff0864328a9f0f432b65832ffd61924fe6a2699be
build/TideWatchTests.rbxl 198543 bytes, SHA256 caab117674e3a815b3fc54c9b91dcc37fac2721a9cac8ba5beccdc48bbabb87a
build/PhysicsLab.rbxl 17982 bytes, SHA256 5dc9856c6e6fd41ba77fd769cbfefaf7d18319c5d94e570c6a11ba10239503b4
build/VisualLab.rbxl 193352 bytes, SHA256 98ae2855896bc7a429152f82df2164ac4506e7a2546464c4ccbe743720ab852c
```

```sh
rokit install
lune run tools/test
stylua --check src tools lab integration
selene src tools lab integration
rojo build default.project.json -o build/TideWatch.rbxl
rojo build tests.project.json -o build/TideWatchTests.rbxl
rojo build lab/physics/physics.project.json -o build/PhysicsLab.rbxl
rojo build lab/visual/visual.project.json -o build/VisualLab.rbxl
lune run integration/check_i0
lune run lab/physics/check_course
lune run lab/visual/check_visual
```

For each ownership row use `lune run tools/check_ownership <merge-base> <source-tip> --as <lane>`, then repeat with the first parent and merge SHA. See the transcript for all ranges.

For C3, export `src` and `lab/visual` from the fifth merge into a scratch directory, build VisualLab there and run its check. For C4, export `lab/visual/check_visual.luau`, `reports/codexC/verification` and `src/tests/studio/render` from the C4 source tip into a second scratch directory. Copy the integrated VisualLab binary into its build folder and run the four commands recorded under i0-c4-check. Both harnesses were used unchanged.

## Studio procedure

1. Open build/TideWatch.rbxl in Studio and press Play. Check for TideWatch server v0.1.0 and TideWatch client v0.1.0 (FakeStateFeed) in Output. Watch for 60 seconds and capture any errors.
2. Expect M08 near (0, 3214), moving northwest toward (-1931, 0), with C02 circling. Look for C4 ship models or their fallback proxies. I0 uses M0 flat physics.
3. Press Tab for overhead, then Tab for the chart. Check both legs of the LEE route, the north-up map, the moving M08 icon and its initial highlight.
4. Press 1 to select C02 and 2 to reselect M08. Verify the information panel and highlight. This follows the actual FakeStateFeed ordering, which differs from the key-1 expectation in docs/05. Press Tab again to return to ship view.
5. With the viewport focused, press F8 to pause the initial recording. Press F8 again to start a fresh window. Wait 30 seconds and press F8 to pause. Copy the FrameLogger line with sample count, median, p95, p99 and graphics level.
6. Record the tested SHA, device, graphics settings, Studio version and Output. Include the chart screenshot and 15–30 seconds of side-on and overhead footage for director review.
