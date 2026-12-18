# Roblox Studio GitHub integration

## Add exactly two scripts

1. Create a **Script** in `ServerScriptService` named `AetherForgeGitHub.server.lua` and paste [AetherForgeGitHub.server.lua](../roblox/AetherForgeGitHub.server.lua).
2. Create a **LocalScript** in `StarterPlayer > StarterPlayerScripts` named `AetherForgeGitHub.client.lua` and paste [AetherForgeGitHub.client.lua](../roblox/AetherForgeGitHub.client.lua).

Then open **File > Experience Settings > Security** and enable **Allow HTTP Requests**. Publish/run the experience. The LocalScript creates the AetherForge generator UI automatically.

## Current in-experience UI

- Prompt box for describing the desired VFX.
- Structure selector: Beam, Crater, Fireball, Shockwave, Flame Rain, Aura.
- Generate button creates a local preview in front of the player's character and opens a generated ModuleScript source panel.
- The source panel produces one self-contained visual-effect ModuleScript for the selected structure. Select the TextBox contents and copy them into a new ModuleScript in Studio.
- The exported module exposes `Play(parent, origin, direction, config)` with `Color`, `Scale`, `Lifetime`, optional `TextureId`, and `Flipbook = true` for a 4×4 one-shot particle flipbook. For example: `Effect.Play(workspace, Vector3.new(0, 5, 0), Vector3.new(0, 0, -1), {Scale = 1.5, TextureId = "rbxassetid://YOUR_ID", Flipbook = true})`.
- Prompt keywords can override the selected structure (for example, "make a crater" selects Crater).
- Each preview has different geometry: an Attachment-based Beam, raised rock crater rim, moving fireball with Trail, expanding cylinder shockwave rings, falling flame meteors, or expanding aura.

The preview is local to the player and temporary. It is a deterministic template generator, not AI inference. Exported templates are visual-only and do not implement damage, hit detection, cooldowns, or server-authoritative combat.

## What is fetched

The server downloads only `roblox/manifest.json` from this repository's raw GitHub URL, validates its schema, caches it for 60 seconds, and returns the data through a RemoteFunction. The LocalScript never makes HTTP requests.

## Security / platform boundary

This integration fetches JSON data, not executable Luau. Keep trusted runtime code in the place's Scripts/ModuleScripts. Use GitHub for versioned data/configuration and source distribution. Keep AI provider credentials on a trusted backend, never in either Roblox script.

## Not yet connected

- Homestead generation: not active. The manifest marks it unconfigured because a verified API endpoint and backend credentials are not available.
- Texture catalog: 12 owner-supplied IDs are in the manifest and are used for ParticleEmitter preview layers. Their availability, permissions, and flipbook layouts are not independently verified; verifiedCount remains 0. The 1,000+ catalog target is not complete.
- Homestead AI: not connected. The prompt router is deterministic keyword matching; a verified API and trusted backend are still needed for model-generated results.
- No Roblox Studio runtime test has been performed from this repository update. Test in a published test experience, verify every supplied texture renders, copy the generated source into a ModuleScript, and inspect Output before using in a live game.
