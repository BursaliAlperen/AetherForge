# AetherForge Magic Lab - Cloudflare + Roblox setup

This integration keeps inference on Cloudflare Workers AI and sends only validated JSON skill specifications to the Roblox server. It does not send executable Luau, sounds, animation data, or client secrets.

## 1. Deploy the Worker

The Worker lives in cloudflare/ and keeps the existing Worker name aetherforge-ai, so its workers.dev hostname remains https://aetherforge-ai.oraa.workers.dev.

From the repository root:

```sh
npx wrangler@4 login
npx wrangler@4 secret put AETHERFORGE_SECRET --config cloudflare/wrangler.toml
npx wrangler@4 deploy --config cloudflare/wrangler.toml
```

When prompted for AETHERFORGE_SECRET, enter a strong random value. Generate one locally with:

```sh
openssl rand -hex 32
```

Use that exact value in the server-only Roblox configuration below. Never commit it, paste it into a LocalScript, or send it to a client.

### About AI_API_KEY

This project uses the Cloudflare Workers AI binding (env.AI), so it does not need a separate model API key. The optional AI_API_KEY environment secret is reserved for a future bring-your-own-provider adapter and is not read by this Workers AI implementation. Do not set it unless an external provider adapter is deliberately added. Cloudflare's own Workers AI binding is authenticated by the Worker runtime.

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

1. In Game Settings > Security, enable Allow HTTP Requests.
2. Add roblox/CloudflareSkillBridge.lua as a ModuleScript named CloudflareSkillBridge under ServerScriptService.
3. Keep the bridge and the Worker secret in server-only scripts. Do not place either in StarterPlayerScripts, ReplicatedStorage, or any LocalScript.
4. In the existing ReplicatedStorage.AetherForge.Modules.TextureLibrary, ensure Verified maps these exact keys to these exact asset IDs. Do not add unverified assets:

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

If your existing Verified table already contains these entries, keep it as-is; do not replace unrelated library data.

5. In the existing ServerScriptService.AetherForgeServer, require the bridge and pass the existing TextureLibrary, a server-only secret, and an adapter to your existing local SkillGenerator. The bridge intentionally receives the fallback as a callback because the current SkillGenerator method signature is owned by your Studio project and is not present in this GitHub repository.

Example integration shape:

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Modules = ReplicatedStorage:WaitForChild("AetherForge"):WaitForChild("Modules")
local TextureLibrary = require(Modules:WaitForChild("TextureLibrary"))
local SkillGenerator = require(Modules:WaitForChild("SkillGenerator"))
local CloudflareSkillBridge = require(ServerScriptService:WaitForChild("CloudflareSkillBridge"))

local WORKER_SECRET = "PASTE_THE_SAME_RANDOM_SECRET_HERE"

local bridge = CloudflareSkillBridge.new({
    Secret = WORKER_SECRET,
    TextureLibrary = TextureLibrary,
    Fallback = function(payload, reason)
        -- Adapt this one call to the exact public method already exposed by your SkillGenerator.
        return SkillGenerator.Generate(payload)
    end,
})

-- Call from the existing server-side GenerateSkill handler:
-- local result, source = bridge:Generate(player, {
--     element = "FIRE",
--     quality = "Ultra",
--     prompt = "anime flame rain with layered ember trails",
-- })
--
-- Pass the returned specification to your existing trusted VFX builder.
-- Do not let a client choose texture IDs or execute returned code.
```

The SkillGenerator.Generate(payload) line above is the adapter contract, not a claim about the current in-Studio module signature. Check that module's actual method name/arguments and change only that line. The Worker bridge itself does not alter your existing remotes or UI.

## 5. Runtime and security notes

- Only the server calls HttpService:RequestAsync; the bearer secret is never sent to a client.
- The bridge applies a per-player cooldown, blocks overlapping requests, uses pcall, and falls back through the supplied local SkillGenerator callback on timeout, HTTP failure, invalid JSON, or schema rejection.
- Roblox RequestAsync has no native timeout parameter. The bridge races the request against a 12-second task timeout; a timed-out HTTP operation cannot be cancelled, but its late result is ignored.
- Every returned layer must use a key found in TextureLibrary.Verified and its value must match the seven IDs listed above. Unknown keys/IDs are rejected.
- The Worker applies a per-isolate IP rate guard (8 requests per minute). It is best-effort across Cloudflare isolates, not a globally coordinated quota. For strict global enforcement, add a Durable Object or Cloudflare Rate Limiting binding with a real provisioned namespace.
- BaseplateStud is allowlisted because it was supplied, but it is a surface texture, not a particle sprite. Prefer the other six keys for particle layers.
- The integration is VFX-only. No audio, animation, or combat execution is generated by this endpoint.
