# Wildhaven - Hinglish Guide

By IllLit Studio. MIT license, `LICENSE` file dekho.

Wildhaven ek open world survival template hai. Duniya mein koi insaan nahi bacha, bas tum ho. Lakdi kaato, pathar todo, aag jalao, khana-paani ka dhyan rakho aur ghoomte raho. Map khatam nahi hota, jitna chaloge utna banta jayega.

Ye README isliye hai taaki project kholte hi samajh aa jaye ki kaunsi cheez kahan hai aur kuch badalna ho toh kahan haath lagana hai.

---

## Project kaise kholein

1. Godot 4.7 (ya naya) install karo. Phone pe Godot ka Android editor bhi chalega.
2. Zip extract karo.
3. Godot Project Manager mein **Import** dabao aur `project.godot` select karo.
4. Pehli baar kholne pe assets import honge, 1-2 minute lagta hai. Ruko.
5. **F5** dabao (ya upar Play button). Main menu aayega, wahan se **Create New World** karke khelo.

---

## Is version mein kya badla

- **Sab kuch ab nodes/scenes mein hai.** Pehle HUD, menu, player ka body, campfire, workbench, touch buttons sab code se bante the, editor mein kuch dikhta hi nahi tha. Ab har cheez `.tscn` scene mein node ki tarah padi hai. Scene kholo, node select karo, Inspector mein value badlo, ho gaya. Script sirf logic sambhalti hai.
- **Map ab band hota hai.** Pehle map/inventory/crafting khulte hi touch buttons gayab ho jaate the aur panel mein koi close button tha nahi, isliye phone pe atak jaate the. Ab har panel ke upar **X Close** button hai, aur upar wali MAP / CRAFT / BAG / JOURNAL / II buttons panel khula ho tab bhi dikhti hain. Same button dobara dabao toh band.
- **Touch controls ka alag on/off.** Main menu ki Settings mein aur game ke Pause menu mein **Touch controls** ka switch hai. Band karoge toh saare on-screen buttons hat jayenge, chalu karoge toh aa jayenge. Setting save rehti hai.
- **Joystick chhodne pe player ruk jaata hai.** Pehle kabhi-kabhi ungli hatane ke baad bhi chalta rehta tha.
- **Phone pe tap karne se apne aap attack nahi hota.** Touch mode mein attack sirf HIT button se hota hai.
- Code mein se saare `#` wale comments hata diye.
- Keyboard controls ab code mein nahi, **Project Settings > Input Map** mein hain.

---

## Controls

**Keyboard / Mouse**

| Kaam | Button |
|---|---|
| Chalna | W A S D |
| Daudna | Shift |
| Jump | Space |
| Dodge | Alt |
| Attack / ped kaatna / pathar todna | Left click |
| Block | Right click |
| Uthana, paani bharna, gaadi mein baithna/utarna, cheez rakhna | E |
| Bag (inventory) | Tab |
| Crafting | C |
| Map | M (mouse wheel se zoom) |
| Journal | J |
| First person / third person | V |
| Pause | Esc |
| Quick save | F5 |

Gaadi mein: W/S speed, A/D steering, Space brake, E se bahar.

**Touch (phone)**

- Screen ka **left hissa**: kahin bhi ungli rakho aur ghumao, joystick wahin ban jayega. Isse chalte ho.
- Screen ka **right hissa**: ungli ghisoge toh camera ghoomega.
- Neeche right mein: **HIT** (attack), **JUMP**, **USE** (uthana / gaadi / cheez rakhna), **RUN** (daba ke rakho), **BLOCK** (daba ke rakho), **CAM** (camera badlo).
- Upar beech mein: **MAP**, **CRAFT**, **BAG**, **JOURNAL**, **II** (pause).

Gaadi mein joystick se chalao, JUMP brake hai, USE se utro.

Touch controls phone pe apne aap chalu rehte hain. Computer pe test karna ho toh Settings mein switch on kar do, mouse se buttons daba sakte ho.

