# Ether Hero Character Asset Handoff

This project uses the hero asset in both the Three.js browser build and the Godot build.

## Files to upload

1. `assets/concept_hero.png`
   - The approved full-body character concept image.
   - This is the current approved visual reference uploaded to the repository (1213 × 1296). A PNG is a visual reference only; it is not the 3D mesh.

2. `assets/ether_hero.glb`
   - Replace the current file at this exact path with the finished, rigged 3D hero.
   - Preferred format: one binary glTF (`.glb`) containing the character mesh, materials/textures, humanoid skeleton, skin weights, and animation clips.
   - Keep the model rooted at ground level, with the feet at Y=0 and the character facing +Z.
   - Aim for a game-ready model with optimized geometry and embedded PBR textures (base color, normal, metallic/roughness). Keep hair and cape as separate skinned meshes or bone-driven secondary parts.

## Required rig and animation clips

Include a humanoid skeleton and clips in the same GLB. Use these names so both game builds can recognize them:

| Clip name | Expected use | Loop |
|---|---|---|
| `Idle` | Standing / breathing | Yes |
| `Walk` | Walking | Yes |
| `Run` | Sprinting | Yes |
| `Jump` | Jump / airborne motion | No |
| `Swim` | Moving through water | Yes |
| `Cast` | Ether spell casting | No |

Optional useful clips: `Fall`, `Land`, `Attack`, `Hit`, and `Climb`.

The cape and long hair should have secondary bones or a dedicated cloth/hair animation so wind can move them naturally. Avoid exporting the animation as a video: the game needs actual skeletal animation data inside the GLB.

## Important

- Do not rename the required file or place it in a different folder unless the game loader is updated too.
- Do not replace `ether_hero.glb` with the PNG reference.
- A separate FBX source file may be included for backup, but the game currently loads the GLB asset.
- If the animation clips are supplied in separate files instead of embedded in the GLB, the importer must be adapted to retarget them to the exact same skeleton.

## Current integration

- The uploaded rigged GLB is now installed at `assets/ether_hero.glb`; the duplicate `assets/ether_hero_rigged.glb` is retained as a backup.
- The approved reference is `assets/concept_hero.png`. The `hero_reference.png` image inside the uploaded ZIP is an older package snapshot, not the canonical reference.
- The GLB is a stylized procedural approximation. It is normalized to about 2 m tall in-game; exact face, silhouette, cloth shape, and surface-detail matching to the PNG is not guaranteed.

Both game builds now look for embedded GLB animation clips and select Idle, Walk, Run, Jump, Swim, and Cast according to the player's state. If the old non-rigged GLB is still installed, the game uses its legacy procedural limb movement instead.
