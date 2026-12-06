# Neon District playtest

Open this Godot 4.4.1 project and press **F5**. Choose **Adventure / Neon District**.
Tap either side of the track by default. In **Settings / Audio & Touch**, enable
**Swipe instead of tapping** for horizontal, one-lane swipes on a touchscreen.
The choice is saved; keyboard and physical mouse controls are unchanged.
Esc or Android Back pauses a run or backs out of the current menu. Use the
Pause button to return to the level map. If you crash in Adventure, the
results name the hazard and give a short tip before **Retry Level**.
Level clears play a short rising cue
when arcade tones are on.
Levels clear when the last row passes the player. Crystals award up to three
stars and open the next level. Use Replay Level on a clear result to restart
without returning to the map, or pick a stage in Level Select. Replays
can earn a bonus for a newly earned star, not a star already recorded. Each
course also keeps a separate personal best and a **Clean Clear** badge for
finishing without taking a hit, even a shielded hit. **Play
Endless** continues to use the original random generation and high score.

| Stage | Gameplay hook |
| --- | --- |
| 1. First Light | A safe centre crystal, then follow gold through single blocks |
| 2. Crystal Street | Three optional numbered rings for +600 score; never needed for stars |
| 3. Neon Traffic | Learn to read a one-lane opening before the next row |
| 4. Shield Circuit | Optional shield pickups before tighter runs |
| 5. Moving Shadows | Orange movers slide into their clearly marked landing lane |
| 6. Laser Avenue | Magenta striped gates mark exactly which lanes will block |
| 7. Magnetic Rush | Magnets and split crystal routes mixed with both hazards |
| 8. Velocity Zone | Faster lane changes and fewer easy consecutive rows |
| 9. Prism Approach | A mixed run with a shield before the final section |
| 10. Prism Warden | Prism Beam, Mirror Drones, and Overload each shatter one armor plate after the final row passes |

## Reproduce automated checks

```sh
python3 tools/run_autoplay.py --godot /path/to/godot --suite adventure
python3 tools/run_autoplay.py --godot /path/to/godot --suite rewards
python3 tools/run_autoplay.py --godot /path/to/godot --suite controls
python3 tools/run_autoplay.py --godot /path/to/godot --suite features
python3 tools/run_autoplay.py --godot /path/to/godot --runs 100 --seconds 60
```

The Adventure check proves at least one non-boosted path through each authored
chart and drives a three-star clear in the playable scene at both 20 Hz and 60 Hz.
It also covers touch handler routing, retry, pause, unlocks, save reload and
existing Endless scores. That proves reachability, not that a first-time human
can read each pattern. For rendered checkpoints, first import assets, then run
the following on a computer with a display (or under Xvfb):

```sh
godot --path . --script res://tests/screenshots_adventure.gd -- --output=/absolute/path/to/screens
```

The rendered script stages visual states and writes local progress; give it an
isolated user-data directory to keep it apart from your own saves. The Python
test commands above already isolate their data.

## Jump straight to the boss (preview only)

On the Android Preview map, choose **Practice Prism Warden**, then **Start
Practice**. You can test all three waves immediately, even on a new save.
Practice uses the normal chart, collisions, and controls, but never adds
gems, mission progress, stars, unlocks, or records. Use ordinary Adventure
for progression. This button is not exposed in release builds.

For desktop QA, pass `-- --playtest` after a Godot command, or add
`--playtest` to the Python Adventure test command.

## On a phone

- Play **First Light** cold. Can a new player move one lane with a thumb on
  either side, read the next opening and restart without searching for controls?
  Compare tap and swipe on a real screen. Try a short swipe, a long swipe,
  vertical drags, touching Pause, and leaving and returning mid-gesture.
- In **Moving Shadows** and **Laser Avenue**, check mover landing cues and the
  difference between an active lane and a safe one at normal screen brightness.
- Try **Prism Warden**. Check that each wave reads differently, and that its
  transition cue does not cover the track.
- Check that device back/resume, sound, an interrupted session and different
  screen aspect ratios do not lose progress or hide controls.
- Compare retries and time to first clear before raising difficulty. A headless
  bot or rendered screenshot does not substitute for this check.

### Export an offline preview APK

Godot 4.4.1 remains the gameplay QA baseline. For this newer Android preview,
use **Godot 4.5.1** with its matching export templates, enable the Java and
Android SDK paths in editor settings, and import the project. Export a **debug
APK** (ARM64/ARMv7) from the **Android Preview** preset:

- Preview 9 uses Android target SDK 35 and does not request internet access.
- The APK signature and ZIP alignment were checked with Android Build Tools.
  Both bundled ARM64 native libraries have 16 KB ELF load alignment.
- Android launch, touch, audio and performance still need a handset playtest.
  Static package checks do not qualify this as a Google Play release.

From the command line:

```sh
godot --headless --path . --import
godot --headless --path . --export-debug "Android Preview" /absolute/path/Neon-Rush-Preview.apk
```

The preview has its own Android package so it does not replace an existing
production app or use that app's saved data. It has no ads and does not need the
internet. It is a handset test build, not a Play Store release: an AAB,
production package and signing, current target API, native library compatibility,
consent and actual AdMob test-device QA are separate launch gates. Install only
on a device you control, using a preview you built or obtained from a trusted source.
