# AetherForge Magic Lab - Cloudflare + Roblox setup

This integration keeps inference on Cloudflare Workers AI and sends only validated JSON skill specifications to the Roblox server. It does not send executable Luau, sounds, animation data, or client secrets.

## 1. Deploy the Worker

The Worker lives in cloudflare/ and keeps the existing Worker name aetherforge-ai, so its workers.dev hostname remains https://aetherforge-ai.oraa.workers.dev.

From the repository root:

```sh
npx wrangler@4 login
npx wrangler@4 secret put AETHERFORGE_SECRET --config cloudflare/wrangler.toml
# Optional only if an external AI provider adapter is added:
# npx wrangler@4 secret put AI_API_KEY --config cloudflare/wrangler.toml
npx wrangler@4 deploy --config cloudflare/wrangler.toml
```

When prompted for AETHERFORGE_SECRET, enter a strong random value. Generate one locally with:

```sh
openssl rand -hex 32
```

Use that exact value in the server-only Roblox configuration below. Never commit it, paste it into a LocalScript, or send it to a client.

### About AI_API_KEY

This project uses the Cloudflare Workers AI binding (env.AI), so it does not need a separate model API key. The optional AI_API_KEY environment secret is reserved for a future bring-your-own-provider adapter and is not read by this Workers AI implementation. Do not set it unless an external provider adapter is deliberately added. Cloudflare's own Workers AI binding is authenticated by the Worker runtime.

## Model and JSON contract

The Worker uses Workers AI JSON Schema mode rather than relying on a prompt-only JSON instruction. It selects models that Cloudflare lists as supporting JSON mode:
- High: @cf/meta/llama-3.1-8b-instruct
- Ultra: @cf/meta/llama-3.3-70b-instruct-fp8-fast
- Extreme: @cf/meta/llama-3.3-70b-instruct-fp8-fast, with a larger generation budget

