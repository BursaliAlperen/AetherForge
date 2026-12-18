# AetherForge Roblox Studio + Gemini AI integration

## 1. Add the two Roblox scripts

1. Create a **Script** in `ServerScriptService` named `AetherForgeGitHub.server.lua` and paste [the server bridge](../roblox/AetherForgeGitHub.server.lua).
2. Create a **LocalScript** in `StarterPlayer > StarterPlayerScripts` named `AetherForgeGitHub.client.lua` and paste [the client UI](../roblox/AetherForgeGitHub.client.lua).

Enable **Allow HTTP Requests** in Experience Settings > Security.

## 2. Deploy the Gemini gateway

The repository includes a Cloudflare Worker in [cloudflare/worker.js](../cloudflare/worker.js) and its Wrangler config.

1. Create a Google Gemini API key in [Google AI Studio](https://aistudio.google.com/apikey).
2. Deploy the Worker from the `cloudflare/` directory using Wrangler:
   ```bash
   npx wrangler secret put GEMINI_API_KEY
   npx wrangler secret put AETHERFORGE_BRIDGE_TOKEN
   npx wrangler deploy
   ```
   Enter the Gemini key for the first secret. For the second, use a long random token (at least 32 random characters). Do not commit either secret to GitHub.
3. Copy the deployed Worker URL. Its routes are `GET /health` and `POST /v1/generate`.
4. In the Roblox **server Script only**, replace `AI_ENDPOINT` with `https://YOUR-WORKER.workers.dev/v1/generate` and `BRIDGE_TOKEN` with the exact same random token entered for the Worker secret. Never put these values in the LocalScript.
5. Publish and test in a private Roblox experience.

The Worker calls Google's Gemini `generateContent` endpoint using the `GEMINI_API_KEY` secret and requests JSON output. The default model is `gemini-3.8-flash`; change `GEMINI_MODEL` in `cloudflare/wrangler.toml` if needed.

## 3. What the AI does

- The Roblox client sends the prompt and selected structure to a server RemoteFunction.
- The Roblox server calls the Worker; the API key remains in Cloudflare.
- Gemini returns a constrained JSON design: effect type, RGB palette, scale, particle count, visual layer names, and short design notes.
- The server validates and clamps values before returning the spec to the client.
- The client uses the AI-selected effect type and palette for its preview and includes the design notes in the generated ModuleScript panel.

The geometry builders are still trusted Luau templates. Gemini does **not** return executable Luau, asset IDs, or arbitrary code. This is an AI-assisted design-spec pipeline, not an unrestricted code generator.

## 4. Current UI and fallback

The UI supports Beam, Crater, Fireball, Shockwave, Flame Rain, and Aura. If the Worker is not deployed or configured, the UI clearly reports the AI error and falls back to the local deterministic template. It must not label that fallback as AI output.

## 5. Security and limits

- Never place Gemini API keys in Roblox client scripts, GitHub, or a public manifest.
- Keep the shared bridge token in the server Script and Cloudflare Worker secret only.
- The Roblox server applies an 8-second per-player generation cooldown and validates the AI result.
- The Worker accepts prompts from 3 to 500 characters and validates the response schema.
- Gemini API usage may incur charges or be subject to free-tier quotas and rate limits. Check the current Google AI Studio plan before production use.
- GitHub remains data/source distribution only; no remote Luau is downloaded or executed.

## 6. Assets and testing status

The manifest contains 12 owner-supplied texture IDs, all marked unverified. Their availability, permissions, and flipbook layouts still need Studio testing. No Roblox Studio runtime test has been completed by this repository change.
