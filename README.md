# SEEN – map prototype (Godot 4.3)
Open `project.godot`, press F5. WASD, mouse, Shift run, Space jump, F light, M map, N day/night. Touch controls appear on phones.

- `scripts/terrain.gd` – map layout: plateaus, ramps, trails, named places
- `scripts/cave.gd` – cave layout: tunnels, chambers, the lair
- `scripts/seen.gd`, `models/seen.glb` – SEEN (animations: idle, stare, walk, run, scream)
- Three lives: when SEEN catches you, you wake up wounded in his cave (`caught()` in `scripts/main.gd`)
- After changing the terrain or cave layout open `tools/bake.tscn` and press F6
- `tools/models_py/make_seen.py` – sculpts, rigs and animates SEEN from scratch
- `tests/` – a bot that walks every trail, ramp and tunnel; screenshot tour; `hunt.tscn` plays the whole chase and all three lives

Story: morning search for Derek in the camp (`scripts/story.gd`), attack, waking up in the cave at night, ending after the third catch.
- `scripts/camp.gd` - cabins, bridge, cars, lookout tower, bones in the lair; all doors the hand button (E) can use
- `tools/models_py/` - scripts that make every model: `make_camp.py`, `make_car.py`, `make_tower.py`, `make_dead.py`, `make_seen.py`
- `tests/intro.tscn` with PART=intro, doors, hut, tower or end

## Prototype 3
- Goal: repair Derek's blue car in the camp (battery from our yellow car, spark plugs, fan belt, two wheels, his key), run SEEN over, jump the bridge, crash. End of chapter 1.
- `scripts/quest.gd` items, locks, car parts, radio station, siren (`tear_off()`), lockers, shotgun, levels, hints. `scripts/story.gd` `escape()` and `_wreckage()` are the ending.
- Models: `tools/models_py/make_station.py ../../models/camp`, `make_car.py`, `make_siren.py ../../models/siren_head.glb` (monster of chapter 2, clips idle / walk / howl / grab).
- `tools/make_logo.py` logo and icons, `tools/make_sounds.gd` sounds; run `tools/bake.tscn` after changing sounds, terrain or noise.
- Tests: `tests/intro.tscn` with PART=intro, tower, doors, hut, quest, drive, gun, levels, station, end; `tests/monster.tscn` pictures of Siren Head; `tests/perf.tscn` speed.

## Chapter 2 (first playable version)
- `chapter2.tscn`, `scripts/chapter2.gd` (extends main.gd): radiation, pain in the ears, being lifted to the horn. Map in `town_map.gd`, buildings in `town.gd`, Siren Head in `giant.gd`, story in `story2.gd`, items in `quest2.gd`.
- Models `tools/models_py/make_town.py ../../models/town`, `make_fallen.py ../../models/camp` (tree on our car). Film grain `shaders/grain.gdshader`. Far shadow in chapter 1 `scripts/shadow.gd`.
- Tests: `tests/town.tscn` with PART=story, hunt, look, lift; `tests/film.tscn` records videos.
- Voice of Siren Head: `sounds/siren_head/*.mp3`, used in `giant.gd` (WORDS, speak). Test PART=voice.
