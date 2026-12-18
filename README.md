# AetherForge

AetherForge is a Roblox in-experience **2D ParticleEmitter / flipbook VFX generator**. Its workflow is prompt → Cloudflare Workers AI design → 5–8 distinct 2D sprite-emitter layers → isolated preview → one complete copy-ready Luau ModuleScript.

## Non-negotiable visual rules
- Visible VFX are 2D ParticleEmitter sprites / flipbook textures only.
- No visible 3D meshes, spheres, rocks, rings, Parts, Trails, or Beam instances.
- The only Part used by the generated module is an invisible, non-colliding ParticleEmitter anchor.
- Every effect should use distinct layers with different lifetime, speed, spread, size/transparency curves, rotation and emission timing.
- Output is one self-contained ModuleScript. No RBXM downloads or separate asset packages.

## AI backend — no Gemini key
The deployed Cloudflare Worker is `https://aetherforge-ai.oraa.workers.dev`. It uses the Cloudflare Workers AI binding (`env.AI`) with `@cf/google/gemma-4-26b-a4b-it`; no Gemini key or third-party provider key is required. Cloudflare's current free allocation is 10,000 Neurons/day; usage beyond the free allocation requires a paid plan. See [Cloudflare Workers AI pricing](https://developers.cloudflare.com/workers-ai/platform/pricing/).

The Worker returns a constrained particle specification, never executable code. The Roblox server validates the response and the client builds a trusted ModuleScript template from it.

## Roblox scripts
1. `roblox/AetherForgeGitHub.server.lua` → ServerScriptService
2. `roblox/AetherForgeGitHub.client.lua` → StarterPlayer > StarterPlayerScripts

Enable **Allow HTTP Requests** in Experience Settings > Security.

## Current effect families
Beam-style sprite stream, dust/crater burst, fireball sprite projectile, radial shockwave sprites, flame rain streaks, aura sprite field, slash, explosion, meteor and magic circle. They are visual presets built from 2D particles, not 3D geometry.

## UI
White/light workspace, dark theme toggle, free-text AI chat, prompt history, cyclic style/quality/texture-category selectors (Anime Sprite, Stylized Anime, Cel-Shaded, Painterly, Arcane, Dark Fantasy, Minimal; Performance/High/Ultra/Cinematic; Auto Best or a texture family), Generate, Improve, zoom controls, Emit View toggle, a texture image card, and a ModuleScript source panel.

## Texture catalog
The manifest now contains 104 candidate entries: 93 third-party public-reference IDs plus 11 Roblox engine built-in particle texture paths. Third-party IDs are candidates, not verified permissions/availability. The model is restricted to this allowlist and receives the chosen texture family so it can select the best matching texture. The texture card shows the first selected texture asset separately from the live effect preview.
White/light workspace by default, dark theme toggle, AI chat/history, Generate, Improve, zoom controls, Emit View toggle and a ModuleScript source panel.

## Preview rendering
Roblox ViewportFrame does not natively render ParticleEmitter instances. A preview-only MIT-licensed `ViewportEmitter` adapter renders sprite planes inside the viewport. It does not implement native flipbook animation; the separate texture card shows the selected texture, while exported gameplay ModuleScripts use native ParticleEmitter/flipbook support.

## Honest status
- Cloudflare Worker deployed with Workers AI binding. Llama 3.1 was deprecated; the Worker was updated to Gemma 4.
- Roblox server/client code committed and copied into the current Rustudio project.
- A Rustudio Play launch attempt timed out; a fresh runtime validation is still required.
- AI generation has not yet been verified end-to-end against a live inference request.
- Texture IDs in the manifest remain unverified; the model is instructed not to invent asset IDs.
- Generated ModuleScript source is a 2D ParticleEmitter implementation. Validate in Roblox Studio before production.



## Latest rendering and agent fixes (2026-12-18)
- The Cloudflare Worker now runs a multi-turn VFX agent: the last 12 chat messages are sent as context, so follow-up edits can preserve the current effect identity.
- The system prompt enforces one consistent selected art direction and a single coherent palette across all layers; it requests 8–12 distinct 2D ParticleEmitter layers with effect-specific composition.
- To eliminate opaque black/white borders from unverified public textures, generation now restricts automatic texture assignment to Roblox built-in transparent particle sprite paths. The 104-entry candidate catalog remains in the manifest, but external candidates are not considered safe until their alpha channel and availability are verified. Category fallbacks cover flame, smoke, impact, aura, beam, slash and rune.
- Built-in `rbxasset://` paths are now displayed without incorrectly prefixing `rbxassetid://` in the texture preview card.
- Workers AI uses the free Cloudflare AI binding and `@cf/zai-org/glm-4.7-flash`; no Gemini key or AI Gateway is required. The UI now calls this Workers AI rather than claiming an AI Gateway connection.
- The Worker was deployed successfully. Roblox Studio's live HTTP request to the Worker timed out during this test, so end-to-end Roblox generation is not yet verified in this Rustudio session.


## Prompt-based Auto effect routing
- The Roblox UI now defaults to `Auto`. In this mode, the Cloudflare Worker infers the effect architecture from the user's prompt before asking the model to design layers.
- Supported automatic routes include Beam, Crater, Fireball, Shockwave, Flame Rain, Aura, Slash, Explosion, Meteor and Magic Circle, with English and Turkish keyword aliases.
- Selecting a named effect type remains a manual override. A generated result does not change the selector away from Auto, so the next prompt is automatically classified again.
- The full manual type selector now includes all ten effect architectures.
- The Worker deployment includes the classifier and the Roblox client/server scripts compile in Rustudio. Live AI requests from the Rustudio play session timed out during this pass; end-to-end generation is not yet confirmed.


## Cloudflare + Roblox Magic Lab

The authenticated AI generation endpoint and Roblox server bridge are documented in [docs/CLOUDFLARE-ROBLOX-MAGIC-LAB.md](docs/CLOUDFLARE-ROBLOX-MAGIC-LAB.md).

- Worker source: [cloudflare/src/index.ts](cloudflare/src/index.ts)
- Wrangler configuration: [cloudflare/wrangler.toml](cloudflare/wrangler.toml)
- GitHub Actions deployment: [.github/workflows/deploy.yml](.github/workflows/deploy.yml)
- Roblox server bridge: [roblox/CloudflareSkillBridge.lua](roblox/CloudflareSkillBridge.lua)
- Server integration: [roblox/AetherForgeServer.server.lua](roblox/AetherForgeServer.server.lua)
- Verified texture map: [roblox/TextureLibrary.lua](roblox/TextureLibrary.lua)
- Standalone VFX exporter: [roblox/SkillGenerator.lua](roblox/SkillGenerator.lua)

The Worker uses the Cloudflare Workers AI binding. A separate AI_API_KEY is not required; AETHERFORGE_SECRET is the required bearer credential. The Worker validates and normalizes all six skill slots and ten layers per skill. Roblox resolves texture keys only through the existing TextureLibrary.Verified allowlist.
