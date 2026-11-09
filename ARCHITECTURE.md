# Architecture

How the code is split, who may talk to whom, and how to check a change.

## The pieces

| Script | What it is | Knows about |
|---|---|---|
| `main.gd` (`Main`) | The game: halls, building, guests, money, days, saving. Owns the state and wires the rest together. | everything below |
| `hud.gd` (`Hud`) | All the 2D UI. Gets data as plain dictionaries and arrays, sends the player's commands as **signals**. | catalog, translations; never Main's state |
| `visitor.gd` (`Visitor`) | One guest (or the inspector, or a guard walking someone out): needs, mood, walking, playing. | `Main` through a typed reference (`main: Main`) |
| `placeable.gd` (`Placeable`) | One placed object: model, seats, payout rate, dealer. | `Main.on_round` only |
| `sportsbook.gd` (`Sportsbook`) | Matches and bets: chances, odds, the day's plan, goals, payouts. **No money, guests or UI.** Signals: `match_started`, `goal_scored`, `match_finished`, `fan_due`. | nothing |
| `tournament.gd` (`Tournament`) | The weekly poker tournament: booking rules, the clock, buy-ins, the pool. **No money, guests or UI.** | nothing |
| `halls.gd` (`Halls`) | The halls as data: rectangles, themes, kinds, expansions; upgrade prices, size rules, the next plot, the floor an expansion adds, neighbours pushed aside, saving. `Main.halls` etc. are views of it. | nothing |
| `floor_plan.gd` (`FloorPlan`) | The building grid: floor cells and their halls, cells taken, standing spots, cells kept clear; the placing rules with a reason when an item can't go somewhere (shown to the player); how a carried group lands. `Main._floor` etc. are views of it. | `Catalog`, `Placeable.footprint` |
| `guest_flow.gd` (`GuestFlow`) | How often guests come, which kinds, attraction, capacity: formulas over plain numbers. | nothing |
| `guest_bodies.gd` (`GuestBodies`) | What guests look like, apart from what they do: looks merged into one mesh per wardrobe entry with detail levels, clothes colored by instance uniforms, a pool of bodies lent while a guest is in view (`MAX_BODIES`). | `Outfits`, `CreativeGuest` |
| `item_meshes.gd` (`ItemMeshes`) | Merges the still parts of an item into one mesh per material, built once per kind of item; what moves or changes (wheels, reels, characters) stays apart. | nothing |
| `security.gd` (`Security`) | Odds of catching a cheater (guards in sight, pro dealer, cameras), noticing a counter, when to ask the player about a big winner. | nothing |
| `staff_rooms.gd` (`StaffRooms`) | Staff rooms' data and layout (pure functions of the first hall's rectangle), vault piles. | `Props.VAULT_SPOTS` |
| `props.gd` (`Props`) | Builders for scenery: CCTV cameras, the video wall, plots for sale, staff doors, the vault. Take a parent node and values. | catalog paths, `GameModels` |
| `game_models.gd` (`GameModels`) | Models drawn from boxes and cylinders (roulette, dice, bar, restroom, vault door, …). | nothing |
| `city.gd` (`City`) | The street and the city around the casino, what stands on the lots across the road (the rival's casino through `RivalCasino`), the tour bus, passing cars. | `Props`, `RivalCasino` |
| `resort.gd` (`Resort`) | The lots across the road, from 4 stars: parking, restaurant, hotel. Prices, where they stand, the high rollers they draw, who stops by and when he comes back. **No money, guests or UI.** | nothing |
| `rival.gd` (`Rival`) | The rival casino across the road, from license 4 (a building site) and 5 (open): both sides' power, who crosses the road to whom, his weekly moves, the player's answers, the week's winner, the buyout. **No money, guests or UI.** | `Resort` lot row |
| `catalog.gd` (`Catalog`) | Every item: price, size, seats, game, parts. Data only. | nothing |
| `rating.gd`, `license.gd`, `day_events.gd` | Star rating and what each star brings, license goals, events of the day. Data and pure functions. | catalog |
| `rival_casino.gd` (`RivalCasino`) | The rival's casino as scenery, built like the player's: carpet, walls that drop towards the camera, games with players and dealers, the sign with his name. | `Placeable`, `CasinoSign`, `Props` |
| `casino_sign.gd` (`CasinoSign`) | The sign over the street door: neon name, the rating's stars, chasing bulbs. | `Rating.MAX_STARS`, `Props` |
| `camera_rig.gd`, `confetti.gd`, `char_util.gd` | Camera, an effect, character animation helpers. | nothing |
| `save_game.gd`, `settings.gd`, `lang.gd` | Save slots on disk, settings, language. | nothing |
| `graphics.gd` (`Graphics`) | Graphics presets of the settings page: 3D resolution, sun shadows, glow, detail. | `Settings` |
| `upgrades.gd` (`Upgrades`) | Game upgrade levels (bronze, silver, gold): prices, licenses, what each level adds. The look is `Props.upgrade_mark`. | catalog data |
| `challenges.gd` (`Challenges`) | Weekly tasks: picking them, targets, progress from the week's stats, rewards (signal `completed`), saving. | nothing |
| `marketing.gd` (`Marketing`) | Ad campaigns: price (paid a day at a time, at midnight), appeal, high rollers, the license each needs, and the ceiling of reputation (only TV and the global campaign lift it above 90). | nothing |
| `specials.gd` (`Specials`) | Rules of the top licenses' special items: the progressive jackpot's pool, the piano, the wishing fountain, the evening show. | nothing |
| `creative_guest.gd` (`CreativeGuest`) | Guests put together from Creative Characters parts (face, hair, clothes, extras by kind) playing the casino characters' animations (same skeleton); faces for wins and losses. | `Outfits`, `CharUtil` |
| `outfits.gd` (`Outfits`) | Guests' clothes: model parts recolored from palettes by guest kind, hats on or off. | nothing |
| `empire.gd` (`Empire`) | The player's casinos: the one played is the save itself, the others are kept whole inside it and earn a share of their profit weekly; switching saves and restarts the scene with the other one. | nothing |
| `game_audio.gd` (`GameAudio`) | Sounds by name (positional in the world, capped per kind), the music playlist, bus volumes kept in Settings; every button clicks. Main calls `audio.play(...)`. | Settings |
| `ui_skin.gd` (`UiSkin`) | The look of the 2D interface: palettes, fonts, frames and buttons drawn in code, icons; one `Theme` per palette. | nothing |
| `credits.gd` (`Credits`) | Text of the Credits page (licenses). | nothing |

## Rules that keep a change from breaking half the game

1. **A new mechanic is a module, not a section of `main.gd`.** Put its rules and state in its own
   `RefCounted` class (see `Sportsbook`, `Tournament`): plain values in, plain values or signals out,
   randomness from its own `rng`. `Main` keeps only the effects: money, cards, guests, scenery.
2. **The UI never reads the game.** `Main` pushes data to `Hud` (`show_hall_panel(data)`,
   `set_stats(...)`); `Hud` answers with signals that `Main` connects in `_ready`.
3. **Typed references.** `main: Main`, `Sportsbook.Match`, `Tournament.Result`: renaming or removing a
   function then fails when the game loads, not when a guest happens to call it.
4. **Data in tables.** Items in `Catalog.ITEMS`, staff rooms in `StaffRooms.ROOMS`, themes in
   `Main.THEME_STYLE`: adding one is a new entry, not new code paths. `tests/unit/test_layout.gd` checks
   that every catalog entry has what the code reads.
5. **Old saves keep loading.** `Main._load_game` reads every key with a default and falls back for
   unknown themes, hall kinds and items; anything new in a save must do the same. An object is saved
   and moved through one record (`Main._picked` / `_save_record` / `_from_record`): a new field goes
   there once. Loading starts from an empty casino, so it can't double anything.
   `tests/unit/test_save.gd` saves a full casino through JSON and checks it comes back the same.
6. **Everybody walking the floor** (guests, the inspector, guards out of their posts) comes from
   `Main._walkers()`; use it whenever the halls change.

## Crowds and big casinos

A `Visitor` is logic only: it has no model of its own. `Main._update_crowd()` decides each frame who is
in view. A guest in view borrows a body and is updated every frame; the others have no body and are
updated in big steps (`Visitor.tick()`), a share of them per frame, with the time gone by. So `tick()`
must come out the same however long its step is: timers carry over what they overran and walking goes
past as many path points as the step allows (`tests/unit/test_guest_bodies.gd`).
Objects and lights out of view are hidden when the camera moves (`_cull_out_of_view()`).
When measuring speed: lock the camera (`_cam.input_enabled = false`), or the real mouse at a screen
edge moves the view, and dismiss banners, which pause the game.

## Tests

```sh
# unit tests (fast; exit code 1 on a failure; a script error inside a test fails it too)
godot --headless --path . --script tests/run_tests.gd

# soak test: a week and a half of a full casino at high speed with random actions
# (selling things in use, moving, payout rates, decisions, dealers), a save and a load
# in the middle of a match. Prints "SOAK DONE"; any SCRIPT ERROR in the output is a bug.
godot --headless --path . --script tests/soak_test.gd
```

Unit tests live in `tests/unit/test_*.gd`, extend `TestCase` and name their methods `test_*`. They
run on the first frame, so a test may also start the real game scene (see `test_save.gd`).
Pure modules (`Sportsbook`, `Tournament`, `Halls`, `GuestFlow`, `Security`, `StaffRooms`, `Upgrades`,
`Challenges`, `Marketing`, `Rival`, catalog,
footprints, translations) are tested there; the soak test covers how `Main` puts them together.

Saves of the player are never touched by the tests (`SaveGame.enabled = false`); run them with
`XDG_DATA_HOME` pointing to a scratch folder to be extra safe.
