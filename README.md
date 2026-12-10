# Wildhaven - Open World Survival Template

![Wildhaven](store_assets/screenshots/01_main_menu.png)

A complete 3D open world survival game for Godot 4, made by **IllLit Studio** and released under the MIT license. Use it as a starting point for your own survival game, pull pieces out of it, or just read it to see how a game like this fits together.

The world goes on forever. You start next to a small camp with a workbench and a few supplies, and from there it's up to you: chop trees, break rocks, craft tools, cook food, boil water, build a cabin, hunt, drive an abandoned car or take a boat out to sea. Keep an eye on hunger, thirst, temperature and fatigue, because they will kill you.

It runs on PC and on phones. Touch controls are built in, and players can switch them on or off from Settings or the Pause menu.

## What's inside

- Endless procedural terrain with 8 biomes: plains, forest, swamp, desert, mountain, snow, beach and ocean, plus rivers and abandoned houses
- Health, hunger, thirst, stamina, body temperature, fatigue and sickness
- Inventory, 14 crafting recipes, tool durability and repair, a bow with arrows
- Placeable workbench, campfire and cabin. They slowly weather as the years go by
- Wild animals that wander, flee or fight back
- Cars and boats you can drive, with fuel
- Day and night, four seasons, rain, thunder, clouds, stars and fireflies
- World map with zoom, a discovery journal, autosave, checkpoints and multiple save slots
- First person and third person camera
- Keyboard and mouse, plus a full touch layout with a floating joystick

Everything you'd want to tweak lives in scenes. The HUD, menus, player body, held tool, structures, starter camp, touch buttons, particles and sound are all regular nodes you can select and edit in the Inspector. Only the terrain is generated in code, because an infinite world can't be stored in a scene.

## Requirements

Godot **4.7** or newer, standard build (no C#). Forward+ renderer. It also runs with the Mobile and Compatibility renderers if you need it on low-end phones.

## Getting started

1. Download the project, or create a new project from it in the Godot Asset Library.
2. Open `project.godot` in Godot. The first import takes a minute or two.
3. Press **F5**, click **Create New World** and play.

## Controls

| Action | Keyboard / mouse | Touch |
|---|---|---|
| Move | W A S D | Left side of the screen (floating joystick) |
| Look | Mouse | Drag on the right side |
| Run | Shift | RUN |
| Jump | Space | JUMP |
| Attack, chop, mine | Left click | HIT |
| Block | Right click | BLOCK |
| Use, pick up, enter car, place | E | USE |
| Dodge | Alt | |
| Inventory | Tab | BAG |
| Crafting | C | CRAFT |
| Map | M | MAP |
| Journal | J | JOURNAL |
| Switch camera | V | CAM |
| Pause | Esc | II |
| Quick save | F5 | |

You can rebind every key under **Project > Project Settings > Input Map**.

## Project layout

```
scenes/
  main_menu.tscn           all menu screens
  world.tscn               sky, sun, moon, water, clouds, player and HUD
  player.tscn              camera, held tool, body rig, weather particles
  animal.tscn              base animal, the model is picked per species
  vehicle.tscn             base car / boat
  ui/hud.tscn              status bars and the map, bag, crafting, journal and pause panels
  ui/touch_controls.tscn   joystick and on-screen buttons
  structures/              workbench, campfire, cabin
  props/starter_camp.tscn  the camp you start next to
  fx/burst.tscn            small particle bursts
  autoload/audio.tscn      ambient loops and sound effect players
scripts/                   game logic, one script per scene plus the autoloads
shaders/                   water, clouds, menu background, vignette
assets/                    models, sounds and their licenses
docs/GUIDE_HINGLISH.md     a longer walkthrough of every file, in Hinglish
```

Autoloads: `Game` (items, recipes, inventory, stats, settings), `Clock` (time, days, seasons), `Saves` (save and load) and `Audio`.

## Changing things

**Items and recipes.** Open `scripts/autoload/game.gd`. `ITEMS` holds every item and `RECIPES` holds every recipe. Copy a line and edit it. A recipe with `"station": "workbench"` only shows up near a workbench.

**Player speed, jump, camera.** Select the root node of `scenes/player.tscn`. Walk Speed, Sprint Speed, Gravity, Jump Velocity and Camera Distance are right there in the Inspector.

**Day length and seasons.** `SECONDS_PER_DAY` and `SECONDS_PER_YEAR` at the top of `scripts/autoload/clock.gd`.

**Animals.** The `SPECIES` table in `scripts/animals/animal.gd` sets model, size, health, speed and damage. Spawning happens in `_populate_wildlife()` in `scripts/world/chunk.gd`.

**Cars and boats.** The `CARS` and `BOATS` lists in `scripts/world/chunk.gd` choose which models spawn. Speed and handling are exported on `scenes/vehicle.tscn`.

**Trees, rocks and plants.** The `TABLE` in `scripts/world/chunk.gd` lists what grows in each biome and how often. `DENSITY` sets how packed it is.

**Terrain shape and biomes.** `scripts/world/terrain_gen.gd`. Each chunk is `CHUNK_SIZE` metres.

**Touch buttons.** Open `scenes/ui/touch_controls.tscn`. Move, resize or recolor any button. The `action` property on each button decides what it does.

**HUD and menus.** Open `scenes/ui/hud.tscn` or `scenes/main_menu.tscn` and edit it like any other UI scene. Button signals are already connected in the editor.

**Sky, water, light.** `scenes/world.tscn` holds the WorldEnvironment, Sun, Moon, Water and Clouds. The shaders are in `shaders/`.

**Sounds.** Drop a new `.wav` into `assets/audio/` with the same name, or change the streams in `scenes/autoload/audio.tscn`.

The Hinglish guide in `docs/` covers all of this in more detail.

## Saves

Worlds are saved to `user://wildhaven_saves/`, one folder per world. The game autosaves every 90 seconds, you can save from the Pause menu, and it writes a checkpoint every 10 in-game years. If the main save gets corrupted, the last checkpoint is loaded.

## Not built yet

Caves, waterfalls, electricity, farming, flying, and skeletal animation for the animals. Pull requests are welcome.

## License

Code, scenes, shaders, sounds and the icon are MIT licensed. See [LICENSE](LICENSE).

The 3D models are CC0 packs by Quaternius and Kenney. See [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md).

Made by IllLit Studio.
