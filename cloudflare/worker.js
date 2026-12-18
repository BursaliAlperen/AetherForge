// AetherForge Gemini AI Gateway — Cloudflare Workers
// Secrets: GEMINI_API_KEY, AETHERFORGE_BRIDGE_TOKEN
// Deploy: npx wrangler secret put GEMINI_API_KEY
//         npx wrangler secret put AETHERFORGE_BRIDGE_TOKEN
//         npx wrangler deploy
const TYPES = ["Beam", "Crater", "Fireball", "Shockwave", "Flame Rain", "Aura"];

const schema = {
  type: "OBJECT",
  properties: {
    effectType: { type: "STRING", enum: TYPES },
    colorRGB: { type: "ARRAY", items: { type: "INTEGER" }, minItems: 3, maxItems: 3 },
    scale: { type: "NUMBER" },
    particleCount: { type: "INTEGER" },
    visualLayers: { type: "ARRAY", items: { type: "STRING" }, minItems: 2, maxItems: 5 },
    designNotes: { type: "STRING" }
  },
  required: ["effectType", "colorRGB", "scale", "particleCount", "visualLayers", "designNotes"]
};

function json(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "content-type": "application/json; charset=utf-8", "cache-control": "no-store" }
  });
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (request.method === "GET" && url.pathname === "/health") {
      return json({ ok: true, service: "AetherForge Gemini Gateway", provider: "Google Gemini", configured: Boolean(env.GEMINI_API_KEY && env.AETHERFORGE_BRIDGE_TOKEN) });
    }
    if (request.method !== "POST" || url.pathname !== "/v1/generate") {
      return json({ ok: false, error: "Not found" }, 404);
    }
    if (!env.GEMINI_API_KEY || !env.AETHERFORGE_BRIDGE_TOKEN) {
      return json({ ok: false, error: "Gateway secrets are not configured" }, 503);
    }
    if (request.headers.get("x-aetherforge-token") !== env.AETHERFORGE_BRIDGE_TOKEN) {
      return json({ ok: false, error: "Unauthorized" }, 401);
    }

    let input;
    try { input = await request.json(); } catch { return json({ ok: false, error: "Invalid JSON" }, 400); }
    const prompt = typeof input.prompt === "string" ? input.prompt.trim() : "";
    const selectedType = TYPES.includes(input.selectedType) ? input.selectedType : "Fireball";
    if (prompt.length < 3 || prompt.length > 500) {
      return json({ ok: false, error: "Prompt must be 3–500 characters" }, 400);
    }

    const model = env.GEMINI_MODEL || "gemini-3.8-flash";
    const instruction = [
      "You are AetherForge, an expert Roblox anime VFX technical art director.",
      "Turn the user's effect idea into a concise, buildable Roblox VFX design specification.",
      "Choose exactly one effectType from the schema. Respect the requested structure unless the prompt clearly asks for another.",
      "Use distinct visual layers and geometry appropriate to the effect: Beam uses attachments/Beam; Crater uses terrain-like rock rim; Fireball is a projectile; Shockwave expands outward; Flame Rain is falling projectiles; Aura surrounds a character.",
      "Do not output code, asset IDs, URLs, or unsupported Roblox classes.",
      "colorRGB must contain three integers 0–255. scale must be 0.25–4. particleCount must be 8–80.",
      "visualLayers must be 2–5 short, concrete layer names. designNotes must be under 180 characters.",
      "Selected structure: " + selectedType,
      "User prompt: " + prompt
    ].join("\n");

    let upstream;
    try {
      upstream = await fetch("https://generativelanguage.googleapis.com/v1beta/models/" + encodeURIComponent(model) + ":generateContent", {
        method: "POST",
        headers: { "content-type": "application/json", "x-goog-api-key": env.GEMINI_API_KEY },
        body: JSON.stringify({
          contents: [{ role: "user", parts: [{ text: instruction }] }],
          generationConfig: { temperature: 0.35, maxOutputTokens: 500, responseMimeType: "application/json", responseSchema: schema }
        })
      });
    } catch {
      return json({ ok: false, error: "Gemini network request failed" }, 502);
    }
    if (!upstream.ok) {
      const detail = (await upstream.text()).slice(0, 500);
      return json({ ok: false, error: "Gemini API returned " + upstream.status, detail }, 502);
    }

    let payload;
    try { payload = await upstream.json(); } catch { return json({ ok: false, error: "Gemini returned invalid JSON" }, 502); }
    const text = payload?.candidates?.[0]?.content?.parts?.map(p => p.text || "").join("") || "";
    let spec;
    try { spec = JSON.parse(text); } catch { return json({ ok: false, error: "Gemini response was not valid structured JSON" }, 502); }

    if (!TYPES.includes(spec.effectType)) spec.effectType = selectedType;
    if (!Array.isArray(spec.colorRGB) || spec.colorRGB.length !== 3) spec.colorRGB = [255, 105, 35];
    spec.colorRGB = spec.colorRGB.map(n => Math.max(0, Math.min(255, Math.round(Number(n) || 0))));
    spec.scale = Math.max(0.25, Math.min(4, Number(spec.scale) || 1));
    spec.particleCount = Math.max(8, Math.min(80, Math.round(Number(spec.particleCount) || 30)));
    spec.visualLayers = Array.isArray(spec.visualLayers) ? spec.visualLayers.slice(0, 5).map(x => String(x).slice(0, 50)) : ["Core", "Particle layer"];
    spec.designNotes = String(spec.designNotes || "").slice(0, 180);
    return json({ ok: true, provider: "Google Gemini", model, spec });
  }
};
