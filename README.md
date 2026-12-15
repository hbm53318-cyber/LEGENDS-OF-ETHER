# LEGENDS OF ETHER — Seven Realms

An original fantasy open-world project. The current project has a Godot 4.8 starter build and a separate browser prototype.

## Godot project (root)
- `project.godot`: Godot 4.8 project configuration.
- `scenes/main.tscn`: main scene, environment, player capsule and third-person spring-arm camera.
- `scripts/main.gd`: destiny choice, HUD, map, quests, saving and player interaction.
- `scripts/player.gd`: loads the detailed `assets/ether_hero.glb` character (with a procedural fallback), animates the limbs, and supports walk/run/jump, camera look, ether pulse and the runic carriage.
- `scripts/world.gd`: seven regions, bridges, biome landmarks, a city district, market stalls, fountain, lanterns, gardens, NPCs, ambient carriage traffic and collectibles.
- `assets/ether_world.glb`: detailed seven-realm world model, enabled in the main scene alongside the playable collision and interaction systems.
- Browser version: loads the same hero and world GLB assets with Three.js; keeps procedural fallbacks if either asset cannot load.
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
This is an evolving stylized 3D prototype, not a finished AAA release. The playable hero now uses the rigged GLB at `assets/ether_hero.glb` (26 joints and six embedded clips); the approved character reference is `assets/concept_hero.png`. The seven-realm world uses its GLB model. NPCs and some city details remain procedural. Further work is still needed on fully rigged character animation, high-resolution PBR materials, terrain and architecture polish, sound, mobile performance profiling on real Android devices, and extensive QA. Networked multiplayer and server-persisted destiny are not implemented yet.
