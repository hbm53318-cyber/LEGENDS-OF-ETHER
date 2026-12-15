# LEGENDS OF ETHER — World Destiny

An early browser-playable 3D fantasy exploration prototype for Android/mobile and desktop browsers.

## Run it
1. Open the repository on GitHub.
2. Open `index.html` and use the preview / GitHub Pages (when enabled), or download the repository.
3. The Three.js library is currently loaded from a CDN, so an internet connection is needed.
4. Choose a destiny path or use the random destiny button, then move with the on-screen controls (or WASD / arrow keys).

## Current prototype features
- Three-dimensional fantasy scene with seven named regions.
- Third-person-follow camera and simple low-poly avatar.
- Touch movement, keyboard movement, energy crystals, and a visual Ether pulse.
- Destiny path selection: Light Guardian, Shadow Heir, Storm Wanderer, Spirit Mage.
- Random path selection and a local browser save seed.
- Minimap and proximity region labels.
- Reference art displayed on the start screen.

## Art references
The two uploaded PNG concept images are kept unchanged in the repository:
- `file_00000000c4b48210a995656cbe1e81fd.png` — hero concept reference.
- `file_00000000c5ac8210968df60ee72d3ec6.png` — world / UI concept reference.

## Important scope note
This is a prototype, not a finished commercial game. It does **not** yet include real multiplayer networking, persistent online character identity, a production-scale seamless world, vehicles, full quest/dialogue systems, or an Android APK. Destiny currently affects local prototype visuals and is saved only in the browser's local storage.

## Planned milestones
1. **Core gameplay:** character controller, camera, interaction and collision polish.
2. **World building:** region-specific terrain, landmarks, routes and quest locations.
3. **Personal destiny system:** authored branching quest state, seeded events, player-choice tracking.
4. **Multiplayer foundation:** server-authoritative player state, accounts, matchmaking and privacy/safety design.
5. **Android packaging:** performance tuning and build pipeline (Unity/Unreal or a native wrapper decision).

## Repository layout
- `index.html` — current browser prototype.
- `LEGENDS_OF_ETHER_WORLD_DESTINY_Prototype.zip` — earlier prototype archive.
- `*.png` — user-uploaded concept references.
