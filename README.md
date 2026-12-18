# AetherForge

AetherForge is a Roblox in-experience **2D ParticleEmitter / flipbook VFX generator**. Its workflow is prompt → Cloudflare Workers AI design → 5–8 distinct 2D sprite-emitter layers → isolated preview → one complete copy-ready Luau ModuleScript.

## Non-negotiable visual rules
- Visible VFX are 2D ParticleEmitter sprites / flipbook textures only.
- No visible 3D meshes, spheres, rocks, rings, Parts, Trails, or Beam instances.
- The only Part used by the generated module is an invisible, non-colliding ParticleEmitter anchor.
- Every effect should use distinct layers with different lifetime, speed, spread, size/transparency curves, rotation and emission timing.
- Output is one self-contained ModuleScript. No RBXM downloads or separate asset packages.

## AI backend — no Gemini key
The deployed Cloudflare Worker is `https://aetherforge-ai.oraa.workers.dev`. It uses the Cloudflare Workers AI binding (`env.AI`) with `@cf/meta/llama-3.1-8b-instruct`; no Gemini key or third-party provider key is required. Cloudflare's current free allocation is 10,000 Neurons/day; usage beyond the free allocation requires a paid plan. See [Cloudflare Workers AI pricing](https://developers.cloudflare.com/workers-ai/platform/pricing/).

The Worker returns a constrained particle specification, never executable code. The Roblox server validates the response and the client builds a trusted ModuleScript template from it.

## Roblox scripts
1. `roblox/AetherForgeGitHub.server.lua` → ServerScriptService
2. `roblox/AetherForgeGitHub.client.lua` → StarterPlayer > StarterPlayerScripts

Enable **Allow HTTP Requests** in Experience Settings > Security.

## Current effect families
Beam-style sprite stream, dust/crater burst, fireball sprite projectile, radial shockwave sprites, flame rain streaks, aura sprite field, slash, explosion, meteor and magic circle. They are visual presets built from 2D particles, not 3D geometry.

## UI
White/light workspace by default, dark theme toggle, AI chat/history, Generate, Improve, zoom controls, Emit View toggle and a ModuleScript source panel.

## Honest status
- Cloudflare Worker deployed with Workers AI binding.
- Roblox server/client code committed and copied into the current Rustudio project.
- A Rustudio Play launch attempt timed out; a fresh runtime validation is still required.
- AI generation has not yet been verified end-to-end against a live inference request.
- Texture IDs in the manifest remain unverified; the model is instructed not to invent asset IDs.
- Generated ModuleScript source is a 2D ParticleEmitter implementation. Validate in Roblox Studio before production.

