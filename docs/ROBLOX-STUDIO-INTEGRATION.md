# AetherForge Magic Lab - Roblox Studio integration

The active authenticated integration is documented in [CLOUDFLARE-ROBLOX-MAGIC-LAB.md](CLOUDFLARE-ROBLOX-MAGIC-LAB.md).

Active files:
- Worker entrypoint: ../cloudflare/src/index.ts
- Wrangler config: ../cloudflare/wrangler.toml
- Server bridge: ../roblox/CloudflareSkillBridge.lua
- Server integration: ../roblox/AetherForgeServer.server.lua
- Verified textures: ../roblox/TextureLibrary.lua
- Standalone module exporter: ../roblox/SkillGenerator.lua

cloudflare/worker.js is imported as a compatibility module by src/index.ts to keep existing /v1 routes and the deployed VFXJobs Durable Object class available. AetherForgeGitHub*.lua files are legacy examples. Deploys use cloudflare/wrangler.toml, whose main entry is src/index.ts.

The current endpoint requires Authorization: Bearer AETHERFORGE_SECRET. The Roblox server reads the credential from Roblox Secrets Store and never forwards it to clients. Workers AI uses the AI binding and strict JSON schema output; no Gemini or external AI API key is required.

The active response contract is exactly:
- top-level element, style, quality, skills
- six skills in Z, X, C, V, B, M2
- ten layers per skill
- only the seven verified TextureLibrary keys
