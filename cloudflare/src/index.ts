import legacyWorker, { VFXJobs } from "../worker.js";
export { VFXJobs };

export interface Env {
  AI: {
    run(model: string, input: Record<string, unknown>): Promise<unknown>;
  };
  AETHERFORGE_SECRET: string;
  // Optional BYOK slot for a future external provider. Workers AI binding does not need this.
  AI_API_KEY?: string;
  AI_MODEL_HIGH?: string;
  AI_MODEL_ULTRA?: string;
  AI_MODEL_EXTREME?: string;
}

type ElementName = "EARTH" | "FIRE" | "ICE" | "LIGHTNING" | "VOID" | "WATER" | "WIND";
type Quality = "High" | "Ultra" | "Extreme";
type Slot = "Z" | "X" | "C" | "V" | "B" | "M2";
type LayerKind = "ParticleEmitter" | "Beam" | "Trail" | "NeonRing" | "CoreFlash";
type TextureKey = "Smoke" | "Impact" | "Spark" | "Beam" | "BeamAlt" | "Inferno" | "BaseplateStud";

interface Layer {
  name: string;
  kind: LayerKind;
  textureKey: TextureKey;
  lightEmission: number;
  lightInfluence: number;
  brightness: number;
  zOffset: number;
  emitCount: number;
  lifetime: number;
  speed: number;
  sizeStart: number;
  sizeEnd: number;
  rate: number;
}
interface Skill {
  slot: Slot;
  name: string;
  effectType: string;
  damage: number;
  cooldown: number;
  primaryColor: string;
  secondaryColor: string;
  layers: Layer[];
}
interface GenerateBody {
  element: ElementName;
  quality: Quality;
  prompt?: string;
}

const ELEMENTS: ElementName[] = ["EARTH", "FIRE", "ICE", "LIGHTNING", "VOID", "WATER", "WIND"];
const QUALITIES: Quality[] = ["High", "Ultra", "Extreme"];
const SLOTS: Slot[] = ["Z", "X", "C", "V", "B", "M2"];
const KINDS: LayerKind[] = ["ParticleEmitter", "Beam", "Trail", "NeonRing", "CoreFlash"];
const TEXTURES: TextureKey[] = ["Smoke", "Impact", "Spark", "Beam", "BeamAlt", "Inferno", "BaseplateStud"];
const MODEL_HIGH = "@cf/meta/llama-3.1-8b-instruct";
const MODEL_ULTRA = "@cf/meta/llama-3.3-70b-instruct-fp8-fast";
const MODEL_EXTREME = "@cf/meta/llama-3.3-70b-instruct-fp8-fast";
const MAX_BODY_BYTES = 4096;
const RATE_WINDOW_MS = 60_000;
const RATE_MAX = 8;

// Per-isolate guard. This is intentionally a best-effort burst limiter; use a Durable Object
// or Cloudflare Rate Limiting binding for a strict account-wide quota across all isolates.
const requestBuckets = new Map<string, { start: number; count: number }>();

const PALETTES: Record<ElementName, [string, string]> = {
  EARTH: ["#B87943", "#F2D19B"],
  FIRE: ["#FF542E", "#FFD166"],
  ICE: ["#66D9FF", "#E9FAFF"],
  LIGHTNING: ["#B58CFF", "#F6F0FF"],
  VOID: ["#542B87", "#D9B8FF"],
  WATER: ["#238DFF", "#A8F2FF"],
  WIND: ["#58DDB4", "#E1FFF5"],
};


const LAYER_JSON_SCHEMA = {
  type: "object",
  properties: {
    name: { type: "string", minLength: 1, maxLength: 64 },
    kind: { type: "string", enum: KINDS },
    textureKey: { type: "string", enum: TEXTURES },
    lightEmission: { type: "number", minimum: 0, maximum: 1 },
    lightInfluence: { type: "number", minimum: 0, maximum: 1 },
    brightness: { type: "number", minimum: 0.1, maximum: 8 },
    zOffset: { type: "number", minimum: -10, maximum: 10 },
    emitCount: { type: "integer", minimum: 1, maximum: 100 },
    lifetime: { type: "number", minimum: 0.05, maximum: 10 },
    speed: { type: "number", minimum: 0, maximum: 100 },
    sizeStart: { type: "number", minimum: 0, maximum: 50 },
    sizeEnd: { type: "number", minimum: 0, maximum: 50 },
    rate: { type: "number", minimum: 0, maximum: 1000 },
  },
  required: ["name", "kind", "textureKey", "lightEmission", "lightInfluence", "brightness", "zOffset", "emitCount", "lifetime", "speed", "sizeStart", "sizeEnd", "rate"],
  additionalProperties: false,
};

