# Store listing (copy and paste)

This folder is not part of the game. Godot skips it because of the `.gdignore` file, and it's left out of GitHub's zip downloads by `.gitattributes`. It only holds what you need for the store page.

## Basic info

| Field | Value |
|---|---|
| Asset name | Wildhaven - Open World Survival Template |
| Author / publisher | IllLit Studio |
| Type | Project / Template |
| Category | Templates (3D) |
| Godot version | 4.7 |
| Version | 1.0.0 |
| License | MIT |
| Repository | https://github.com/YOUR-USERNAME/wildhaven-survival-template |
| Issues | https://github.com/YOUR-USERNAME/wildhaven-survival-template/issues |
| Icon URL | https://raw.githubusercontent.com/YOUR-USERNAME/wildhaven-survival-template/main/store_assets/icon_256.png |

Tags: survival, open world, procedural, crafting, template, 3d, mobile, touch, first person, third person

## Short description (one line)

Infinite 3D survival game template with crafting, building, animals, vehicles, weather and touch controls.

## Full description

Wildhaven is a complete open world survival game you can build on. The world never ends: 8 biomes, rivers, abandoned houses, animals, cars and boats, all generated as you walk.

What you get:
- Health, hunger, thirst, stamina, body temperature, fatigue and sickness
- Inventory, 14 crafting recipes, tool durability, cooking, a bow with arrows
- Placeable workbench, campfire and cabin
- Wild animals with simple AI, drivable cars and boats with fuel
- Day and night, seasons, rain, thunder, clouds, stars
- World map, journal, autosave, checkpoints and multiple save slots
- First and third person camera
- Keyboard and mouse plus a full touch layout, with an on/off switch in Settings and in the Pause menu

The UI, player, structures, effects, sounds and touch buttons are all plain scenes you can edit in the Inspector. No plugins and no C#, just GDScript.

Code is MIT. 3D models are CC0 packs by Quaternius and Kenney.

## Screenshots

Upload these from `store_assets/screenshots/` (1280x720):

1. `01_main_menu.png`
2. `02_gameplay.png`
3. `03_map.png`
4. `04_crafting.png`
5. `05_touch_controls.png`
6. `06_wildlife.png`

## How to publish

### Godot Asset Library (godotengine.org/asset-library)

1. Make a new public GitHub repo, for example `wildhaven-survival-template`.
2. Upload everything inside this zip's main folder to the root of the repo, so `project.godot` sits at the top level. Don't upload the `.godot/` folder; `.gitignore` already skips it.
3. Replace `YOUR-USERNAME` in the table above with your GitHub name.
4. Copy the full hash of the latest commit (the long code on the repo's commits page).
5. Log in at godotengine.org/asset-library, click **Submit Assets** and fill the form from the table above. Use the raw URL for the icon and add the screenshots as previews, also as raw GitHub URLs.
6. A moderator reviews it, usually within a few days.

### Godot Asset Store (store.godotengine.org)

1. Sign in, create the **IllLit Studio** publisher profile, and add a new asset.
2. Pick type **Project / Template** and license **MIT**.
3. Upload the zip, the icon (`icon_512.png`) and the screenshots, then paste the description above.

When you put out an update, bump the version in `CHANGELOG.md` and here, push to GitHub, and edit the listing with the new commit hash or the new zip.