The schema requires six unique skill slots and exactly ten layers per skill. The Worker still validates and repairs the result after inference because schema-constrained generation is not a substitute for server-side validation. See the [Cloudflare Workers AI JSON Mode documentation](https://developers.cloudflare.com/workers-ai/features/json-mode/) for supported models and schema behavior.

The existing VFXJobs Durable Object is preserved. The new entrypoint re-exports the existing VFXJobs class and delegates legacy /v1 routes to cloudflare/worker.js. Wrangler keeps the JOBS binding pointed at the same class name and does not create a replacement namespace or add a migration.

## 2. Verify the Worker

Health check (no token required):

```sh
curl https://aetherforge-ai.oraa.workers.dev/health
```

Expected fields include status: "ok", service: "aetherforge-ai", the configured model, and aiBinding: true.

Authenticated generation test:

```sh
read -rsp "AETHERFORGE_SECRET: " AETHERFORGE_SECRET
echo
curl -sS -X POST https://aetherforge-ai.oraa.workers.dev/generate-skill \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $AETHERFORGE_SECRET" \
  --data '{"element":"FIRE","quality":"Ultra","prompt":"Anime stylized flame mage: six distinct VFX-only skills, layered fire arcs, a rising inferno and a dense impact finale."}'
unset AETHERFORGE_SECRET
```

The response contains exactly the top-level fields element, style, quality, and skills. It contains six slots (Z, X, C, V, B, M2) with ten layers per skill. Invalid model output is normalized against deterministic Anime Stylized recipes. Invalid texture keys are replaced with allowlisted keys, and emitCount is never zero.

## 3. Optional GitHub Actions deployment

In GitHub repository Settings > Secrets and variables > Actions, add:

- CLOUDFLARE_API_TOKEN: an API token with permission to edit/deploy Workers for the target account.
- CLOUDFLARE_ACCOUNT_ID: the Cloudflare account ID that owns the Worker.

The workflow .github/workflows/deploy.yml deploys when files under cloudflare/ change on main, or when manually dispatched. It does not contain or print either secret.

## 4. Roblox Studio setup

1. In Game Settings > Security, enable **Allow HTTP Requests**.
2. In the Creator Dashboard for this experience, open Secrets and add a secret named AETHERFORGE_SECRET. Set its value to the exact same value configured in the Worker. Restrict its allowed domain to aetherforge-ai.oraa.workers.dev (do not use a wildcard).
3. Add roblox/CloudflareSkillBridge.lua as a ModuleScript named CloudflareSkillBridge under ServerScriptService. The synced server integration is roblox/AetherForgeServer.server.lua; merge it into the existing ServerScriptService.AetherForgeServer or use the updated Studio script already installed. Keep the existing ReplicatedStorage.AetherForge modules and remotes. The VFX-only runtime and exporter are roblox/EffectFactory.lua and roblox/SkillGenerator.lua.
4. The server reads the credential with HttpService:GetSecret("AETHERFORGE_SECRET"):AddPrefix("Bearer "). The secret is never stored in a LocalScript, ReplicatedStorage, or a RemoteEvent.
5. In local Studio testing only, Roblox Secrets Store values are not available. If needed, set a temporary WorkerSecret attribute on the ServerScriptService.AetherForgeServer Script. The code reads that attribute only while RunService:IsStudio() is true. Remove the attribute before publishing; production must use Roblox Secrets Store.
6. The existing ReplicatedStorage.AetherForge.Modules.TextureLibrary already contains the exact allowlist below. Keep Verified as the source of truth; do not add other IDs:

```lua
TextureLibrary.Verified = {
    Smoke = "rbxassetid://7435090396",
    Impact = "rbxassetid://104640407878363",
    Spark = "rbxassetid://7483882144",
    Beam = "rbxassetid://7382246703",
    BeamAlt = "rbxassetid://7382243964",
    Inferno = "rbxassetid://10418703650",
    BaseplateStud = "rbxassetid://6372755229",
}
```

7. The connected ServerScriptService.AetherForgeServer calls the bridge with the current SkillGenerator fallback adapter:
   - Worker success: validates six slots and ten layers per skill, resolves every texture through TextureLibrary.Verified, converts the response to the existing Recipe shape, builds the standalone ModuleScript, and stores the latest server-side pack for TestSkill.
   - Worker failure, timeout, invalid JSON, invalid texture, or rate limit: uses the existing SkillGenerator.Generate(prompt, { element, quality, mode }) local fallback.
   - The client receives only the generated pack and status; it never receives the bearer secret.
8. The existing client sends the generation request ID, quality, and slot. A late Cloudflare response replaces the local preview only if it belongs to the latest request. The UI, history, code drawer, preview, and export flow are preserved.

The Roblox Secrets Store is the recommended production credential store. The temporary WorkerSecret Script attribute is for Studio-only testing and is not a production secret-management method.

The Worker endpoint accepts only EARTH, FIRE, ICE, LIGHTNING, VOID, WATER, and WIND. The existing Studio ElementConfig may contain additional local-only elements; those continue through the local SkillGenerator fallback and are not sent to the Worker. The existing element catalog is not deleted by this integration.

## 5. Runtime and security notes

- Only the server calls HttpService:RequestAsync; the bearer secret is never sent to a client.
- The bridge applies a per-player cooldown, blocks overlapping requests, uses pcall, and falls back through the supplied local SkillGenerator callback on timeout, HTTP failure, invalid JSON, or schema rejection.
- The bridge sets HttpService RequestAsync Timeout to 12 seconds and also uses a task-level timeout guard. Any timeout or request error goes through the local SkillGenerator fallback.
- Every returned layer must use a key found in TextureLibrary.Verified and its value must match the seven IDs listed above. Unknown keys/IDs are rejected.
- The Worker applies a per-isolate IP rate guard (8 requests per minute). It is best-effort across Cloudflare isolates, not a globally coordinated quota. For strict global enforcement, add a Durable Object or Cloudflare Rate Limiting binding with a real provisioned namespace.
- BaseplateStud is allowlisted because it was supplied, but it is a surface texture, not a particle sprite. Prefer the other six keys for particle layers.
- The integration is VFX-only. No audio, animation, or combat execution is generated by this endpoint.