const OUTPUT_JSON_SCHEMA = {
  type: "object",
  properties: {
    element: { type: "string", enum: ELEMENTS },
    style: { type: "string", enum: ["Anime Stylized"] },
    quality: { type: "string", enum: QUALITIES },
    skills: {
      type: "array",
      minItems: 6,
      maxItems: 6,
      items: {
        type: "object",
        properties: {
          slot: { type: "string", enum: SLOTS },
          name: { type: "string", minLength: 1, maxLength: 48 },
          effectType: { type: "string", minLength: 1, maxLength: 40 },
          damage: { type: "number", minimum: 0, maximum: 500 },
          cooldown: { type: "number", minimum: 0.25, maximum: 120 },
          primaryColor: { type: "string", pattern: "^#[0-9A-Fa-f]{6}$" },
          secondaryColor: { type: "string", pattern: "^#[0-9A-Fa-f]{6}$" },
          layers: { type: "array", minItems: 10, maxItems: 10, items: LAYER_JSON_SCHEMA },
        },
        required: ["slot", "name", "effectType", "damage", "cooldown", "primaryColor", "secondaryColor", "layers"],
        additionalProperties: false,
      },
    },
  },
  required: ["element", "style", "quality", "skills"],
  additionalProperties: false,
};

const RESPONSE_FORMAT = {
  type: "json_schema",
  json_schema: {
    name: "aetherforge_magic_skill_pack",
    strict: true,
    schema: OUTPUT_JSON_SCHEMA,
  },
};

const SLOT_DESIGNS: Array<{ slot: Slot; name: string; type: string; damage: number; cooldown: number }> = [
  { slot: "Z", name: "Opening Pulse", type: "Projectile", damage: 18, cooldown: 4 },
  { slot: "X", name: "Rising Breaker", type: "RisingBurst", damage: 24, cooldown: 7 },
  { slot: "C", name: "Spiral Lance", type: "PiercingBeam", damage: 30, cooldown: 9 },
  { slot: "V", name: "Dominion Field", type: "AreaField", damage: 34, cooldown: 12 },
  { slot: "B", name: "Cataclysm", type: "ImpactDetonation", damage: 48, cooldown: 18 },
  { slot: "M2", name: "Arcane Finale", type: "UltimateBurst", damage: 65, cooldown: 28 },
];

const LAYER_BLUEPRINTS: Array<{ name: string; kind: LayerKind; textureKey: TextureKey; emit: number; life: number; speed: number; start: number; end: number; rate: number }> = [
  { name: "Ambient silhouette", kind: "ParticleEmitter", textureKey: "Smoke", emit: 8, life: 0.9, speed: 2, start: 3.2, end: 8.5, rate: 0 },
  { name: "Primary energy body", kind: "ParticleEmitter", textureKey: "Inferno", emit: 12, life: 0.55, speed: 12, start: 2.4, end: 0.2, rate: 0 },
  { name: "Inner hot core", kind: "CoreFlash", textureKey: "Impact", emit: 1, life: 0.22, speed: 0, start: 5.5, end: 0.1, rate: 0 },
  { name: "Outer contour ring", kind: "NeonRing", textureKey: "Impact", emit: 1, life: 0.6, speed: 0, start: 2.2, end: 12, rate: 0 },
  { name: "Directional streaks", kind: "Trail", textureKey: "BeamAlt", emit: 10, life: 0.42, speed: 18, start: 0.8, end: 0.05, rate: 0 },
  { name: "Parallel energy line", kind: "Beam", textureKey: "Beam", emit: 1, life: 0.35, speed: 0, start: 1.4, end: 0.1, rate: 0 },
  { name: "Secondary wisps", kind: "ParticleEmitter", textureKey: "Smoke", emit: 10, life: 0.8, speed: 5, start: 1.4, end: 4.8, rate: 0 },
  { name: "Micro sparks", kind: "ParticleEmitter", textureKey: "Spark", emit: 18, life: 0.3, speed: 22, start: 0.45, end: 0.02, rate: 0 },
  { name: "Impact fragments", kind: "ParticleEmitter", textureKey: "Impact", emit: 7, life: 0.5, speed: 14, start: 1.1, end: 0.1, rate: 0 },
  { name: "Finishing flare", kind: "CoreFlash", textureKey: "Inferno", emit: 1, life: 0.3, speed: 0, start: 3.4, end: 0.05, rate: 0 },
];