---

## Folder mein kya kya hai

```
scenes/
  main_menu.tscn          main menu ki saari screens (Main, World select, Create, Settings)
  world.tscn              game ki duniya: aasman, suraj, chaand, paani, baadal, Player, HUD
  player.tscn             player: camera, haath wali kulhadi, poora body, baarish, taare
  animal.tscn             janwar ka base (model species ke hisaab se badalta hai)
  vehicle.tscn            gaadi/naav ka base
  ui/hud.tscn             health bars, upar ka info text, map/bag/crafting/pause panel
  ui/touch_controls.tscn  saare touch buttons aur joystick
  structures/             workbench, campfire, cabin (jo player banata hai)
  props/starter_camp.tscn shuru mein jo crate, lakdi aur bag pada milta hai
  fx/burst.tscn           chhote particle effects (lakdi ke tukde, dhool, khoon, chhinte)
  autoload/audio.tscn     saari aawaz: background loops aur sound effects
scripts/                  har scene ka logic
shaders/                  paani, baadal, menu background aur screen ke kinaare ka andhera
assets/                   models, aawaz, licenses
```

**Autoloads** (Project Settings > Globals mein dikhenge), ye poore game mein hamesha chalte rehte hain:

- `Game` (scripts/autoload/game.gd): items, recipes, inventory, stats, settings
- `Clock` (scripts/autoload/clock.gd): din, raat, saal, mausam
- `Saves` (scripts/autoload/saves.gd): save/load
- `Audio` (scenes/autoload/audio.tscn): aawaz

---

## Kuch badalna hai? Yahan dekho

### Touch buttons ki jagah, size, rang

`scenes/ui/touch_controls.tscn` kholo.

- `Gameplay/ActionButtons` ke andar HIT, JUMP, USE, RUN, BLOCK, CAM hain. Kisi ko select karo aur 2D view mein kheench ke jagah badlo, ya Inspector mein **Layout > Transform** se size/position do.
- Button pe likha text uske andar wale `Label` node mein hai.
- Button kya karega ye uske Inspector mein **Action** field se tay hota hai. Ye values chalti hain: `attack`, `jump`, `sprint`, `block`, `interact`, `toggle_view`, `map`, `crafting`, `inventory`, `journal`, `pause`.
- Naya button chahiye? Koi bhi button node duplicate karo (Ctrl+D), jagah badlo, Action aur Label badal do. Aur kuch nahi karna.
- Rang aur gol shape: button select karo, **Theme Overrides > Styles > Panel** kholo. Wahan background ka rang, border, corner radius milega.
- Upar wali MAP/CRAFT wali line `MenuButtons` node hai, ye ek HBoxContainer hai toh buttons apne aap line mein lag jaate hain.
- Joystick: `Gameplay/Joystick`. `Base` bada gola hai, `Knob` chhota. Root node `TouchControls` select karoge toh Inspector mein **Joystick Travel** (kitna door tak khinchega), **Joystick Deadzone**, **Look Sensitivity** aur **Joystick Area** (screen ka kitna left hissa joystick ka hai) milega.

### Touch controls default mein band/chalu

`scripts/autoload/game.gd` mein `_ready()` dekho. Pehli baar game khulne pe agar phone hai toh chalu, warna band. Uske baad jo player Settings mein chunta hai wahi yaad rehta hai.

### HUD (bars, text, panels)

`scenes/ui/hud.tscn` kholo.

- Health/Hunger/Thirst/Stamina bars `Root/Stats` mein hain. Bar ka rang **Theme Overrides > Styles > Fill** mein hai.
- Upar right ka text `InfoLabel` hai.
- Map, bag, crafting, journal, pause sab ek hi `Panel` mein hain, alag-alag page ki tarah: `Panel/Layout/Pages/...Page`. Panel ka size badalna ho toh `Panel` select karke Layout se badlo.
- Close button: `Panel/Layout/Header/CloseButton`.
- Map ka zoom: `hud.gd` mein `map_zoom` (kitne meter ek pixel). Zoom In/Out buttons `MapPage/ZoomRow` mein hain.

