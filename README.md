# AetherForge

AetherForge is a Roblox in-experience anime VFX generator prototype. Its target workflow is prompt → structured VFX design → Roblox-native 3D geometry + 2D particle/flipbook layers → one copy-ready Luau ModuleScript.

## Product rules
- The primary product is a Roblox Experience, not just a browser website.
- One generated skill/effect package = one copy-ready ModuleScript.
- No RBXM/RBXMXL downloads, model imports, texture downloads, or separate asset packages as generated output.
- Prefer Roblox-native effects. Never invent Roblox asset IDs.
- Temporary preview effects must clean themselves up.
- Damage, hit detection, range, and cooldown validation must be server-authoritative.
- GitHub delivers data/configuration only; never execute arbitrary downloaded Luau.

## Roblox Studio integration
The current Roblox prototype uses exactly two bootstrap scripts:
1. `roblox/AetherForgeGitHub.server.lua` → `ServerScriptService`
2. `roblox/AetherForgeGitHub.client.lua` → `StarterPlayer/StarterPlayerScripts`

Enable **Allow HTTP Requests** in Experience Settings > Security. The server fetches and validates the data-only manifest; the client builds the in-experience generator UI and local preview.

Current preview structures are intentionally distinct:
- **Beam:** Attachment-based Roblox Beam.
- **Crater:** raised rock rim and expanding ground ring.
- **Fireball:** moving 3D projectile with Trail and ember burst.
- **Shockwave:** expanding cylinder rings.
- **Flame Rain:** falling meteor projectiles.
- **Aura:** expanding core and ground ring.

See [Roblox Studio integration guide](docs/ROBLOX-STUDIO-INTEGRATION.md).\n\n## Gemini AI gateway\n\nA Cloudflare Worker in `cloudflare/worker.js` calls Google's Gemini `generateContent` API and returns a constrained JSON VFX design specification. The Gemini key stays in a Cloudflare secret. The Roblox server calls the Worker through a RemoteFunction; the client never sees the key. Deployment and configuration steps are in the integration guide. The gateway is committed but not deployed/configured yet.

## Honest implementation status
- Roblox generator UI and local structure previews: prototype implemented in the StarterPlayer LocalScript.
- GitHub manifest bridge: implemented; data only, 60-second server cache.
- Google Gemini integration: Worker gateway and Roblox server/client request path are committed. It becomes live after deploying the Worker and adding the two required secrets/config values; it is not yet deployed or credentialed.
- Roblox texture catalog: manifest categories exist, but there are currently **zero verified asset entries**. The 1,000+ count is a target, not a completed library.
- Final single-ModuleScript generation/export: not implemented in the Roblox UI yet.
- Roblox Studio runtime validation: not yet performed; test in a separate experience and inspect Output.

## Browser prototype
The `web/` folder remains an experimental browser prototype. It is not the primary product and does not imply that Homestead AI is connected.

## Security
Standard Roblox experiences should not fetch arbitrary Luau source from GitHub and execute it. Keep trusted runtime code inside the experience; use GitHub for versioned data/configuration. Keep provider credentials on a trusted backend, never in Roblox client scripts.
