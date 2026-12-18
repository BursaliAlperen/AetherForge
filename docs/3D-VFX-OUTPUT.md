# AetherForge 3D VFX Output

The generator outputs one ModuleScript that creates Roblox instances at runtime. It does not output a prebuilt model file.

## Instance types used
- `Part` geometry for pillars, rings, meteors, spears, nova cores and phoenix wings.
- `Attachment` and `ParticleEmitter` layers for smoke, impacts and sparks.
- `PointLight` for short-lived illumination.
- `Beam` is available for extensions that need linked attachment beams.
- `TweenService` animates size, transparency and CFrame.
- `Debris` removes temporary objects.

## Current starter skill shapes
1. Rain — orbiting/falling 3D meteor objects and a ground ring.
2. Pillar — rising cylinder core with multiple rotating ring layers.
3. Spear — directional 3D energy lance.
4. Nova — expanding 3D core and concentric ground rings.
5. Phoenix — pillar core with animated wing geometry.

Each skill also emits particle bursts. The example textures currently use the texture asset IDs supplied in the project's initial Flame VFX reference. Replace them with your own permitted Roblox texture IDs if needed.

## API

```lua
local VFX = require(script.Parent:WaitForChild("FlameVFX"))

-- Place the visual at a world position:
VFX.Cast("Skill1", workspace.Target.Position)

-- Directional spear can accept a target position:
VFX.Cast("Skill3", workspace.Start.Position, workspace.Target.Position)
```

The module is visual-only. Do not trust client requests for damage, range, hit targets, or cooldowns. Validate gameplay on the server separately.

## Important preview note
The web app generates Luau source. The Roblox 3D objects appear when that ModuleScript is run inside Roblox Studio / a Roblox experience; the browser page is not a Roblox 3D renderer.
