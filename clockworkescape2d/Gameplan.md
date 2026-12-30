# Clockwork Escape — Game plan

**Next session** — Play all 40 levels in order from a fresh test slot. Can a new player learn the moves and finish the story without finding every gear?

The campaign and rewards are implemented. [ARCHITECTURE.md](ARCHITECTURE.md) covers the design, code and tests already run.

## 1. Play the full campaign · High priority

- [ ] Start with **F5** or the exported game. Keep personal saves separate. Use one test slot and earn abilities normally.
- [ ] Check the intro, movement, jumping, climbing, wall jumps and the first switch in level 4. Try skipping the intro on a separate slot.
- [ ] Watch for difficulty spikes in **3** (finding the left wall), **9** (dropping past the pendulum) and **10** (switching walls). Record where players hesitate or die.
- [ ] Reach **21** with basic movement and learn Double Jump. Learn Dash in **24**. Check that each prompt shows the correct button and waits for input.
- [ ] Clear every room with the abilities available at that point. Log confusing routes, dead ends and unreachable gears. Reproduce each issue, fix it and replay the room.

## 2. Verify saves and endings · High priority

- [ ] Collect gears **40** and **80** in midair. Repairs should wait for landing, leave the hands still and return to gameplay.
- [ ] Die or quit after a repair. Unsaved gears should return on retry. Finish the room and reload to check each gear counts once.
- [ ] After level 39, test entry to level 40 with all three final gears still available.

| Saved gears | Expected result |
| --- | --- |
| 76 | Locked. Selecting the level explains the 80-gear goal and asks for one more gear to enter. |
| 77 | Open. Collect all three gears and the key, then finish the climb. |
| 78–79 | Take the key first. The hint counts missing gears. The climb opens after reaching 80 and landing. |
| 80+ | The key triggers a brief hint and rising sparks by the far-right wall. |

- [ ] Wind the clock with **80/120**. Check local time, both ending choices and **Clock Restored** at **86.7%** after reloading.
- [ ] Return for **120/120**. Check Master of Clockwork, the golden player and trail, both badges and **100%** after reloading. Also try collecting all gears before the first winding.
- [ ] Replay unlocked scenes. Confirm progress and play time stay unchanged.

## 3. Check controls and presentation · Medium priority

- [ ] Test keyboard and controller menus, prompts, Shift / X for Dash, automatic pause on focus loss, Resume and Quit. Confirm death retries automatically and there is no Restart button.
- [ ] Try small windows and fullscreen. Check text, room edges and settings after relaunch.
- [ ] Check music and effects separately, including silent takeoffs, landings, machinery and Quiet Hours after winding.

## 4. Test a Windows build · Before sharing

- [ ] Install export templates matching the tested Godot 4.7.1 editor. Use the [Windows Desktop preset](export_presets.cfg).
- [ ] Run the EXE with its PCK outside the project on a clean profile. Check first launch, settings, save and reload, all 40 rooms and the ending. Confirm editor saves are excluded.

## Optional finishing touches

- [ ] Choose a studio name and decide on a short logo splash. **AnanasDev** is a suggestion.
- [ ] Create a golden gear icon.
- [ ] Try a separate arrangement for the restored clock. Keep Quiet Hours as the main theme.
- [ ] Try subtle dust in warm light while keeping hazards and pickups readable.

## Playtest log

| Build and input | Level and gears | Steps and observed result | Fix or next test | Retest |
| --- | --- | --- | --- | --- |
| Godot 4.7.1, simulated keyboard and controller | 2, 5, 22, 26 and 11 sampled corners | Hold Up before touching the wall, release and jump, grip again and jump again. Dash at the ledge. Jump just before landing and on touchdown. | Wall jumps and ledge dashes register. Landing restores Double Jump. Vertical direction stays locked. | 190 checks passed, including loading all 40 rooms. A full playthrough is still open. |
| Godot 4.7.1, simulated keyboard and controller | Settings, Level Select, slots, story and pause | Tilt left from 40, hold to repeat, use both mute buttons and brightness reset, then cancel out of the resolution list. | One tilt selects 39. B, Back and Escape close the list without changing resolution. | 91 checks passed. Verify on a physical controller. |
