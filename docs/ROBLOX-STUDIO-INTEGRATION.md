# AetherForge — Roblox setup

## 1. Install scripts
- `roblox/AetherForgeGitHub.server.lua` → **ServerScriptService** (Script)
- `roblox/AetherForgeGitHub.client.lua` → **StarterPlayer > StarterPlayerScripts** (LocalScript)

Enable **Allow HTTP Requests** in Experience Settings > Security.

## 2. AI backend (already deployed)
Cloudflare Worker: [aetherforge-ai](https://dash.cloudflare.com/?to=/:account/workers/services/view/aetherforge-ai/production)

Public endpoint: `https://aetherforge-ai.oraa.workers.dev/v1/generate`

The Worker is deployed with the `AI` binding and calls Cloudflare Workers AI model `@cf/google/gemma-4-26b-a4b-it`. No Gemini API key, Hugging Face key, or model download is needed. It uses Cloudflare's free Workers AI allocation of 10,000 Neurons per day; further usage is blocked on Free unless the account upgrades. Check [current pricing and model rates](https://developers.cloudflare.com/workers-ai/platform/pricing/).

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


## Preview renderer note
Roblox ViewportFrame renders 3D objects but does not natively render ParticleEmitter instances. AetherForge includes a preview-only MIT ViewportEmitter adapter in ReplicatedStorage as ModuleScript `ViewportEmitter`, which draws 2D sprite planes in the viewport. Native flipbook playback is not supported by this adapter; the selected texture card shows the source image, and exported ModuleScripts use native ParticleEmitter flipbook properties.

## Texture library
The manifest contains 104 entries (93 public-reference candidates and 11 Roblox built-in particle texture paths). Third-party IDs remain unverified for this specific experience. The AI selects only from this allowlist and supports Auto Best plus Flame, Smoke, Beam, Impact, Aura, Slash, Rune and Flipbook preferences.


## Latest rendering and agent fixes (2026-12-18)
- The Cloudflare Worker now runs a multi-turn VFX agent: the last 12 chat messages are sent as context, so follow-up edits can preserve the current effect identity.
- The system prompt enforces one consistent selected art direction and a single coherent palette across all layers; it requests 8–12 distinct 2D ParticleEmitter layers with effect-specific composition.
- To eliminate opaque black/white borders from unverified public textures, generation now restricts automatic texture assignment to Roblox built-in transparent particle sprite paths. The 104-entry candidate catalog remains in the manifest, but external candidates are not considered safe until their alpha channel and availability are verified. Category fallbacks cover flame, smoke, impact, aura, beam, slash and rune.
- Built-in `rbxasset://` paths are now displayed without incorrectly prefixing `rbxassetid://` in the texture preview card.
- Workers AI uses the free Cloudflare AI binding and `@cf/zai-org/glm-4.7-flash`; no Gemini key or AI Gateway is required. The UI now calls this Workers AI rather than claiming an AI Gateway connection.
- The Worker was deployed successfully. Roblox Studio's live HTTP request to the Worker timed out during this test, so end-to-end Roblox generation is not yet verified in this Rustudio session.