function json(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "content-type": "application/json; charset=utf-8", "cache-control": "no-store" },
  });
}

function safeEqual(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i += 1) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

function isOneOf<T extends string>(value: unknown, values: readonly T[]): value is T {
  return typeof value === "string" && values.includes(value as T);
}

function clamp(value: unknown, min: number, max: number, fallback: number): number {
  const numberValue = typeof value === "number" ? value : Number(value);
  return Number.isFinite(numberValue) ? Math.max(min, Math.min(max, numberValue)) : fallback;
}

function cleanText(value: unknown, fallback: string, max = 48): string {
  if (typeof value !== "string") return fallback;
  const cleaned = value.replace(/[\u0000-\u001f<>]/g, "").trim().slice(0, max);
  return cleaned || fallback;
}

function rateAllowed(ip: string, now: number): boolean {
  const current = requestBuckets.get(ip);
  if (!current || now - current.start >= RATE_WINDOW_MS) {
    requestBuckets.set(ip, { start: now, count: 1 });
    if (requestBuckets.size > 1000) {
      for (const [key, value] of requestBuckets) {
        if (now - value.start >= RATE_WINDOW_MS) requestBuckets.delete(key);
      }
    }
    return true;
  }
  if (current.count >= RATE_MAX) return false;
  current.count += 1;
  return true;
}

function fallbackLayer(element: ElementName, skillIndex: number, layerIndex: number, quality: Quality): Layer {
  const base = LAYER_BLUEPRINTS[layerIndex];
  const scale = quality === "High" ? 0.82 : quality === "Extreme" ? 1.22 : 1;
  const elementTexture: TextureKey = element === "FIRE" ? "Inferno" : element === "ICE" ? "BeamAlt" : element === "LIGHTNING" ? "Beam" : element === "EARTH" ? "Impact" : element === "WATER" ? "Smoke" : element === "WIND" ? "Spark" : "BeamAlt";
  const textureKey = layerIndex === 0 || layerIndex === 6 ? (element === "VOID" ? "BeamAlt" : base.textureKey) : layerIndex === 1 || layerIndex === 9 ? elementTexture : base.textureKey;
  return {
    name: base.name,
    kind: base.kind,
    textureKey,
    lightEmission: clamp(0.65 + (layerIndex % 4) * 0.08, 0, 1, 0.8),
    lightInfluence: clamp(0.1 + (layerIndex % 3) * 0.12, 0, 1, 0.2),
    brightness: clamp(1.1 + (skillIndex * 0.12) + (layerIndex % 3) * 0.18, 0.1, 8, 1.5),
    zOffset: (layerIndex - 4) * 0.08,
    emitCount: Math.max(1, Math.round(base.emit * scale)),
    lifetime: clamp(base.life * (skillIndex === 5 ? 1.18 : 1), 0.05, 10, 0.5),
    speed: clamp(base.speed * (skillIndex === 0 ? 0.85 : 1 + skillIndex * 0.06), 0, 100, 5),
    sizeStart: clamp(base.start * scale, 0, 50, 1),
    sizeEnd: clamp(base.end * scale, 0, 50, 0.1),
    rate: base.rate,
  };
}

function deterministicFallback(element: ElementName, quality: Quality) {
  const [primaryColor, secondaryColor] = PALETTES[element];
  return {
    element,
    style: "Anime Stylized" as const,
    quality,
    skills: SLOT_DESIGNS.map((design, skillIndex) => ({
      slot: design.slot,
      name: design.name,
      effectType: design.type,
      damage: design.damage,
      cooldown: design.cooldown,
      layers: LAYER_BLUEPRINTS.map((_, layerIndex) => fallbackLayer(element, skillIndex, layerIndex, quality)),
      primaryColor,
      secondaryColor,
    })),
  };
}

function extractModelObject(result: unknown): unknown {
  if (result && typeof result === "object") {
    const record = result as Record<string, unknown>;
    if (record.response && typeof record.response === "object") return record.response;
    if (record.response && typeof record.response === "string") {
      const content = record.response.replace(/^\s*```(?:json)?\s*/i, "").replace(/\s*```\s*$/, "");
      return JSON.parse(content);
    }
    const choices = record.choices;
    if (Array.isArray(choices) && choices[0] && typeof choices[0] === "object") {
      const message = (choices[0] as Record<string, unknown>).message as Record<string, unknown> | undefined;
      const content = message?.content;
      if (typeof content === "string") return JSON.parse(content.replace(/^\s*```(?:json)?/i, "").replace(/```\s*$/, ""));
    }
    if (record.skills) return record;
  }
  if (typeof result === "string") return JSON.parse(result);
  throw new Error("AI response did not contain JSON");
}

