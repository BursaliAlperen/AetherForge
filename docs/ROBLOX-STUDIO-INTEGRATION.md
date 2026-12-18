# AetherForge — Roblox setup

## 1. Install scripts
- `roblox/AetherForgeGitHub.server.lua` → **ServerScriptService** (Script)
- `roblox/AetherForgeGitHub.client.lua` → **StarterPlayer > StarterPlayerScripts** (LocalScript)

Enable **Allow HTTP Requests** in Experience Settings > Security.

## 2. AI backend (already deployed)
Cloudflare Worker: [aetherforge-ai](https://dash.cloudflare.com/?to=/:account/workers/services/view/aetherforge-ai/production)

Public endpoint: `https://aetherforge-ai.oraa.workers.dev/v1/generate`

The Worker is deployed with the `AI` binding and calls Cloudflare Workers AI model `@cf/meta/llama-3.1-8b-instruct`. No Gemini API key, Hugging Face key, or model download is needed. It uses Cloudflare's free Workers AI allocation of 10,000 Neurons per day; further usage is blocked on Free unless the account upgrades. Check [current pricing and model rates](https://developers.cloudflare.com/workers-ai/platform/pricing/).

## 3. What AI returns
A structured 2D ParticleEmitter recipe with 5–8 independent layers. Each layer has its own lifetime, speed, spread, drag, light emission, rotation, size/transparency curves, offsets and emission count/rate. The AI is explicitly instructed not to generate visible 3D geometry or invent texture IDs.

## 4. Roblox output
The generated ModuleScript exposes:
```lua
local Effect = require(path.To.EffectModule)
local folder = Effect.Play(workspace, Vector3.new(0, 5, 0), Vector3.new(0, 0, -1), {
    Scale = 1,
    Lifetime = 8,
    EmitView = false,
})
```
The module creates an invisible anchor plus multiple ParticleEmitters; visible elements are 2D sprites only. Add a verified flipbook texture via `config.TextureId` or per-layer texture configuration when available.

## 5. UI controls
- Generate: new AI recipe
- Improve: ask AI to enrich the current concept with more distinct layers
- Zoom + / −: change preview camera distance
- Emit View: switch between one-shot emission and continuous Rate preview
- Chat History: retains prompts and AI responses for the current session
- Theme: light default / dark toggle

## 6. Validation notes
The Cloudflare Worker deployment and AI binding were created. Roblox scripts were copied into the open Rustudio edit session. The last Play launch timed out, so do not treat the Roblox runtime as fully tested yet. Texture IDs in the asset manifest are still unverified. HTTP Requests must be enabled in the Roblox experience.
