# Neon Rush — approved development roadmap

**Decision approved:** 18 November 2026. World Adventure is the official **v0.5** milestone. Android export and AdMob are deferred to later milestones. Preserve Endless Mode and all existing player saves.

See the [24 December 2026 product and launch addendum](PRODUCT_RELEASE_ADDENDUM.md) for the compatible Claude recommendations, validation gates and Android-first release plan.

## Current verified baseline
- [x] v0.2 gameplay previously play-tested in Godot 4.7.2
- [x] v0.3 neon visuals, feedback and generated sounds committed
- [ ] v0.3 full runtime/device QA
- [x] v0.4 shield, magnet, persistent crystals, four skins and three daily missions committed
- [ ] v0.4 runtime QA, save migration, gameplay balance and UI checks (see `docs/V04_TESTING.md`)
- [ ] No verified Android APK, AdMob integration, production release or analytics

## v0.4.2 — Current sprint

The stability branch includes obstacle fairness and collision fixes, a predictive automated player, seed controls, and arcade updates. Commit [27a79cb](https://github.com/JoshKing15/neon-rush-android/commit/27a79cb) includes the menu and HUD redesign, retry and combo feedback, crystal routes, six skins, and five power-ups. The local audio update adds independent mute settings, sound effects, and ten level and ten boss music loops. The soundtrack library is playable in settings, and Endless uses the first level track.

- [x] Historical v0.4.2 result at ed129f5: five-game diagnostic, 100 full-duration survivors in the 60-second batch, and 19 feature checks passed. [GitHub Actions run](https://github.com/JoshKing15/neon-rush-android/actions/runs/45675195809)
- [ ] Verify the current candidate with the diagnostic, 100 × 60-second stress run, feature checks, and rendered checkpoints.
- [x] Run local extended QA: 100 × 120 seconds, 100 × 180 seconds (including the hard tier from 60 seconds), and 20 × 300 seconds.
- [ ] Replay seeds to check determinism, review survival and collision reports, and verify human reaction time and obstacle readability.
- [ ] Investigate the Godot exit resource warning and play the candidate manually, including audio mute persistence, retry, power-ups, and existing saves.
- [ ] Obtain approval for the merge and release.

The GitHub Actions workflow runs the standard checks on branch pushes. To run the extended batches, dispatch **Neon Rush Auto-Play QA** with **extended_qa** enabled. Extended reports appear under **reports/extended** in the workflow artifact. Inspect survival separately from runner status. Automated gameplay and screenshot checks run silently. Verify soundtrack playback, mute preferences, and audio shutdown in the local interactive preview.

### Local candidate QA — 2 December 2026

Tested in Godot 4.4.1 on Windows, using the local audio and QA changes on top of 27a79cb. This is local evidence for the release candidate.

- 60-second baseline: 100/100 survived. Extended batches: 100/100 at 120 seconds, 100/100 at 180 seconds, and 20/20 at 300 seconds. All runs completed with zero runner errors or warnings.
- Deterministic replay: five identical seeds produced byte-identical gameplay reports in two isolated runs.
- Audio-enabled preview: normal window close exited successfully, with unreleased tone and Ogg playback resources logged. A timed shutdown exited with an access violation. Silent WASAPI and dummy audio both exited successfully, though dummy audio still logged unreleased resources.

### Audio shutdown retest — 3 December 2026

Godot 4.4.1 on Windows now stops the three audio channels and gives the mixer time to release playback on a normal window close. Both the real Windows close and a close request with music, effects, and an arcade tone active exited cleanly, with no ObjectDB or resource errors. All 19 feature checks passed. Forced engine termination bypasses the normal window-close handler and remains outside this verification.

## v0.5 — World Adventure vertical slice (APPROVED)
Goal: one **polished ten-level World 1**, expandable toward 100 levels in ten themed worlds.

- [ ] Stabilize v0.4 and fix regressions before refactoring
- [ ] Separate gameplay, level management, progression, missions and persistence into maintainable components
- [ ] Preserve the existing Endless Mode and migrate saves without losing best score, crystals, skins or mission data
- [ ] Build data-driven level definitions, level-selection UI and completion/progress persistence
- [ ] Author and test World 1: Neon District, levels 1–10
- [ ] Introduce two readable hazards: moving blocks and telegraphed laser gates
- [ ] Add three-star level goals and replay support
- [ ] Implement and play-test Prism Warden, a three-lane boss with clearly warned attack phases
- [ ] Validate level fairness, pause/retry behavior, screen readability and performance in Godot

**Acceptance gate:** All ten levels are playable and completable; stars and unlocks persist; no known impossible obstacle waves; Endless Mode still works; v0.4 saves remain intact; no critical runtime errors. Committed code is **not** equivalent to play-tested functionality.

### Proposed Neon District level order

| Level | Proposed name | Focus |
| --- | --- | --- |
| 1 | First Light | Movement and single obstacles |
| 2 | Crystal Street | Crystal routes and lane changes |
| 3 | Neon Traffic | Alternating obstacle patterns |
| 4 | Shield Circuit | Shields and tighter paths |
| 5 | Moving Shadows | Moving obstacles |
| 6 | Laser Avenue | Telegraphed laser gates |
| 7 | Magnetic Rush | Magnets and mixed hazards |
| 8 | Velocity Zone | Faster, more complex patterns |
| 9 | Prism Approach | Combined mechanics and boss preparation |
| 10 | Prism Warden | First boss encounter |

Pair each level with its numbered track and use Boss 01 for Prism Warden. The ten boss tracks are an audio library for future encounters.

## Long-term World Adventure vision (NOT v0.5 scope)
- [ ] Ten themed worlds × ten levels = 100 levels
- [ ] Five distinct boss concepts, with later remixed encounters
- [ ] XP, achievements, weekly challenges and optional daily seeded courses
- [ ] Retention analytics and playtesting-driven difficulty tuning
- [ ] Expand content only after World 1 meets quality and fairness gates

Proposed world order after Neon District: Cyber Highway, Digital Jungle, Frozen Circuit, Inferno Core, Gravity Void, Toxic Sector, Quantum City, Dark Network, and Final Singularity. Treat v0.6 expansion, v0.7 retention, v0.8 Android optimization, v0.9 monetization and beta, and v1.0 launch as planning targets.

## Later milestone — Android and monetization (DEFERRED)
- [ ] Android export and device testing, meeting applicable Play target API and native library page-size requirements
- [ ] AdMob **test ads**, consent handling, opt-in rewarded continues, verified reward callbacks and carefully capped interstitials
- [ ] Privacy policy, crash/retention analytics, Google Play testing and release preparation
- [ ] No live ads or release until the build and policies are verified

## 60-day planning baseline (not a verified deadline)
| Days | Planned outcome |
| --- | --- |
| 1–7 | v0.4 QA, save-safety tests, refactor foundation |
| 8–14 | Level manager, world map, levels 1–5 |
| 15–21 | Moving blocks, laser gates, fairness tests, three-star goals |
| 22–30 | World 1 levels 1–10, Prism Warden, polish |
| 31–40 | Prototype/expand Worlds 2–3 only if World 1 is stable |
| 41–47 | XP/achievements and analytics groundwork |
| 48–54 | Android export investigation and device optimization |
| 55–60 | Player testing, tuning and release-scope review |

**Scope guard:** The 60-day target is one polished world and approximately 20–30 testable levels if time allows, **not** a promise to finish all 100 levels. Android/AdMob work is downstream of the v0.5 World Adventure gate.

## Project-management review protocol
For every progress review: inspect latest commits and relevant source files; compare eight phases (stabilization, architecture, World 1, mechanics, boss, expansion, analytics, Android/ads); label each Complete, In Progress, Blocked or Not Started; distinguish committed code from runtime-tested features; identify risks and scope changes; recommend three next tasks. Do not modify code, publish, or change approved scope without explicit authorization.