function normalizeLayer(raw: unknown, fallback: Layer): Layer {
  if (!raw || typeof raw !== "object") return fallback;
  const value = raw as Record<string, unknown>;
  const textureKey = isOneOf(value.textureKey, TEXTURES) ? value.textureKey : fallback.textureKey;
  const kind = isOneOf(value.kind, KINDS) ? value.kind : fallback.kind;
  return {
    name: cleanText(value.name, fallback.name, 64),
    kind,
    textureKey,
    lightEmission: clamp(value.lightEmission, 0, 1, fallback.lightEmission),
    lightInfluence: clamp(value.lightInfluence, 0, 1, fallback.lightInfluence),
    brightness: clamp(value.brightness, 0.1, 8, fallback.brightness),
    zOffset: clamp(value.zOffset, -10, 10, fallback.zOffset),
    emitCount: Math.max(1, Math.round(clamp(value.emitCount, 1, 100, fallback.emitCount))),
    lifetime: clamp(value.lifetime, 0.05, 10, fallback.lifetime),
    speed: clamp(value.speed, 0, 100, fallback.speed),
    sizeStart: clamp(value.sizeStart, 0, 50, fallback.sizeStart),
    sizeEnd: clamp(value.sizeEnd, 0, 50, fallback.sizeEnd),
    rate: clamp(value.rate, 0, 1000, fallback.rate),
  };
}

function normalizeModel(raw: unknown, element: ElementName, quality: Quality) {
  const fallback = deterministicFallback(element, quality);
  if (!raw || typeof raw !== "object") return fallback;
  const root = raw as Record<string, unknown>;
  if (!Array.isArray(root.skills)) return fallback;
  const incoming = root.skills as unknown[];
  const skills = fallback.skills.map((baseSkill, index) => {
    const found = incoming.find((entry) => entry && typeof entry === "object" && (entry as Record<string, unknown>).slot === baseSkill.slot);
    if (!found || typeof found !== "object") return baseSkill;
    const item = found as Record<string, unknown>;
    const rawLayers = Array.isArray(item.layers) ? item.layers : [];
    const layers = LAYER_BLUEPRINTS.map((_, layerIndex) => normalizeLayer(rawLayers[layerIndex], baseSkill.layers[layerIndex]));
    const primaryColor = typeof item.primaryColor === "string" && /^#[0-9a-fA-F]{6}$/.test(item.primaryColor) ? item.primaryColor : baseSkill.primaryColor;
    const secondaryColor = typeof item.secondaryColor === "string" && /^#[0-9a-fA-F]{6}$/.test(item.secondaryColor) ? item.secondaryColor : baseSkill.secondaryColor;
    return {
      slot: baseSkill.slot,
      name: cleanText(item.name, baseSkill.name, 48),
      effectType: cleanText(item.effectType, baseSkill.effectType, 40),
      damage: clamp(item.damage, 0, 500, baseSkill.damage),
      cooldown: clamp(item.cooldown, 0.25, 120, baseSkill.cooldown),
      primaryColor,
      secondaryColor,
      layers,
    };
  });
  return { element, style: "Anime Stylized" as const, quality, skills };
}

function systemPrompt(element: ElementName, quality: Quality, userPrompt: string): string {
  return [
    "You are AetherForge Magic Lab, a senior anime-stylized Roblox VFX designer.",
    "Return one valid JSON object only. No markdown and no explanation.",
    "Generate exactly six unique skills in slots Z, X, C, V, B, M2, in that order.",
    "Every skill must have exactly ten meaningful visual layers, ordered from atmosphere to finishing accent.",
    "VFX ONLY: no sounds, no animations, no scripts, no gameplay logic. Use only 2D ParticleEmitter, Beam, Trail, NeonRing and CoreFlash layer kinds.",
    "Keep one cohesive Anime Stylized art direction and one coherent elemental palette across all six skills.",
    "Use only these textureKey values: Smoke, Impact, Spark, Beam, BeamAlt, Inferno, BaseplateStud. Never return asset IDs.",
    "Every layer must include every numeric field. emitCount must be an integer from 1 to 100; never use zero. Keep all numeric values within normal Roblox ranges.",
    "Use hex colors such as #FF6A22. Make each skill visually distinct, not six recolors of the same effect.",
    "The required JSON shape is {element,style,quality,skills:[{slot,name,effectType,damage,cooldown,primaryColor,secondaryColor,layers:[{name,kind,textureKey,lightEmission,lightInfluence,brightness,zOffset,emitCount,lifetime,speed,sizeStart,sizeEnd,rate}]}]}.",
    "element must be " + element + "; style must be Anime Stylized; quality must be " + quality + ".",
    "Quality level: " + quality + ".",
    "User design brief: " + userPrompt,
  ].join("\n");
}

