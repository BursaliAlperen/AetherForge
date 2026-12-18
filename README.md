# AetherForge Magic Lab

AetherForge is a Roblox Studio anime-stylized, VFX-only skill generator. The active pipeline is:

Prompt -> Cloudflare Worker -> Workers AI -> validated skill JSON -> Roblox server -> existing EffectFactory / SkillGenerator -> preview and ModuleScript export.

## Visual contract

- Art direction: Anime Stylized only.
- VFX only: no generated sounds, animations, or combat scripts.
- Layer types: 2D ParticleEmitter, Beam, Trail, NeonRing, CoreFlash.
- Exactly six skills per generation: Z, X, C, V, B, M2.
- Exactly ten layers per skill.
- Each layer includes a verified texture key, light values, brightness, z offset, emit count, lifetime, speed, size and rate.
- Export remains a self-contained Luau ModuleScript with Effect.Play({ Parent, Origin, Direction, Scale, Loop }).

## Cloudflare Worker

Active Worker URL: https://aetherforge-ai.oraa.workers.dev

Active endpoint:
- GET /health
- POST /generate-skill

The Worker uses the Workers AI binding (env.AI) and JSON Schema output. Model tiers:
- High: @cf/meta/llama-3.1-8b-instruct
- Ultra: @cf/meta/llama-3.3-70b-instruct-fp8-fast
- Extreme: @cf/meta/llama-3.3-70b-instruct-fp8-fast

No Gemini key or external AI_API_KEY is required. AETHERFORGE_SECRET is the required Bearer credential. AI_API_KEY is documented as an optional future BYOK secret and is not consumed by the current Workers AI binding.

The Worker validates the request element and quality, limits request size, applies a best-effort per-isolate IP rate guard, and normalizes invalid AI output. Missing fields and invalid texture keys are repaired from deterministic Anime Stylized recipes; emitCount is always at least one. If the AI call fails, the Worker returns deterministic fallback data with the same six-by-ten shape.

## Roblox security and integration

- HttpService:RequestAsync is called only by ServerScriptService.AetherForgeServer.
- The server reads AETHERFORGE_SECRET from Roblox Secrets Store and sends it only as the Worker Authorization header.
- The LocalScript never receives the Worker secret.
- Every textureKey is resolved through ReplicatedStorage.AetherForge.Modules.TextureLibrary.Verified. The bridge rejects unknown keys and IDs.
- Worker failure, timeout, invalid JSON, or schema rejection falls back to the existing local SkillGenerator.
- The current Roblox UI, history, preview, remotes and export flow are preserved.

Verified texture keys and IDs:

| Key | Asset |
|---|---|
| Smoke | rbxassetid://7435090396 |
| Impact | rbxassetid://104640407878363 |
| Spark | rbxassetid://7483882144 |
| Beam | rbxassetid://7382246703 |
| BeamAlt | rbxassetid://7382243964 |
| Inferno | rbxassetid://10418703650 |
| BaseplateStud | rbxassetid://6372755229 |

BaseplateStud is a surface texture, not a particle sprite; the other six keys are preferred for particle layers.

## Repository files

- Worker source: [cloudflare/src/index.ts](cloudflare/src/index.ts)
- Wrangler configuration: [cloudflare/wrangler.toml](cloudflare/wrangler.toml)
- GitHub Actions deployment: [.github/workflows/deploy.yml](.github/workflows/deploy.yml)
- Full setup and curl tests: [docs/CLOUDFLARE-ROBLOX-MAGIC-LAB.md](docs/CLOUDFLARE-ROBLOX-MAGIC-LAB.md)
- Server bridge: [roblox/CloudflareSkillBridge.lua](roblox/CloudflareSkillBridge.lua)
- Server integration: [roblox/AetherForgeServer.server.lua](roblox/AetherForgeServer.server.lua)
- Verified texture map: [roblox/TextureLibrary.lua](roblox/TextureLibrary.lua)
- VFX-only effect runtime: [roblox/EffectFactory.lua](roblox/EffectFactory.lua)
- Module exporter: [roblox/SkillGenerator.lua](roblox/SkillGenerator.lua)

The old cloudflare/worker.js remains imported by src/index.ts as a compatibility module for existing /v1 routes and the deployed VFXJobs Durable Object; it is not deployed as the entrypoint. AetherForgeGitHub*.lua files are retained as legacy references. Wrangler deploys only cloudflare/src/index.ts.

## Verification status

- Roblox Luau bytecode compilation passed for AetherForgeServer, CloudflareSkillBridge, AetherForgeClient and SkillGenerator.
- A generated standalone ModuleScript compiled successfully after adding Beam and Trail export support.
- Studio Play started and AetherForgeServer reported WorkerMode=LOCAL because no production Roblox secret was configured in the local Studio session.
- The new Worker source has not yet been deployed with AETHERFORGE_SECRET, so a live AI request is not yet verified. Follow the setup guide to configure both secrets and deploy before marking the end-to-end connection live.
