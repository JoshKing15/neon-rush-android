# v0.4.2 obstacle-route fix verification

The previous generator checked whether **some** path through a multi-row pattern was reachable, but then randomly picked an open lane after each individual row. Choosing the wrong branch could leave the next row unreachable. The fix queues and consumes a complete planned safe-lane route together with the rows.

## Automated check

With Godot installed, from the repository root:

```bash
godot --headless --path . --script res://tests/test_safe_paths.gd
```

Expected output is `PASS: 100 deterministic seeds x 300 rows` and an exit code of zero. The test covers easy, medium and hard tiers, verifies that planned lanes are clear and one step apart, and rejects a two-lane jump in a single row.

## Important limitation

This test validates **existence of a planned route**, not whether an actual human or automated player can react to obstacles in time. It does not execute gameplay frames, collisions, pickups, screen rendering or persistence. The previously reported 0/100 automated-survival result is **not resolved or verified** by this check alone.

## Manual runtime and gameplay gate

1. Open `project.godot` in Godot 4.7.2 and press F5; inspect the debugger for parser/runtime errors.
2. Play 5+ minutes through the hard tier. Verify that a visible and physically navigable safe lane exists at every row, and check movement responsiveness on touch.
3. Run the existing automated-survival suite, compare its pass rate and survival durations to the old 0/100 baseline, and capture collision causes.
4. Run `docs/V04_TESTING.md` for shield, magnet, crystals, missions, shop, save migration and pause/restart regressions.
5. Do not publish an Android release until the gameplay test and real-device QA pass.

The repository was edited through GitHub; this change has **not** yet been run in Godot, since the Godot executable is unavailable in the editing environment.
