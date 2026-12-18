# AQUIL Sprite / Flipbook / Decal Library

The browser app includes a starter texture library backed by `web/sprite-library.json`. It is also stored in GitHub so the catalog can be expanded without changing the generator architecture.

## Starter entries

These five IDs were supplied in the project's Flame VFX reference code. They are retained as user-provided texture references; this repository has not independently verified asset ownership, moderation status, public availability, or whether each image is a multi-frame sprite sheet.

| Texture | ID | Intended role |
|---|---:|---|
| Volcanic Smoke | `7435090396` | Smoke / ash |
| Impact Burst | `104640407878363` | Impact / explosion |
| Embers & Sparks | `7483882144` | Sparks / embers |
| Energy Beam | `7382246703` | Beam / streak |
| Rotating Inferno | `10418703650` | Spiral / flame |

## Flipbook settings emitted into the ModuleScript

- `ParticleEmitter.FlipbookLayout`: None, Grid2x2, Grid4x4, Grid8x8, or Grid16x16.
- `FlipbookFramerate`: configurable 1–60 FPS.
- `FlipbookMode`: Loop.
- `FlipbookStartRandom`: true.

**Important:** a normal decal/texture is not automatically a sprite sheet. Keep layout at `None` for a single-frame image. Choose a grid only when the uploaded image actually contains evenly sized animation frames in that grid. For example, a 4×4 sprite sheet requires Grid4x4. Incorrect grid selection will slice a still image into unrelated tiles.

## Add a texture

1. Upload the sprite sheet or texture to Roblox and copy its asset ID.
2. Open Sprite Library in AQUIL.
3. Choose an existing reference or enter `rbxassetid://YOUR_ID`.
4. Select the matching frame grid and FPS.
5. Generate and copy the single ModuleScript.

The generator does not download or package images. The output references the Roblox asset ID directly. Roblox asset permissions and experience ownership rules still apply.

## Current limitations

- The browser preview is a lightweight visual mockup, not a Roblox particle renderer.
- The generated ModuleScript creates actual ParticleEmitters with flipbook properties and animated 3D Parts, Beams, rings, pillars, meteors, nova cores, and phoenix wings when run in Roblox.
- The current library is a small starter catalog, not a large verified public asset marketplace.