### Main menu

`scenes/main_menu.tscn`. Har screen ek VBoxContainer hai (`MainScreen`, `WorldsScreen`, `CreateScreen`, `SettingsScreen`). Buttons ke signals editor mein hi jude hain, Node tab > Signals mein dikh jayenge.

### Player

`scenes/player.tscn` kholo.

- Camera ki height: `Head` node ki Y position (abhi 1.6).
- Haath mein kulhadi: `Head/Camera3D/Viewmodel`. Isko hilao toh screen pe haath ki jagah badal jayegi. Andar har tukda alag node hai (handle, blade, haath).
- Poora body: `Body` ke andar. Kapdon ka rang badalna hai toh mesh select karo > **Material Override** > Albedo Color.
- Torch ki roshni: `Head/Camera3D/TorchLight`.
- Baarish, taare, fireflies: `Atmosphere` ke andar.
- Speed wagairah: `Player` root node select karo, Inspector mein **Walk Speed**, **Sprint Speed**, **Gravity**, **Jump Velocity** aur **Camera Distance** (third person camera kitni door rahe) milenge.

### Din aur raat ki lambai

`scripts/autoload/clock.gd`:

- `SECONDS_PER_DAY = 240` matlab ek din-raat 4 asli minute ka.
- `SECONDS_PER_YEAR = 720` matlab ek saal 12 asli minute ka.

### Aasman, paani, roshni

`scenes/world.tscn`.

- `WorldEnvironment`: fog, glow, colour wagairah. Environment resource kholo aur values badlo.
- `Sun` aur `Moon`: roshni. Suraj ka ghoomna aur raat ka rang `world.gd` ke `_update_sky()` mein hota hai.
- `Water`: paani. Paani ka rang `shaders/water.gdshader` mein `shallow_col` aur `deep_col` hai, ya material mein Shader Parameters se bhi badal sakte ho.
- `Clouds`: baadal. `coverage` kam karoge toh baadal zyada.
- World node select karo toh Inspector mein **Autosave Seconds** (kitni der mein apne aap save) aur **Cloud Height** milega.

### Naya item ya recipe

`scripts/autoload/game.gd` mein `ITEMS` aur `RECIPES`. Example:

```
"rope": {"name": "Rope", "stack": 20},
```

aur recipe:

```
{"id": "rope", "out": 1, "cost": {"fiber": 3}, "station": ""},
```

`station` mein `""` matlab kahin bhi bana lo, `"workbench"` ya `"campfire"` matlab uske paas (6 meter) hona chahiye.

Khaane wale item mein `food`, paani wale mein `thirst`, aur bimaar karne ka chance `sick` (0 se 1). Tool ke liye `tool`, `dmg` aur `dur` (kitna chalega).

### Workbench, campfire, cabin ka look

`scenes/structures/` mein teeno ki scene hai. Har tukda (paaye, top, pathar, aag) alag node hai, collision bhi saath mein. Aag ki roshni `Campfire/FireLight` hai. Kuch naya rakhna hai toh bas node add kar do.

Purani banayi cheezein waqt ke saath dhoosar (grey) ho jaati hain, ye `world.gd` mein `_weather_structure()` karta hai.

### Starter camp (shuru ka saaman)

`scenes/props/starter_camp.tscn`. Crate, do lakdi aur bag hai. Inki position player ke saamne ke hisaab se hai (aage = -Z). Har cheez pe `ground_offset` metadata hai, matlab zameen se kitna upar rakhna hai.

### Janwar

`scripts/animals/animal.gd` mein `SPECIES` list hai: kaunsa model, kitna bada, kitni health, speed, kitni door se dekhta hai, kitna maarta hai. Naya janwar chahiye toh ek line copy karke badal do. Spawn kitne hote hain ye `scripts/world/chunk.gd` mein `_populate_wildlife()` mein hai.

