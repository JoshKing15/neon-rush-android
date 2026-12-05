# AdMob integration plan (no ads active)

The current game has **no advertising SDK**, no AdMob app ID, and no live or test advertising. The rewarded-continue button stays hidden until a genuine provider has a ready ad. It never displays during a run. The automated test uses a fake provider only and does not request or render any ad.

## Architecture
- Start with **rewarded ads**: one optional ad after a game over in exchange for a single continue.
- Later test **interstitial ads only between completed rounds**, frequency-capped. Never interrupt gameplay or show an interstitial immediately after another ad.
- Implement an Android adapter for `scripts/rewarded_ad_provider.gd` and register it with the game’s `rewarded_continue.set_provider(adapter)` only when the ads SDK is configured and allowed to request ads. The core starts without a provider.
- Associate the SDK callbacks with the request ID passed to `show_rewarded(request_id)`. Return one terminal `finished(request_id, earned)` per show; only report `earned = true` when the SDK reports a reward for that exact show and the full-screen ad is gone. Do not treat a dismissal, impression, or test double as an earned SDK reward. Verify the selected SDK’s callback ordering, including mediation if enabled.
- The game ignores old/duplicate callbacks and grants at most one continue per Endless run. The Adventure campaign stays ad-free in this slice.
- Do not give rewards on failed loads, ad dismissal, or an ad impression alone.

## Before connecting ads
1. Register an AdMob account, add the Android app and obtain the application ID and ad unit IDs.
2. Select a maintained **Godot 4 Android AdMob plugin** compatible with the specific Godot and Android export versions being used.
3. Configure the plugin and Android manifest using that plugin's official documentation.
4. Use **Google-provided test ad unit IDs** while testing; never self-click production ads.
5. Implement consent requirements, relevant privacy disclosures, age-appropriate settings, and Google Play data safety information.
6. Verify the Android app on a real device, including offline, no-fill, dismissed, completed, and failed rewarded-ad scenarios.
7. Replace test ad units only for the release build after policy checks.

Never commit store signing keys, API secrets or credentials.

## Definition of done
- Reward granted only after verified completion.
- A continue is permitted at most once per run.
- Losing an internet connection never blocks starting another round.
- Ads cannot cover gameplay controls.
- Tests run on an Android handset and meet applicable AdMob/Google Play policies.

## Official release references

- [Google Mobile Ads rewarded ads](https://developers.google.com/admob/android/rewarded)
- [Google test ads](https://developers.google.com/admob/android/test-ads)
- [UMP consent and privacy options](https://developers.google.com/admob/android/privacy)
- [Godot 4.4 Android export](https://docs.godotengine.org/en/4.4/tutorials/export/exporting_for_android.html)
- [Play target API requirements](https://support.google.com/googleplay/android-developer/answer/11926878)
- [16 KB Android page sizes](https://developer.android.com/guide/practices/page-sizes)
