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
