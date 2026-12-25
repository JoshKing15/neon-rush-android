# Neon Rush development handoff

Continue on `dev/world1-release-qa`, based on World 1 commit `a5d7461`.
Keep [the approved roadmap](ROADMAP.md) and preserve the existing save format, Endless controls, power-ups, missions and unlocks.

## Candidate changes

The level map recommends the next stage, then missing three-star runs, then clean clears. District Master is derived from existing progress. Check each state on a narrow screen and check the pause goal while collecting crystals.

## Repeat the checks

Use Godot 4.4.1 on PATH for the CI baseline. Keep separate report folders for each revision.

```sh
python3 tools/verify_world1.py
python3 tools/verify_profile_relaunch.py
python3 tools/run_autoplay.py --runs 100 --seconds 60 --timeout 900 --output reports/stress
python3 tools/run_autoplay.py --suite features --output reports/features
```

The separate profile relaunch test uses a synthetic v0.4-format profile (matching a8c4f7a), preserves legacy wallet, score, skins and missions, then checks new stars, unlock, badge, record and swipe preference after a fresh process. It never opens a player’s real save.

The first command compares two five-run reports byte for byte, then checks touch controls, adventure, gates, rewards and preview mode. Review full_duration_survivors separately from runner status. A delayed-tap pass follows a known route. It cannot prove a new player will spot the route.

## Three next tasks

1. Check the exact commit in Godot 4.4.1, review rendered screens and replay any failed seeds. Check an isolated copy of a v0.4 profile before and after relaunch, comparing crystals, best score, skins, missions and unlocks.
2. Follow [the playtest](WORLD_1_PLAYTEST.md) and [pacing comparison](RUNNER_PACING_PLAYTEST.md). Test tap, swipe, pause, retry, mute and resume on Android. Check every stage including the boss. Use five new players for initial feedback. Record anonymous observations in the table below.
3. Fix and retest unreadable hazards, accidental inputs, lost progress or critical errors. Report evidence and open issues before expanding. Keep merge and publication pending owner approval.

| Build and device | Level and input | First attempt duration | Hazard or missed cue | Retry outcome | Save and audio after restart |
| --- | --- | --- | --- | --- | --- |
| | | | | | |

After World 1 passes, take Cyber Highway and Digital Jungle one at a time. Repeat fairness and save checks per world. Follow the roadmap for progression, retention, Android optimisation, consent and test ads, beta and launch review. Keep live ads off.

Product/launch additions are recorded in [PRODUCT_RELEASE_ADDENDUM.md](PRODUCT_RELEASE_ADDENDUM.md). Keep real handset and five-new-player testing open; no future world expansion until the World 1 gate passes.

## Map layout regression (24 December)

The v12 source (`ab05213`) overflowed the logical 480×854 viewport in preview
mode: the panel bottom was 951 and the Practice Prism Warden button started
at y=869, outside the visible screen. This was reproduced using the actual
Godot 4.4.1 scene with a disposable profile. Compact two-line stage buttons
retain at least 48 logical pixels of height and the map starts higher; normal
menus restore their original position. No stage charts or save data changed.

The new `tests/screenshots_world1_map.gd` checks five map states (first level,
next level, missing stars, clean clear and District Master) with and without
preview practice. CI captures all five and the staged pause goal on a 360×800 requested window, plus the
existing Adventure and boss checkpoints. Review the rendered images and actual
Android controls before declaring the gate passed. The v12 APK remains the
prior build; testing the fix on a handset needs a later verified QA APK.

Render inspection of bcb76de (run 51549739925) confirmed the practice button
was visible in all map states and all automated suites passed, including 100/100
full-duration Endless runs. The immediate title-to-map capture still showed
its right panel edge beyond the viewport for a frame: the title font was
shrunk by the presentation process after the map heading changed. Set the
heading size synchronously before changing text, and assert menu bounds on the
Adventure capture's first rendered frame. Review the next exact CI result.

## Interruption regression (25 December)

A synthesized Godot 4.4.1 application-focus-out notification previously left
Adventure running while the app lacked focus. The existing window-focus-out
and application-suspend paths did pause it. Handle all three loss signals,
keep Pause on return, and discard the pre-interruption gesture. The control
suite now drives the scene through each notification path and checks frozen
simulation, duplicate loss events, explicit Resume, and new gesture handling.
Local controls: the original handler failed three focus-loss assertions;
the fixed handler passed all 62 checks, including 24 new interruption checks,
with zero console errors or warnings.
These checks exercise the game handler, not the actual Android lifecycle;
continue the Home/lock/notification-panel and return test on a real handset.
See [Godot 4.4 Node notifications](https://docs.godotengine.org/en/4.4/classes/class_node.html).