async function generate(env: Env, body: GenerateBody) {
  const fallback = deterministicFallback(body.element, body.quality);
  try {
    const model = body.quality === "High" ? (env.AI_MODEL_HIGH || MODEL_HIGH) : body.quality === "Extreme" ? (env.AI_MODEL_EXTREME || MODEL_EXTREME) : (env.AI_MODEL_ULTRA || MODEL_ULTRA);
    const result = await env.AI.run(model, {
      messages: [
        { role: "system", content: systemPrompt(body.element, body.quality, body.prompt || "Create six distinct elemental combat VFX skills.") },
        { role: "user", content: "Create the complete skill set now. Output JSON only." },
      ],
      response_format: RESPONSE_FORMAT,
      max_tokens: body.quality === "Extreme" ? 7000 : body.quality === "Ultra" ? 6000 : 4500,
      temperature: 0.75,
    });
    const parsed = extractModelObject(result);
    return normalizeModel(parsed, body.element, body.quality);
  } catch {
    return fallback;
  }
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);
    if (url.pathname.startsWith("/v1/")) return legacyWorker.fetch(request, env);
    if (request.method === "GET" && url.pathname === "/health") {
      return json({ ok: true, status: "ok", service: "aetherforge-ai", provider: "Cloudflare Workers AI", configured: Boolean(env.AI), models: { High: env.AI_MODEL_HIGH || MODEL_HIGH, Ultra: env.AI_MODEL_ULTRA || MODEL_ULTRA, Extreme: env.AI_MODEL_EXTREME || MODEL_EXTREME }, aiBinding: Boolean(env.AI), time: new Date().toISOString() });
    }
    if (request.method === "OPTIONS") return new Response(null, { status: 204 });
    if (request.method !== "POST" || url.pathname !== "/generate-skill") {
      return json({ error: "Not found" }, 404);
    }

    const auth = request.headers.get("Authorization") || "";
    const supplied = auth.startsWith("Bearer ") ? auth.slice(7).trim() : "";
    if (!env.AETHERFORGE_SECRET || !supplied || !safeEqual(supplied, env.AETHERFORGE_SECRET)) {
      return json({ error: "Unauthorized" }, 401);
    }

    const lengthHeader = Number(request.headers.get("Content-Length") || 0);
    if (lengthHeader > MAX_BODY_BYTES) return json({ error: "Request body too large" }, 413);
    const ip = request.headers.get("CF-Connecting-IP") || "unknown";
    if (!rateAllowed(ip, Date.now())) return json({ error: "Rate limit exceeded. Try again in one minute." }, 429);

    let rawBody: string;
    try {
      rawBody = await request.text();
    } catch {
      return json({ error: "Could not read request body" }, 400);
    }
    if (new TextEncoder().encode(rawBody).byteLength > MAX_BODY_BYTES) return json({ error: "Request body too large" }, 413);

    let input: unknown;
    try {
      input = JSON.parse(rawBody);
    } catch {
      return json({ error: "Body must be valid JSON" }, 400);
    }
    if (!input || typeof input !== "object") return json({ error: "Body must be a JSON object" }, 400);
    const body = input as Record<string, unknown>;
    if (!isOneOf(body.element, ELEMENTS)) return json({ error: "Invalid element", allowed: ELEMENTS }, 400);
    if (!isOneOf(body.quality, QUALITIES)) return json({ error: "Invalid quality", allowed: QUALITIES }, 400);
    if (body.prompt !== undefined && (typeof body.prompt !== "string" || body.prompt.length > 1200)) {
      return json({ error: "prompt must be a string up to 1200 characters" }, 400);
    }

    const result = await generate(env, {
      element: body.element,
      quality: body.quality,
      prompt: typeof body.prompt === "string" ? body.prompt.replace(/[\u0000-\u001f]/g, " ").trim() : undefined,
    });
    return json(result);
  },
};
