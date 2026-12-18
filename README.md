# AetherForge Magic Lab

A Roblox Studio VFX generator powered by Cloudflare Workers AI. The AI designs original spell compositions; Roblox executes only the validated VFX data.

**Pipeline:** Prompt -> Cloudflare Worker -> Workers AI -> strict JSON validation -> Roblox server -> EffectFactory -> preview / ModuleScript export.

## Generator contract

- **32 elements:** FIRE, ICE, LIGHTNING, WATER, WIND, EARTH, VOID, SOLAR, LUNAR, PLASMA, SHADOW, LIGHT, CRYSTAL, MAGMA, NATURE, BLOOD, GRAVITY, TIME, SPACE, SOUND, POISON, METAL, SAND, STORM, SPIRIT, ARCANE, ASTRAL, DRAGON, PHOENIX, FROST, CURSE, COSMIC.
- **6 original skills:** Z, X, C, V, B, M2.
- **10 individually designed layers per skill.**
- **One visual direction:** Anime Stylized.
- **VFX only:** no audio, animation, UI, or combat code.
- Layer primitives: 2D ParticleEmitter, Beam, Trail, NeonRing, CoreFlash.
- Export: self-contained ASCII Luau ModuleScript with `Effect.Play({ Parent, Origin, Direction, Scale, Loop })`.

The Worker contains no canned `SLOT_DESIGNS` or `LAYER_BLUEPRINTS`. Each request is sent to Cloudflare Workers AI with a strict JSON Schema and a prompt requiring six structurally distinct skills. It rejects duplicate/missing skill structures. Invalid individual layer values are repaired deterministically from the request/slot/layer seed; unknown texture keys are replaced with one of the verified texture keys and `emitCount` is clamped to at least 1. If the AI returns an incomplete skill or fails, the Worker returns an error and Roblox uses the existing prompt-driven procedural LayerRecipes fallback. That fallback is not presented as AI output.

## Cloudflare Worker

Worker: [aetherforge-ai](https://aetherforge-ai.oraa.workers.dev)

- `GET /health`
- `POST /generate-skill` (Bearer authenticated)

The Worker uses the Cloudflare Workers AI binding, not Gemini or a third-party API key:
- High: `@cf/meta/llama-3.1-8b-instruct`
- Ultra: `@cf/meta/llama-3.3-70b-instruct-fp8-fast`
- Extreme: `@cf/meta/llama-3.3-70b-instruct-fp8-fast` with a larger generation budget

The Durable Object `VFXJobs` binding enforces an 8-request-per-minute IP rate limit. `AETHERFORGE_SECRET` is the required Worker bearer secret. `AI_API_KEY` is not required for Workers AI.

## Roblox integration

- Only `ServerScriptService.AetherForgeServer` calls `HttpService:RequestAsync`.
- Production bearer credentials are read through Roblox Secrets Store.
- The bridge accepts all 32 ElementConfig elements.
- Each texture key resolves only through `TextureLibrary.Verified`; no asset IDs are invented.
- EffectFactory creates per-layer ParticleEmitter, Beam, Trail, NeonRing, and CoreFlash instances.
- The effect runtime has no Sound or Animation dependency.
- Worker failure or schema failure uses the local procedural LayerRecipes fallback.
- Existing UI, history, remotes, preview and export flow are retained.

### Verified texture allowlist

| Key | Asset |
|---|---|
| Smoke | rbxassetid://7435090396 |
| Impact | rbxassetid://104640407878363 |
| Spark | rbxassetid://7483882144 |
| Beam | rbxassetid://7382246703 |
| BeamAlt | rbxassetid://7382243964 |
| Inferno | rbxassetid://10418703650 |
| BaseplateStud | rbxassetid://6372755229 |

BaseplateStud is a surface texture, not a particle sprite.

## Repository files

- Worker: [cloudflare/src/index.ts](cloudflare/src/index.ts)
- Wrangler: [cloudflare/wrangler.toml](cloudflare/wrangler.toml)
- Deploy workflow: [.github/workflows/deploy.yml](.github/workflows/deploy.yml)
- Setup and curl tests: [docs/CLOUDFLARE-ROBLOX-MAGIC-LAB.md](docs/CLOUDFLARE-ROBLOX-MAGIC-LAB.md)
- Roblox server bridge: [roblox/CloudflareSkillBridge.lua](roblox/CloudflareSkillBridge.lua)
- Roblox server: [roblox/AetherForgeServer.server.lua](roblox/AetherForgeServer.server.lua)
- Element config: [roblox/ElementConfig.lua](roblox/ElementConfig.lua)
- Procedural local fallback: [roblox/LayerRecipes.lua](roblox/LayerRecipes.lua)
- VFX runtime: [roblox/EffectFactory.lua](roblox/EffectFactory.lua)
- Module exporter: [roblox/SkillGenerator.lua](roblox/SkillGenerator.lua)
- Texture allowlist: [roblox/TextureLibrary.lua](roblox/TextureLibrary.lua)

## Verification

- Studio Luau bytecode compilation passed for AetherForgeServer, CloudflareSkillBridge, EffectFactory, SkillGenerator and LayerRecipes.
- Fresh-cloned local fallback test passed all 32 elements, six skills per element and ten layers per skill.
- A generated 10-layer standalone ModuleScript compiled successfully.
- Runtime EffectFactory test created ParticleEmitter, Beam, Trail and Neon parts and verified zero Sound instances.
- The currently deployed Cloudflare Worker still needs the new `src/index.ts` build deployed and `AETHERFORGE_SECRET` configured before the AI endpoint is live.
