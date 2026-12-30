# Clockwork Escape 2D — Architecture and handoff

Updated 30 December 2026 · Godot 4.7 · Tested with 4.7.1 on Windows

Start with [Gameplan.md](Gameplan.md) for the open checklist. **The next priority is a fresh campaign playthrough**, especially entering level 40 with exactly 77 gears and returning for 100% after finishing with 80. Check the [verification record](#verification-record) before treating a risk as a confirmed bug.

This directory, beside [project.godot](project.godot), is the live Godot project. Use the level numbers shown to players. [Progress.txt](Progress.txt) and [fsm.md](fsm.md) are historical notes. The screen state machine is already in use.

## How the game runs

[game.tscn](scenes/game/game.tscn) starts the game. The root node is `Game`, with the `World` class in [game.gd](scenes/game/game.gd). It exposes the active camera and delegates screen changes to [StateMachine.gd](scenes/game/FSM/StateMachine.gd).

```text
StartMenu
├── SettingsMenu  →  Controls or Credits
└── SlotsMenu     →  Replay Story
    └── LevelPickMenu  ⇄  Level
```

- **Screens.** The children of `Game/FSM/StateMachine` extend [WorldViewState](scenes/game/FSM/WorldViewState.gd). Each owns `enter()` and `exit()` and emits `request_change`. Menus and playable rooms load under `Game/Scene`. Level Select attaches directly to `Game`.
- **Room loading.** [level_pick_state.gd](scenes/game/FSM/level_pick_state.gd) passes the scene path and player-facing ID to `GameSession.set_level_request()`. [level_state.gd](scenes/game/FSM/level_state.gd) loads the room, assigns `level_id` before adding it to the tree, tracks play time and disconnects signals on exit.
- **Cross-scene events.** [EventBus.gd](scenes/managers/EventBus.gd) carries `exit_animation_finished`, `key_collected` and level navigation events. The ordinary exit calls `Level._finish_level()`. Death triggers `level_restart_requested` automatically. Pause offers **Resume and Quit only**. Gameplay pauses on focus loss. The finale can return to the map or Start Menu.
- **Player.** [character.gd](scenes/character_custom_data_layer/character.gd) has a separate [CompFsmNode](core/general/comp_fsm_node.gd). Its [states](scenes/character_custom_data_layer/fsm) use `Enter(player)`, `Update`, `Physics_Update` and `Exit`. Running off a platform enters Fall with a brief jump grace period. Reuse the [hitbox](core/comp_2d_hitbox.gd) and [hurtbox](core/comp_2d_hurtbox.gd) components for hazards.
- **Gear walls.** [WallState](scenes/character_custom_data_layer/fsm/wall_state.gd) follows the corner until the player reaches flat ground. In level 5, hold D as you climb with W. Crossing onto the second tile should keep running speed without a new key press or a landing cue. On horizontal surfaces, a new direction reverses the roll and keeps the teeth aligned. Vertical climbs keep their direction. A held Up input can start a climb at the base. After release, another grip requires leaving the sensor or pressing a direction along the surface again. Each new climb restores one wall jump. Check the reverse direction in level 32 and both directions around the T2 loop.
- **Jump and dash timing.** [Fall](scenes/character_custom_data_layer/fsm/state_fall.gd) restores ground moves on touchdown before handling Jump or Dash. An available air jump takes priority over buffering. Otherwise, a tap up to 100 ms before landing can trigger one jump, even if released. [Run](scenes/character_custom_data_layer/fsm/state_move.gd) and [Idle](scenes/character_custom_data_layer/fsm/state_idle.gd) accept Dash on the frame support disappears.
- **Player death.** [gear_break.gd](scenes/character_custom_data_layer/gear_break.gd) splits the current 64 × 64 wheel in its impact pose and keeps its material for the gold reward. Its `finished` signal triggers one respawn after 0.48 seconds. The old `broken_dark` frames are unused. Check both spike hits and overlapping damage when changing this effect.

[project.godot](project.godot) declares the autoloads. `GameSaveManager` owns persistence, `GameSession` holds the current request and device state, and `CutSceneManager` coordinates the camera and gameplay freeze. `AudioManager`, `SettingManager`, `VisualsManager` and `FadeScreen` handle sound, preferences and presentation. `Debug` defaults to off.

## Campaign and tutorial design

[levels.cfg](levels.cfg) defines the order of the 40 inherited [rooms](scenes/levels/scenes). `level_id` starts at 1. `GameSaveManager.all_level_paths` starts at index 0. The `_j` and `_d` suffixes indicate Double Jump and Dash requirements. Order the pickup rooms before any other rooms that require the ability.

| Level | Scene or range | Design to preserve |
| --- | --- | --- |
| 1 | `level_t1.tscn` | Skippable intro. Movement after landing, then jump, wall jump, breakable platforms and a running jump over spikes. |
| 2 | `level_t2.tscn` | Gear walls, spikes, corners and wall jumps. Keep the third gear by the right wall above the spikes. |
| 3–20 | Basic movement | Level 4 is `level_13.tscn` and introduces wheel switches. Level 15 is `level_1.tscn`. Preserve Ana’s far-left `SpawnMarker` at `(224, 736)`. |
| 21–23 | `level_16_j.tscn` starts this group | Learn Double Jump in 21. Press Space / A again in midair. |
| 24–39 | `level_31_d_j.tscn` starts this group | Learn Dash in 24 with Shift / X. Both abilities remain available. |
| 40 | `level_40_d_j.tscn` | Both abilities, three gears, winding key and the open shaft on the far right. |

[Tutorial scripts](scenes/game/tutorials) teach mechanics. Keep the [dotted arrows](scenes/game/tutorial_arrow/tutorial_arrow.gd) curved for jumps and avoid marking routine routes. Power pickups use a particle burst and a device-aware prompt that waits for a new press. Keep the pickup free of rings and overhead labels. [level_base.gd](scenes/levels/level_base.gd) blocks the lesson exit until the pickup is claimed.

New rooms inherit [level_base.tscn](scenes/levels/level_base.tscn) and contain three gears. When reordering, update `[gear_save_ids]` in `levels.cfg` to keep each room’s original save key. Keep the order of gear nodes within each scene stable. Check `ABILITY_ROOMS` when moving lessons. Changing the room count also affects the level picker, save constants and clock face.

## Saves and completion

[GameSaveManager.gd](scenes/managers/GameSaveManager.gd) reads `progress_slot_1.cfg` through `progress_slot_3.cfg`. Run automated save tests in a separate project copy with isolated preferences. Preserve the creator’s saves.

| Run mode | Behavior |
| --- | --- |
| F5 from project | Campaign saves stay in `res://` for debugging. |
| F6 on a room | Practice with temporary abilities inferred from lesson order. Level 40 starts with 80 gears for testing. Use campaign mode to test the entry lock. |
| Export | Slots use `user://`. [SettingManager.gd](scenes/managers/SettingManager.gd) uses `user://settings.cfg` with a legacy project fallback. |

- A slot records finished levels in `max_level`. Each room uses a three-bit `collected_mask`. Old `collected_per_level` counts map to the first N bits. The total is the sum of unique bits across all rooms.
- `Level.run_mask` belongs to one attempt. On a successful exit, `commit_level_collectables()` merges it with the saved mask using bitwise OR. Dying or quitting discards the new gears. Ability unlocks and seen-story flags persist separately.
- [Level Select](scenes/game/level_pick/level_pick.gd) shows repair out of **80** and collection out of **120**. [Save cards](scenes/game/slots_menu/stats.gd) weight levels at 60% and gears at 40%. Finishing 40 rooms with 80 gears gives **86.7%**. The `clock_wound` flag controls **Clock Restored** independently of that percentage.

## Story triggers

1. **Opening.** [CutSceneManager.gd](scenes/managers/CutSceneManager.gd) plays [opening.gd](scenes/game/intro/opening.gd) over the first room before spawning the player. Skipping and watching both lead to the movement lesson.
2. **40 and 80 unique gears.** [Level](scenes/levels/level_base.gd) queues the threshold at pickup and waits for a live, grounded player. The first and second repair scenes set `first_gear_repair` and `second_gear_repair` after playback. Death before landing drops the queue. A seen repair stays seen even if the player later loses the unsaved gears. The clock hands remain still through both repairs.
3. **Entry to 40.** Finish level 39. `gears_needed_to_enter_final()` checks whether saved gears plus unclaimed gears in 40 can reach 80. With all three available, 76 is locked and 77 can enter. Selecting a locked final room explains the shortfall.
4. **Key and climb.** [key.gd](scenes/game/end_scene/key.gd) signals [last_exit.gd](scenes/interactables/exit/last_exit.gd). The ceiling opens when the player has the key and at least 80 gears, once any pending repair has finished. While short, the hint counts the remaining gears. Once ready, a fading line and rising gold sparks point up the far-right wall without pausing. Keep the upper-right opening free of a visible door.
5. **Winding.** [end_scene.gd](scenes/game/end_scene/end_scene.gd) waits for the player to turn the key. Its `wound` signal calls `Level.on_clock_wound()`, the successful exit for 40. This commits the gears and sets `clock_wound`. [clock_face.gd](scenes/game/end_scene/clock_face.gd) syncs the hands to local system time and ticks once per second.
6. **120 gears.** `golden_gear` unlocks Master of Clockwork, the gold badge, player skin and trail. This can happen when winding with 120 or on a later successful exit after the clock is restored. Keep both rewards visible.

## Menus, art and sound

- **Menu input.** Use `ui_cancel` for Escape, B and Back. Let the active popup handle it first. Gameplay pause has its own action. In Settings, Up and Down reach the mute buttons and brightness reset. Left and Right adjust the focused slider. [Level Select](scenes/game/level_pick/level_pick.gd) steps once per stick tilt and repeats after a 0.42 s hold, then every 0.16 s.
- [menu_panel.gd](scenes/game/menu_panel.gd) serves Controls, Credits and Replay Story. [story_view.gd](scenes/game/story_view.gd) plays five unlockable scenes in a separate viewport. Replay must leave campaign progress untouched.
- The creator is **Ana Pavlovic**. In [settings_menu.tscn](scenes/game/settings_menu/settings_menu.tscn), select `Settings → Inspector → Credits → Studio Name`. The empty field hides the studio row. No studio name has been chosen.
- Rectangular actions share [enamel_button.tscn](scenes/ui/standard_button/enamel_button.tscn), including buttons created by code. Set the label and size on each instance. [enamel_plate.gd](scenes/ui/standard_button/enamel_plate.gd) draws the dark enamel and illuminated diamonds at both ends and also styles the save-card headers. Level Select arrows and tutorial backplates have their own artwork.
- Keep the warm brass palette, Bangers lettering, bolt details on wheels and gates, clean key silhouette and uncluttered level picker. Check the 1280 × 830 viewport at other sizes.
- [AudioManager.gd](scenes/managers/AudioManager.gd) plays Quiet Hours and adds a soft filtered layer for restored saves. The separate music take could not be generated. The game uses the existing recording for both mixes. [level_audio.gd](scenes/levels/level_audio.gd) owns room ambience. Keep jump takeoff quiet and retain the landing, wheel, gate, break and death cues. Fresh SFX volume defaults to 50%.
- Follow [project conventions](.github/copilot-instructions.md). Prefer typed GDScript, exported settings, cached node references and signals between independent scenes. Use the [object pool](core/comp_object_pool.gd) for repeated spawns where useful.

## Verification record

These results come from isolated Godot runs with sample saves and simulated inputs. The temporary test scripts were removed.

| Checked | Evidence and limits |
| --- | --- |
| Room openings | Five short trials in each room found safe starts and three gears per room. These trials did not verify every route. |
| Playable routes | Cleared 21–24 with three gears each, plus 32 and 40. The final climb and winding succeeded with 79 and 81 saved gears at entry. The complete route starting with 77 gears still needs testing. |
| Difficulty | Climbs worked in 3 and 10. Three of twelve scripted approaches cleared the opening drop in 9. Observe a human player before deciding whether to change those rooms. |
| Menus and story | Checked credit layouts, badges, hint timing, focus pause, replay of all five scenes and unchanged test save data. A physical controller and additional display sizes still need testing. |
| Windows | A test PCK loaded 40 rooms with editor saves excluded. That pack predates the new level 40 hint. A standalone EXE remains untested. Only 4.6 templates were installed at the last check. Rebuild from current sources with matching templates and [export_presets.cfg](export_presets.cfg). |

Record new findings and retests in [Gameplan.md](Gameplan.md). Update this guide when the underlying rules or implementation change.
