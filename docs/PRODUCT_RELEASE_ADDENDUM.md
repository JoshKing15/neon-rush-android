# Neon Rush — product and launch addendum (24 December 2026)

Joshua requested incorporation of the Claude mobile-game plan alongside the
[approved roadmap](ROADMAP.md). This is an additive execution plan, not a
change to the World Adventure scope, release order, or approval gates.
Naruto owns development and milestone validation. Use Astra for independent
review when available, with the exact commit, test evidence, and open issues
recorded in the branch handoff. No merge, purchase, external tester outreach,
production ad activation, store upload, or publication without Joshua's approval.

## Product direction

Finish Neon Rush on Godot rather than starting a second game or switching
engines. Android first; evaluate an iPhone port only after Android stability
and player retention justify the additional effort. Retain the existing 4.4.1
QA baseline and version-specific export workflows; evaluate an engine or ads
plugin change in an isolated branch only against a documented need.

| Idea from Claude | Neon Rush decision | Evidence / next test |
| --- | --- | --- |
| One-thumb controls, easy opening | Keep tap and optional swipe; teach through First Light rather than a blocking tutorial | Five unfamiliar players, no instructions; record time to understand, first failure and retry |
| Ramp difficulty after the opening | Preserve authored stage pacing and Endless ramp; tune only from measured readability and failure data | Compare player attempts, duration and avoidable vs confusing hazards with existing delayed-input QA |
| Near-miss combo and feedback | Already implemented; improve clarity if players miss the feedback, don't duplicate the mechanic | Confirm points, cap, cue, collision and performance on a phone |
| Fast restart | Direct Retry / Replay already exists; target under one second from tap to controllable game, including offline | Measure cold and warm retry on real devices, no blocking ad load |
| Coins, skins and trails | Keep crystal wallet, unlockable skins and optional Crystal Street trail; future trails cosmetic | Check saved purchases, no loss or duplicate reward after relaunch |
| Daily challenge | Add a separately seeded challenge at v0.7; preserve daily missions and avoid an online dependency | Same seed/day, deterministic route, no forced streaks or pay-to-win |
| More worlds/bosses | Continue Cyber Highway then Digital Jungle, one at a time after World 1 passes | Each world must pass reachability, delayed controls, rendering, progression and save regressions |
| Optional rewarded continue | Existing debug-only provider, keep one in Endless, hide when unavailable | Only verified completion awards continue; test dismissal, stale callback, no internet, consent and one-per-run |
| Double coins, interstitials, remove ads | Later experiments, not automatic changes; test only at natural breaks and compare retention | No ads during a run; no interstitial in first three runs or first five minutes; at least 120 s between and at most every third eligible completion; no real IDs without approval |
| Score sharing and short clips | Later accessibility-friendly, optional score sharing and owned gameplay footage; no automatic posting | No private identifiers, no misleading marketing, Joshua approves public distribution |

## Release gates

1. **v0.5 World 1:** exact branch commit, deterministic and 100-game stress QA,
   ten stages and Prism Warden, v0.4-format profile relaunch, narrow-screen
   visual inspection, real Android tap/swipe/audio/retry/pause/resume, and at
   least five first-time players. Record anonymous results; fix severe issues.
2. **v0.6 expansion:** two additional worlds and bosses in sequence, consistent
   save compatibility and fairness checks. Long-term 100 levels remain a vision,
   not a promised v1.0 delivery count.
3. **v0.7 retention:** bounded, opt-in anonymous/local event groundwork (level
   attempts/clear, retry duration, hazard, session summary), achievements/XP and
   seeded challenges. Don't collect personal data or activate external analytics
   without permission and privacy review. Evaluate first-session repeats, D1/D7
   return and crashes as real data, not arbitrary success claims.
4. **v0.8 Android:** profile low-end hardware and battery/loading, verify
   orientation, aspect ratio, lifecycle and accessibility; build signed test
   artifacts only with authorized keys. The existing unsigned package and
   offline preview are not a verified store release.
5. **v0.9 beta and monetization:** test ads only, privacy/consent and offline
   behavior, compliance checklist, app-ads.txt/privacy policy drafts, store
   listing and tester instructions. Recheck official Google Play and AdMob docs
   for current target API, page-size, testing, consent, account and payout rules.
   Prepare materials without opening paid accounts or publishing a site. Do not
   replace the existing tested ads bridge with another plugin solely on a suggestion.
6. **v1.0 release readiness:** verified device results, beta feedback, zero known
   critical regressions, signed release review, policy and owner approval for
   merge, production ads and publication. iOS planning follows Android evidence;
   verify current Apple requirements and cost before any purchase.

## Revenue and testing

Treat Claude's ad-rate examples and retention percentages as hypotheses, not
verified forecasts or promises. Revenue depends on actual daily active players,
fill rate, voluntarily completed impressions, geography and observed eCPM.
Track anonymous aggregate metrics from an approved pilot before making a
commercial projection. Never test live advertisements by clicking our own ads.
Keep development tools free or already available until a measured blocker
justifies a paid option and Joshua explicitly approves it.
