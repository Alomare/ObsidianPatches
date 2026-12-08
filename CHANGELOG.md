# Changelog

New, changed or removed options, one line each, brief and direct. A release's section becomes its release notes.

## 1.16.0

- Changed: Split **Expedite mission end** into **Auto-skip mission end** and **Manually skip mission end**. Choices made for the old option were not carried over. Results screens no longer go faster by default, where before **Faster** was the default; **Manually skip mission end** is on by default instead.
- New: **Auto-skip mission end**, off by default. **2 second phases** gives each results screen about two seconds, where **Faster** gave about one. **Instant** skips to the last screen, as before.
- New: **Manually skip mission end**, on by default. Pressing interact (E) or dive (Space), or the matching gamepad buttons, ends the current results screen at once.
- Changed: **One stick driving** now drives ahead with the stick pushed anywhere in the upper half and reverses with it anywhere in the lower half, as hard as it is pushed. Before, sideways pushes only turned, so accelerating or reversing while turning needed the stick pushed up or down as well.
- Changed: **One stick driving** drifted off course when Eyes of Liberty was on. Now it holds the course the stick points to.
- Changed: **Right stick edge fire** stopped sprinting on the ship, where nothing can be fired. Now it does nothing on the ship, and stays off while Eyes of Liberty steers the view.
- Changed: **Right stick stratagems** now stays off while Eyes of Liberty steers the view, since the right stick turns the view there.
- New: **Face button stratagems**, off by default. On gamepads, while the stratagem button is held, Y or Triangle enters up, A or Cross down, X or Square left and B or Circle right. Meanwhile those buttons do not dive, interact, melee or switch weapons.
- New: **Reload when empty**, off by default. **Full Empty** reloads the weapon in hand once the magazine runs out. **One Round** reloads guns that keep a round in the chamber with one round left. An interrupted reload is not tried again.

## 1.15.0

- Changed: The options now sit in five groups in Obsidian: Skips, Quality of Life, Window Fixes, Gameplay Fixes and Accessibility. The pause menu Mods page shows the same groups with Obsidian API 1.58.0 and newer, and now lists every option but **Skip intro** and **Skip login screen**, which act only at launch.
- New: **Apply to all local players**, off by default. The Accessibility options apply to every local player on a gamepad instead of player 1 alone. Bots are left out.
- New: **Left stick edge sprint**, off by default. On gamepads, pushing the left stick all the way sprints, and easing off stops the sprint.
- New: **Right stick edge fire**, off by default. On gamepads, pushing the right stick all the way holds fire, on foot and at vehicle guns. In exosuits, the Obsidian fires both autocannons, the Lumberer fires the flamethrower from 70% of a full tilt and the cannon at the edge, and the Patriot fires the minigun, plus one missile for each quick flick to the edge and back.
- New: **One stick driving**, off by default. On gamepads, the left stick alone drives the APC, HAV, Hammer and Bastion: up and down to accelerate and reverse, left and right to turn.
- New: **Right stick stratagems**, off by default. On gamepads, while the stratagem button is held, each flick of the right stick enters one arrow of the code.
- New: **Sticky laser beams**, on by default. The beams of the LAS-16 Sickle and LAS-13 Trident now start at the barrel while the shooter moves. Before, they hung in the air where the shot left. With another mod that moves these beams loaded, the fix stays off.
- New: **Single-fire Patriot missile**, off by default. In the Patriot exosuit, each press of the missile button fires one missile. Before, holding the button emptied the pod in about a second.
- Changed: **Borderless white frame fix** now stays off when another mod with a window fix of the same kind is loaded, so the two no longer change the window in turn.

## 1.14.2

- Fixed: **Borderless white frame fix** no longer makes the game wait every 60 frames, up to a whole frame with the frame rate capped (about 31 ms at 30 FPS).

## 1.14.1

- Fixed: **Expedite mission end** on Instant no longer stops with an error on the last screen after a completed mission, which switched the mod off and could close the game.

## 1.14.0

