# LEGENDS OF ETHER — Seven Realms

An original fantasy open-world project. The current project has a Godot 4.8 starter build and a separate browser prototype.

## Godot project (root)
- `project.godot`: Godot 4.8 project configuration.
- `scenes/main.tscn`: main scene, environment, player capsule and third-person spring-arm camera.
- `scripts/main.gd`: destiny choice, HUD, map, quests, saving and player interaction.
- `scripts/player.gd`: custom procedural hero, walk/run/jump motion, camera look, ether pulse and drivable runic carriage.
- `scripts/world.gd`: seven regions, bridges, biome landmarks, a city district, market stalls, fountain, lanterns, gardens, NPCs, ambient carriage traffic and collectibles.
- `scripts/npc.gd`: named city residents with simple wandering and idle/walk animation.
- `scripts/traffic.gd`: autonomous rune carriages following the city ring road.
- `assets/regions/*.glb`: separate starter landmark models.

## Controls
- Arrow keys / WASD: move.
- Shift: run.
- Space / Enter: jump.
- Touch buttons: movement, jump, magic, mount, interaction and world map.
- Drag on the right side of the screen: rotate third-person camera.
- Runic carriage: faster travel.

## Open in Godot
Use Godot Engine 4.8 stable. Import the repository root folder (the one containing `project.godot`) through Project Manager. The included workflow validates import and starts the project headlessly on GitHub Actions.

Download Godot 4.8: https://godotengine.org/download/archive/4.8-stable/

## Scope and quality notes
This is a much larger prototype blockout, not a finished AAA release. The hero and NPCs are procedural placeholder meshes with simple limb animation; final quality still needs professionally authored/rigged models, motion capture or polished animations, PBR textures, terrain sculpting, sound, profiling on real Android devices, and extensive QA. Networked multiplayer and server-persisted destiny are not implemented yet.
