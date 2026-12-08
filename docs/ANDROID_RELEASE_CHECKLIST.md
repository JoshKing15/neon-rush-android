# Android release candidate checks

Keep these outputs separate:

| Output | Use |
| --- | --- |
| Android Preview APK | Installable debug playtest of World 1 and Endless, no ads or network permission. |
| Android Test Ads APK | Separate debug app and saves, Google demo ads only. Follow [ADMOB_SETUP.md](ADMOB_SETUP.md). |
| Android Offline Bundle | Local unsigned Android 16 candidate to validate Play packaging. Not installable or upload-ready as built. No test features, ads SDK, or internet permission. |

## Rebuild the offline candidate locally

Use Python 3, JDK 17, official Godot 4.7.2 stable and matching export
templates, Android SDK Platform 36 with Build Tools 36.1.0, and bundletool.
Configure the SDK and JDK in Godot's Android editor export settings before
building. The script uses AGP 8.13.2 and verifies Gradle 8.13's distribution
checksum. It never replaces the normal preview preset or decides your Play
package identity. Do not use a patched or unofficial Android template.

```sh
python3 tools/build_android_offline_bundle.py \
  --godot /absolute/path/to/Godot \
  --android-template /absolute/path/to/android_source.zip \
  --bundletool /absolute/path/to/bundletool.jar \
  --package com.joshking15.neonrush \
  --stage /absolute/path/to/new/stage \
  --output /absolute/path/to/new/Neon-Rush-offline-unsigned.aab
```

The package above is a local choice, not proof of a Play registration. Add
`--stage-only` to inspect a fresh staging copy without exporting. If an
official Gradle 8.13 binary ZIP is already available, pass it with
`--local-gradle`; the same upstream checksum still applies. Output paths
must be new. The script validates the bundle, SDK target, unsigned status,
native packaging flag and offline manifest. This does not replace ELF
segment and generated split APK checks or device QA.

## Short device test: offline game

On an Android 16 handset, run an authorized installable test of the intended
version. Repeat a short session on an older/decently low-powered handset.
Record model, Android version, build, navigation mode and expected/actual
behavior. A reproducible failure matters more than an overall rating.

1. Fresh launch, then start First Light without coaching. Check tap response,
   optional swipe, first crystal cue and Pause in both gesture and
   three-button navigation. Check the top HUD around the cutout and the bottom
   Retry button in both modes.
2. Crash and Retry. Home or lock the screen mid-run and return. Verify the
   game does not silently lose the run or advance while you cannot act.
3. Retry Crystal Street once and check stars/results with and without the
   optional route. In the normal preview boss practice, ask what changed
   after each Warden wave. Boss practice is not in the offline bundle.
4. Kill and relaunch the app to check progress persists. In airplane mode,
   offline gameplay and Retry must still work.

## Short device test: separate demo-ad app

Install alongside the normal preview, launch online, and go to
**Settings / Audio & Touch → Enable / Retry Test Ads**. Once loaded, crash
in **Endless**. On one run close the demo ad before the reward, and on a new
run finish it. Expect no revive when skipped and exactly one when completed.
Test normal Retry while offline or while the demo is unavailable. Check
Adventure never offers an ad. A dismissal or failed request is not consent
failure unless UMP indicates it.

Before any Play submission, confirm package identity, authorized signing,
account and test-track requirements, final listing, privacy and Data safety
disclosures for the exact intended build, and real-device results. Nothing
in this checklist authorizes publishing or adding production ads.

References: [Play target SDK](https://support.google.com/googleplay/android-developer/answer/11926878),
[AGP requirements](https://developer.android.com/build/releases/about-agp),
[16 KB native validation](https://developer.android.com/guide/practices/page-sizes),
[Android 16 changes](https://developer.android.com/about/versions/16/behavior-changes-16).