- New: **Rumbler echo fix**, on by default. A Rumbler burst no longer plays a second firing sound and flash, with no shell, about a second after the burst.
- New: **Borderless white frame fix**, on by default. In borderless fullscreen, the thin white line around the screen goes, and the picture fills the whole screen.
- Changed: **Widescreen fixes** puts the objective list halfway between the game's place and the right edge, so long objectives are no longer cut off.

## 1.13.0

- Changed: **Skip login screen** starts off. With a gamepad connected, the first press on the title screen picks the player 1 controls; with keyboard and mouse alone, the login still needs no press.
- Changed: **Skip war briefs** also hides the war briefs on the ship: the title of an event that ended (such as ENEMY HOMEWORLD LIBERATED), the ship announcement of each war event, and the notice that the front has left the sector of an operation in progress.

## 1.12.1

- Changed: Expedite mission end on Instant no longer crashes the game at the end of a mission that completes a planet.

## 1.12.0

- New: the name, description and options in Russian.

## 1.11.1

- Changed: **Skip war briefs** also hides the briefs the open galaxy map plays when the war moves, such as a sector changing hands or a defend event ending. The end of a war still plays, at login too.
- Changed: **Weapon recoil animation fix** works after any weapon change, for every Helldiver in the session. A heavy support weapon, a revolver or plasma pistol shot, or a switch while aiming used to leave the next weapon with the recoil of another weapon, or none.

## 1.11.0

- Removed: **Dynamic input switch**. Keyboard, mouse and gamepad together clashed in menus such as the galaxy map.

## 1.10.1

- Changed: with **Dynamic input switch** on, logging in reaches the ship again. The join a gamepad's press asks for waited for the hold, and so did the request that adds the first player when a session starts, which left the ship without a Helldiver and returned to the main menu. Only the press waits now.

## 1.10.0

- Changed: **Widescreen fixes** also puts the mission's objective list in the top right corner of the screen and dialogue boxes (the ship's characters, briefings) at the left edge, instead of inside the 16:9 middle.
- Changed: **Widescreen fixes** also moves the galaxy map's planet panel, the planet's reward and mission panels to the screen's edges, and stretches the galaxy map's scanline overlay across the whole screen.

## 1.9.1

- Changed: going online works again. 1.9.0 sent some of the game's network messages with one value too many, which ended the session after login and returned to the main menu, with Dynamic input switch on or off.

## 1.9.0

- New: **Dynamic input switch**, off by default. With a keyboard and a gamepad connected, both control the first Helldiver and the button prompts follow the last one used; the gamepad joins as a second Helldiver only when its join button is held for 1.5 seconds, and the prompt reads HOLD instead of PRESS.

## 1.8.2

- Changed: a new image beside the mod in Obsidian's mod list.

## 1.8.1

- Changed: Sprint pose fix now frees the upper body when a sprint starts straight from standing, which is how a sprint starts after getting up from a dive, and after firing or a weapon switch too.

## 1.8.0

- Changed: Weapon recoil after stratagems is now Weapon recoil animation fix, and also brings the recoil animation back after picking up a weapon from the ground.
- Changed: Sprint pose after a dive is now Sprint pose fix.
- Changed: Widescreen fixes and Expedite mission end come first in the option list.

## 1.7.0

- Changed: the mod is now Obsidian Patches, in Obsidian and in the pause menu, where the page title reads the name in full.
- New: Weapon recoil after stratagems brings back the recoil animation of the weapon in hand when a stratagem throw leaves it out. On by default.
- New: Sprint pose after a dive keeps the running pose normal when sprinting right after getting up from a dive. On by default.
- Changed: the French, Spanish and Portuguese pause menu rows show accented letters correctly.

## 1.6.0

- Changed: Skip intro, Skip login screen and Skip planet scanning start on, and Expedite mission end starts at Faster.
- New: the mod's image, shown beside it in Obsidian's mod list.

## 1.5.1

- Changed: the option texts in every language say what the English says.
