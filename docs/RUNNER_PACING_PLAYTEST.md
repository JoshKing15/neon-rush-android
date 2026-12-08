# Neon Rush pacing playtest

The reference games are **endless**. Their public guides describe the mechanics,
not a representative first-run or average run duration. The timings below are
Neon Rush design hypotheses, not measured competitor outcomes.

- [Subway Surfers](https://sybo.helpshift.com/hc/en/5-subway-surfers/section/53-gameplay/) layers steering, jumping, rolling and protective boards.
  [Missions](https://sybo.helpshift.com/hc/en/5-subway-surfers/faq/143-missions/)
  provide a reason to retry beyond raising one score.
- [Talking Tom Gold Run](https://play.google.com/store/apps/details?id=com.outfit7.talkingtomgoldrun&hl=en_ZA)
  mixes gold collection, visibly different worlds, unlocks, and time trials.
- [Temple Run 2](https://play.google.com/store/apps/details?id=com.imangi.templerun2)
  changes the feel of one run with segments such as mine carts and zip lines.

## What Neon Rush should take from them

Keep Neon Rush's three-lane controls and original art. Change the decisions and
rhythm within a run, then leave a clear reason to try again. Don't make the
same obstacle sequence longer or make dodges harder to see.

| Mode | Target to test, not a commitment |
| --- | --- |
| Adventure levels 1–4 | Roughly 15–25 seconds on a successful run; teach each idea quickly. |
| Adventure levels 5–9 | Roughly 35–45 seconds on a successful run; three distinct sequences, a low-pressure beat before the tougher finale, higher crystal targets and fair warning. |
| Boss | Consider 45–60 seconds only if testers want a longer fight; keep three readable phases and clear armor feedback. Not changed in this pass. |
| Endless | No time cap. Try for a 45–90 second median across new players' first few unassisted runs, with room for skilled players to reach 2–4 minutes or longer. Introduce a new pattern or optional scoring choice about every 20–30 seconds, not just a speed bump. Not changed in this pass. |

After the Adventure pass, try one original Endless event first: a clearly
signposted alternate line through a Prism Gate. One route is safer, and a more
demanding route offers a score bonus without being required. Reuse the existing
near-miss, crystal and retry mechanics before considering new controls, forced
ads or more worlds. Keep the first varied beat reachable without a purchase.

## How to tell whether it worked

- Compare old and new builds with the same consenting testers and input
  method. Alternate which version people see first. Use one easy level,
  one late level, and three Endless attempts without ads or revives.
- Start the timer when control begins, stop at a crash or clear. Record mode,
  input/device, attempt time, where they crashed and whether they replayed
  without being asked. Ask what they wanted to try next and whether they could
  see what caused each crash. Let them stop.
- Aim for at least three of five first-time testers to choose another run
  without prompting, and watch for repeated reports of unfair hits or boredom.
  Five people are a directional check, not proof of retention.
- Automation can verify that a boost-free route and three-star targets remain
  reachable. Only this human comparison tells us whether the pacing is fun.

## Prism Gates test build

In offline Preview 11, play Endless. Around the 18-second mark, the first
Prism Gate sequence appears. Line up with four numbered blue rings in order
for **+800 score**, or stay in the middle of this marked sequence to skip.
The next Gate starts roughly 26 seconds later and mirrors the route. A gate
does not grant gems, mission progress or a revive. The next event waits
until queued obstacles finish spawning, so the wall-clock interval can vary
with frame rate and with pauses.

Try two runs without a revive: chase the rings on one and ignore them on
another. Ask first whether the player knew the gate was optional; then
compare which approach made them want another run. A clear path and a
correct score total are necessary, but do not prove the mode is enjoyable.

Automated engine check: `python3 tools/run_autoplay.py --suite gates`.
It exercises both directions and the optional middle route, records a
completed Gate on the results screen, and checks Retry and continue behavior.
