# AetherForge

Anime-style Roblox ability and VFX **ModuleScript generator**.

AetherForge turns an ability concept into one copy-ready Luau ModuleScript for Roblox Studio.

## Product rules
- One generated skill set = one ModuleScript.
- Copy/paste source into a ModuleScript in Studio.
- No RBXM/RBXMXL downloads, model imports, texture downloads, or separate asset packages.
- Prefer Roblox-native effects. Never invent asset IDs.
- Temporary effects must clean themselves up.
- Damage, hit detection, range, and cooldown validation must be server-authoritative.

## Current prototype
The mobile-friendly browser prototype is in `web/`. It creates one copy-ready ModuleScript with layered ParticleEmitters and real animated 3D Roblox geometry (pillars, rings, meteors, spears, nova cores and phoenix wings). It is **not yet connected to an AI model**.

## Roblox workflow
1. Describe the ability in AetherForge.
2. Generate and copy the single Luau ModuleScript.
3. Paste it into a ModuleScript in Roblox Studio.
4. Require that local ModuleScript from a Script or LocalScript.

### Roblox runtime limitation
Standard Roblox experiences cannot fetch arbitrary Luau source from GitHub with HttpService and execute it. `loadstring` is restricted and is not a general-purpose solution. GitHub hosts AetherForge source and templates; generated code is copied into Studio and required locally.

## Run
Open `web/index.html` in a browser. No build step is required.

## Roadmap
- [x] Single-ModuleScript output contract.
- [x] Mobile-first generator UI and copy action.
- [ ] AI generation backend (server-side secrets only).
- [ ] Luau syntax/safety validation.
- [ ] More distinct element-specific VFX templates.
- [ ] Automated regression tests.

See `docs/PRODUCT-SPEC.md` and `docs/ROBLOX-INTEGRATION.md`.