### Gaadi aur naav

`scenes/vehicle.tscn` select karo, Inspector mein **Land Max Speed**, **Boat Max Speed**, **Acceleration**, **Steer Speed** milenge.

Sadak pe kaunsi gaadiyan milengi ye `scripts/world/chunk.gd` mein `CARS` list mein hai, aur naav `BOATS` mein. Model `assets/vehicles/` aur `assets/boats/` mein hain. Gaadi kitni lambi dikhe ye `scripts/vehicles/vehicle.gd` mein `TARGET_LEN` mein meter mein likha hai. Naya model daalna ho toh `.glb` folder mein daalo aur uska naam list mein likh do.

### Aawaz

`scenes/autoload/audio.tscn` kholo.

- `Beds` ke andar background loops hain (hawa, panchhi, raat ke keede, samundar, baarish, aag). Har ek ka stream wahan dikh jayega, apni file daalni ho toh wahan drag kar do.
- `Pool` mein 12 players hain jo chhoti aawazein bajate hain (kadmon ki, kulhadi ki, wagairah).
- Sound effects ki files `assets/audio/` mein hain. Same naam se nayi `.wav` daal doge toh wahi bajegi.
- Loop wali files ka loop `.import` setting mein on hai (file select karo > Import tab > Loop Mode).

### Keyboard keys badalna

**Project > Project Settings > Input Map**. Wahan har action (move_forward, jump, attack...) dikhega, jo key chahiye laga do.

### Duniya kitni door tak dikhe

Game ki Settings mein **View distance** (2 se 6 chunks). Phone pe 2-3 rakho, warna game atkega. Ek chunk 32 meter ka hai, ye `scripts/world/terrain_gen.gd` mein `CHUNK_SIZE` hai.

---

## Ek baat zameen ke baare mein

Zameen, ped, pathar, gaon aur janwar ab bhi code se bante hain (`scripts/world/chunk.gd` aur `terrain_gen.gd`). Ye jaan boojh ke hai. Map kabhi khatam nahi hota, toh usko pehle se scene mein bana ke rakhna possible hi nahi. Jaise-jaise player chalta hai, aage ke tukde bante jaate hain aur peeche wale hat jaate hain. Baaki sab jo ek baar bana ke rakha ja sakta tha, wo ab scene mein hai.

Kaunse ped/pathar kis jagah aayenge ye `chunk.gd` ke upar `TABLE` mein hai, aur kitne ghane honge ye `DENSITY` mein.

---

## Save kahan hota hai

Game `user://` folder mein save karta hai. Har duniya ka apna folder hai. 90 second mein apne aap save hota hai, Pause menu se bhi kar sakte ho, aur har 10 game-saal pe ek checkpoint bhi banta hai. Agar main save kharab ho jaye toh game pichla checkpoint utha leta hai.

---

## Abhi kya nahi bana

Caves, jharne, hospital/airport jaisi jagah, bijli, kheti, plane udana, aur janwaron ki asli animation abhi nahi hai. Janwar abhi bas OBJ model hain jo ghoomte hain.

## Assets aur license

Code, scenes, shaders, aawazein aur icon MIT license mein hain (`LICENSE`). Matlab koi bhi isse free ya paid game bana sakta hai, bas license file saath rakhni hai.

3D models Quaternius (Nature, Farm Animals) aur Kenney (Suburban, Car Kit, Watercraft) ke hain. Sab CC0 hain, yaani public domain. Poori list `THIRD_PARTY_LICENSES.md` mein hai aur original license files `assets/licenses/` mein.

Pehle wale rocks, vehicles, planes aur cyberpunk props ki license pata nahi thi, isliye unhe hata diya. Pathar ab Quaternius ke hain aur gaadiyan Kenney Car Kit ki.
