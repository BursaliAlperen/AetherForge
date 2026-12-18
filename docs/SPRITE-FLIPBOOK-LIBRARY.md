# AQUIL Sprite / Flipbook / Decal Texture Library

The generator catalog is published in `web/sprite-library.json`.

**Verification warning:** IDs were supplied as project references. Availability, ownership, moderation status, permissions and actual sprite-sheet layouts have not been independently verified. Confirm each asset in Roblox Studio before release.

## Texture catalog

| Asset ID | Suggested role | Layout |
|---|---|---|
| 125642517214853 | Anime Flame Wisps | 4×4 (verify) |
| 115360200531267 | Spiral Embers | 4×4 (verify) |
| 7484042555 | Cinder Sparks | Static |
| 8388159816 | Flame Rings | Static |
| 7511840121 | Core Beam | Static |
| 7435090396 | Volcanic Smoke | Static |
| 104640407878363 | Impact Burst | Static |
| 7483882144 | Embers and Sparks | Static |
| 7382246703 | Energy Beam | Static |
| 10418703650 | Rotating Inferno | Static |
| 9922947813 | Smoke Mist Cloud | Static |
| 7382243964 | Core Flame Streak | Static |

## Generator settings

- Seven elements: Flame, Ice, Water, Electric, Wind, Shadow and Light.
- 3, 4 or 5 skills in one ModuleScript.
- Flipbook grid and frame-rate controls.
- Select a catalog texture or enter a custom `rbxassetid://...` ID.
- World VFX scale: 1×, 2×, 3× and 5×.
- Cinematic, High and Optimized quality profiles.

## Roblox flipbook behavior

The selected grid must match the uploaded sprite sheet. Choosing Grid4x4 does not turn a static decal into a 16-frame animation. ParticleEmitters and 3D Parts render in Roblox Studio / the experience; the website is a code generator, not a Roblox 3D renderer.

The output remains one copy-ready Luau ModuleScript. The JSON catalog is website metadata, not a separate Roblox runtime package.
