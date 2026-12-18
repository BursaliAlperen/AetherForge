# Roblox Studio GitHub integration

## Add exactly two scripts

1. Create a **Script** in `ServerScriptService` named `AetherForgeGitHub.server.lua` and paste [AetherForgeGitHub.server.lua](../roblox/AetherForgeGitHub.server.lua).
2. Create a **LocalScript** in `StarterPlayer > StarterPlayerScripts` named `AetherForgeGitHub.client.lua` and paste [AetherForgeGitHub.client.lua](../roblox/AetherForgeGitHub.client.lua).

Then open **File > Experience Settings > Security** and enable **Allow HTTP Requests**. Publish/run the experience. The LocalScript creates the AetherForge generator UI automatically.

## Current in-experience UI

- Prompt box for describing the desired VFX.
- Structure selector: Beam, Crater, Fireball, Shockwave, Flame Rain, Aura.
- Generate button creates a local preview in front of the player's character.
- Prompt keywords can override the selected structure (for example, "make a crater" selects Crater).
- Each preview has different geometry: an Attachment-based Beam, raised rock crater rim, moving fireball with Trail, expanding cylinder shockwave rings, falling flame meteors, or expanding aura.

The preview is local to the player and temporary. It is a visual prototype, not yet the final AI-generated effect or a combat skill system.

## What is fetched

The server downloads only `roblox/manifest.json` from this repository's raw GitHub URL, validates its schema, caches it for 60 seconds, and returns the data through a RemoteFunction. The LocalScript never makes HTTP requests.

## Security / platform boundary

This integration fetches JSON data, not executable Luau. Keep trusted runtime code in the place's Scripts/ModuleScripts. Use GitHub for versioned data/configuration and source distribution. Keep AI provider credentials on a trusted backend, never in either Roblox script.

## Not yet connected

- Homestead generation: not active. The manifest marks it unconfigured because a verified API endpoint and backend credentials are not available.
- Texture catalog: zero verified asset entries. The category targets are goals, not a populated 1,000+ asset library.
- Generated output: the current preview is not yet exporting the final single ModuleScript.
- No Roblox Studio runtime test has been performed from this repository update; test in a published test experience and inspect Output before using in a live game.
