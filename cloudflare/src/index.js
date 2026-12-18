import { VFXJobs } from "../worker.js";
export { VFXJobs };

const ELEMENTS = [
  "FIRE","ICE","LIGHTNING","WATER","WIND","EARTH","VOID","SOLAR","LUNAR","PLASMA","SHADOW",
  "LIGHT","CRYSTAL","MAGMA","NATURE","BLOOD","GRAVITY","TIME","SPACE","SOUND","POISON",
  "METAL","SAND","STORM","SPIRIT","ARCANE","ASTRAL","DRAGON","PHOENIX","FROST","CURSE","COSMIC","AUTO"
];
const QUALITIES = ["High","Ultra","Extreme"];
const SLOTS = ["Z","X","C","V","B","M2"];
const KINDS = ["ParticleEmitter","Beam","Trail","NeonRing","CoreFlash"];
const TEXTURES = ["Smoke","Impact","Spark","Beam","BeamAlt","Inferno","BaseplateStud"];
const PROVIDER_BASE_URL = "https://bansos.gratis/v1";
const PROVIDER_MODEL = "deepseek-v4.1-flash-1017";
const CLOUDFLARE_MODEL = "@cf/zai-org/glm-4.7-flash";
const MODEL_HIGH = PROVIDER_MODEL;
const MODEL_ULTRA = PROVIDER_MODEL;
const MODEL_EXTREME = PROVIDER_MODEL;
const MAX_BODY_BYTES = 4096;
const RATE_WINDOW_MS = 60_000;
const RATE_MAX = 8;

const LAYER_SCHEMA = {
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
    offsetX: { type: "number", minimum: -30, maximum: 30 },
    offsetY: { type: "number", minimum: -30, maximum: 30 },
    offsetZ: { type: "number", minimum: -30, maximum: 30 },
    width0: { type: "number", minimum: 0.05, maximum: 30 },
    width1: { type: "number", minimum: 0.01, maximum: 20 },
    beamLength: { type: "number", minimum: 0, maximum: 80 },
    arcHeight: { type: "number", minimum: -30, maximum: 30 },
    delay: { type: "number", minimum: 0, maximum: 8 },
    drag: { type: "number", minimum: 0, maximum: 20 },
    spreadX: { type: "number", minimum: 0, maximum: 180 },
    spreadY: { type: "number", minimum: 0, maximum: 180 },
    rotation: { type: "number", minimum: -360, maximum: 360 },
  },
  required: ["name","kind","textureKey","lightEmission","lightInfluence","brightness","zOffset","emitCount","lifetime","speed","sizeStart","sizeEnd","rate","offsetX","offsetY","offsetZ","width0","width1","beamLength","arcHeight","delay","drag","spreadX","spreadY","rotation"],
  additionalProperties: false,
};
const OUTPUT_SCHEMA = {
  type: "object",
  properties: {
    element: { type: "string", enum: ELEMENTS },
    category: { type: "string", minLength: 2, maxLength: 48 },
    style: { type: "string", enum: ["Anime Stylized"] },
    quality: { type: "string", enum: QUALITIES },
    skills: {
      type: "array", minItems: 6, maxItems: 6,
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
          layers: { type: "array", minItems: 10, maxItems: 10, items: LAYER_SCHEMA },
        },
        required: ["slot","name","effectType","damage","cooldown","primaryColor","secondaryColor","layers"],
        additionalProperties: false,
      },
    },
  },
  required: ["element","category","style","quality","skills"],
  additionalProperties: false,
};
const RESPONSE_FORMAT = { type: "json_schema", schema: OUTPUT_SCHEMA };
const SINGLE_SKILL_SCHEMA = {
  type: "object",
  properties: {
    category: { type: "string", minLength: 2, maxLength: 48 },
    skill: OUTPUT_SCHEMA.properties.skills.items,
  },
  required: ["category","skill"],
  additionalProperties: false,
};


function json(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "content-type": "application/json; charset=utf-8", "cache-control": "no-store", "access-control-allow-origin": "*", "access-control-allow-methods": "GET, POST, OPTIONS", "access-control-allow-headers": "Content-Type" },
  });
}
function oneOf(value, values) {
  return typeof value === "string" && values.includes(value);
}
function clamp(value, min, max, fallback) {
  const n = typeof value === "number" ? value : Number(value);
  return Number.isFinite(n) ? Math.max(min, Math.min(max,n)) : fallback;
}
function cleanText(value, fallback, max) {
  if (typeof value !== "string") return fallback;
  const s = value.replace(/[\u0000-\u001f<>]/g,"").trim().slice(0,max);
  return s || fallback;
}
function hash(text) {
  let h = 2166136261;
  for (let i=0;i<text.length;i++) h = Math.imul(h ^ text.charCodeAt(i),16777619);
  return h >>> 0;
}
function seeded(seed, offset, min, max) {
  let x = (seed + Math.imul(offset + 1,0x9e3779b1)) >>> 0;
  x ^= x >>> 16; x = Math.imul(x,0x7feb352d); x ^= x >>> 15; x = Math.imul(x,0x846ca68b); x ^= x >>> 16;
  return min + ((x >>> 0) / 4294967295) * (max-min);
}
function fallbackTexture(element, kind, index) {
  if (kind === "Beam") return index % 2 ? "BeamAlt" : "Beam";
  if (kind === "Trail") return index % 2 ? "Spark" : "BeamAlt";
  if (kind === "NeonRing" || kind === "CoreFlash") return "Impact";
  if (["FIRE","MAGMA","PHOENIX","DRAGON"].includes(element)) return index % 3 ? "Spark" : "Inferno";
  if (["ICE","FROST","CRYSTAL"].includes(element)) return index % 2 ? "BeamAlt" : "Impact";
  if (["WATER","NATURE","POISON"].includes(element)) return index % 2 ? "Smoke" : "Spark";
  if (["VOID","SHADOW","CURSE","COSMIC"].includes(element)) return index % 2 ? "BeamAlt" : "Smoke";
  return index % 2 ? "Spark" : "Impact";
}
function repairLayer(raw, element, quality, prompt, slot, index) {
  const seed = hash(element + "|" + quality + "|" + prompt + "|" + slot + "|" + index);
  const v = raw && typeof raw === "object" ? raw : {};
  const kind = oneOf(v.kind,KINDS) ? v.kind : KINDS[seed % KINDS.length];
  const textureKey = oneOf(v.textureKey,TEXTURES) && v.textureKey !== "BaseplateStud" ? v.textureKey : fallbackTexture(element,kind,index);
  const q = quality === "High" ? 0.88 : quality === "Extreme" ? 1.28 : 1;
  return {
    name: cleanText(v.name,element + " " + slot + " Detail " + index,64),
    kind, textureKey,
    lightEmission: clamp(v.lightEmission,0,1,seeded(seed,1,0.65,1)),
    lightInfluence: clamp(v.lightInfluence,0,1,seeded(seed,2,0,0.25)),
    brightness: clamp(v.brightness,0.1,8,seeded(seed,3,2.5,7.5)),
    zOffset: clamp(v.zOffset,-10,10,seeded(seed,4,-1.5,1.5)),
    emitCount: Math.max(1,Math.round(clamp(v.emitCount,1,100,seeded(seed,5,5,28)))),
    lifetime: clamp(v.lifetime,0.05,10,seeded(seed,6,0.25,1.25)),
    speed: clamp(v.speed,0,100,seeded(seed,7,(kind==="CoreFlash"||kind==="NeonRing")?0:4,(kind==="CoreFlash"||kind==="NeonRing")?0:42)),
    sizeStart: clamp(v.sizeStart,0,50,seeded(seed,8,1,9)*q),
    sizeEnd: clamp(v.sizeEnd,0,50,seeded(seed,9,0.05,2.5)*q),
    rate: clamp(v.rate,0,1000,0),
    offsetX: clamp(v.offsetX,-30,30,seeded(seed,10,-5,5)),
    offsetY: clamp(v.offsetY,-30,30,seeded(seed,11,-3,9)),
    offsetZ: clamp(v.offsetZ,-30,30,seeded(seed,12,-5,5)),
    width0: clamp(v.width0,0.05,30,seeded(seed,13,1,8)),
    width1: clamp(v.width1,0.01,20,seeded(seed,14,0.1,2)),
    beamLength: clamp(v.beamLength,0,80,seeded(seed,15,8,36)),
    arcHeight: clamp(v.arcHeight,-30,30,seeded(seed,16,-6,10)),
    delay: clamp(v.delay,0,8,seeded(seed,17,0,0.45)),
    drag: clamp(v.drag,0,20,seeded(seed,18,0.5,4)),
    spreadX: clamp(v.spreadX,0,180,seeded(seed,19,20,90)),
    spreadY: clamp(v.spreadY,0,180,seeded(seed,20,18,80)),
    rotation: clamp(v.rotation,-360,360,seeded(seed,21,-180,180)),
  };
}
function extractObject(result) {
  if (result && typeof result === "object") {
    const r = result;
    if (r.response && typeof r.response === "object") return r.response;
    if (typeof r.response === "string") return JSON.parse(r.response.replace(/^\s*```(?:json)?\s*/i,"").replace(/\s*```\s*$/,""));
    const choices = r.choices;
    if (Array.isArray(choices) && choices[0] && typeof choices[0] === "object") {
      const msg = choices[0].message;
      if (typeof msg?.content === "string") return JSON.parse(msg.content.replace(/^\s*```(?:json)?\s*/i,"").replace(/\s*```\s*$/,""));
    }
    if (r.skills) return r;
  }
  if (typeof result === "string") return JSON.parse(result);
  throw new Error("Workers AI returned no JSON object");
}
function normalizeModel(raw, element, quality, prompt) {
  if (!raw || typeof raw !== "object") throw new Error("AI response is not an object");
  const root = raw;
  if (!Array.isArray(root.skills) || root.skills.length !== 6) throw new Error("AI must return six skills");
  const incoming = root.skills;
  const usedNames = new Set();
  const normalized = [];
  for (const slot of SLOTS) {
    const item = incoming.find(x => x && typeof x === "object" && x.slot === slot);
    if (!item) throw new Error("AI omitted skill slot " + slot);
    if (!Array.isArray(item.layers) || item.layers.length !== 10) throw new Error("AI skill " + slot + " must contain ten original layers");
    const baseName = cleanText(item.name,element + " " + slot + " Technique",48);
    const name = usedNames.has(baseName.toLowerCase()) ? baseName + " " + slot : baseName;
    usedNames.add(name.toLowerCase());
    const layers = item.layers.map((layer,index)=>repairLayer(layer,element,quality,prompt,slot,index+1));
    const signature = layers.map(l=>[l.kind,l.textureKey,Math.round(l.emitCount/3),Math.round(l.offsetX),Math.round(l.offsetY),Math.round(l.offsetZ),Math.round(l.rotation/30),Math.round(l.beamLength/5),Math.round(l.delay*10)].join(":")).join("|");
    if (normalized.some(s=>s.signature===signature)) throw new Error("AI returned duplicate VFX structures; retry for a distinct skill set");
    normalized.push({
      slot, name, signature,
      effectType: cleanText(item.effectType,"Original "+element+" Form",40),
      damage: clamp(item.damage,0,500,20),
      cooldown: clamp(item.cooldown,0.25,120,5),
      primaryColor: typeof item.primaryColor==="string" && /^#[0-9a-fA-F]{6}$/.test(item.primaryColor) ? item.primaryColor : "#FFFFFF",
      secondaryColor: typeof item.secondaryColor==="string" && /^#[0-9a-fA-F]{6}$/.test(item.secondaryColor) ? item.secondaryColor : "#B9C7FF",
      layers,
    });
  }
  const category = cleanText(root.category, "Original VFX", 48);
  return {element,category,style:"Anime Stylized",quality,skills:normalized.map(({signature,...skill})=>skill)};
}
function systemPrompt(body, singleSlot) {
  return [
    "You are the principal VFX technical artist and procedural spell designer for AetherForge Magic Lab.",
    "Design any kind of original Roblox VFX from the user's brief. Do not restrict output to elemental magic, fire, or a fixed list of VFX categories. This is not a library lookup and not a template recolor task.",
    "Automatically classify the brief into a concise category such as black hole, meteor rain, portal, slash, beam, aura, explosion, shield, summon, water creature, time distortion, or another category that best fits. Return that category in the category field.",
    "The prompt is limited to 100 characters. Interpret the exact visual request; do not force an elemental theme if the prompt does not ask for one. If element is AUTO, infer visual material, motion, palette, and shapes from the category and prompt. Element is only a palette/physics hint, never a category restriction.",
    "Return one valid JSON object only. No markdown or code fences. JSON contract: {category:string, skill:{slot:string,name:string,effectType:string,damage:number,cooldown:number,primaryColor:string,secondaryColor:string,layers:[10 layer objects]}}. Each layer object must include name,kind,textureKey,lightEmission,lightInfluence,brightness,zOffset,emitCount,lifetime,speed,sizeStart,sizeEnd,rate,offsetX,offsetY,offsetZ,width0,width1,beamLength,arcHeight,delay,drag,spreadX,spreadY,rotation. Use only the allowed values and numeric ranges described below.",
    singleSlot ? ("Generate exactly ONE skill for slot " + singleSlot + " with exactly ten original visual layers. This is one member of a six-skill set; invent a distinct silhouette and motion language.") : "Generate exactly six independently designed skills in slot order Z, X, C, V, B, M2. Each must have exactly ten original visual layers.",
    "Every skill must have a different silhouette, motion language, spatial layout, timing rhythm, and layer composition. Do not reuse the same layer sequence, counts, or effectType. Do not merely recolor another skill.",
    "Think through each skill as a designed visual event: anticipation, main shape, directional motion, secondary motion, energy contour, fragments, atmosphere, impact, residual particles, final accent. Choose and arrange those roles differently per skill; these are design considerations, not fixed layer presets.",
    "VFX ONLY. No sounds, animations, UI, combat code, damage scripts, or mesh models. Use only ParticleEmitter, Beam, Trail, NeonRing, CoreFlash.",
    "Use only verified texture keys: Smoke, Impact, Spark, Beam, BeamAlt, Inferno, BaseplateStud. Never output raw asset IDs. Do not use BaseplateStud as a particle sprite.",
    "Every layer must define all fields. emitCount must be an integer >= 1. Keep numeric values within the schema ranges.",
    "Design each layer's own 3D world-space offsetX/offsetY/offsetZ, rotation, spread, width, beamLength, arcHeight, delay and drag. Do not use a repeated radial layout. Arrange layers to create the exact requested silhouette and motion; every skill gets its own geometry and timing.",
    "Keep the art direction Anime Stylized: sharp readable silhouettes, layered glow, crisp high-contrast cores, controlled particles, intentional negative space, cohesive elemental palette.",
    "Requested element hint: "+body.element+". If AUTO, invent the visual identity from the prompt and category rather than defaulting to fire. Its identity must be unmistakable in physics and shapes, not just color.",
    "All supported elements: "+ELEMENTS.join(", ")+".",
    "Quality "+body.quality+": "+(body.quality==="High"?"clean efficient composition, moderate particle density":body.quality==="Ultra"?"dense multi-pass composition, refined motion and strong silhouettes":"extreme detail, carefully layered micro-particles, multiple spatial planes, premium anime impact design")+".",
    "Slot intent is loose guidance only: Z quick signature technique, X directional technique, C field/control, V defensive/spatial, B large construct, M2 ultimate. Invent a different visual concept for each slot.",
    "Element hint: "+body.element+". Quality: "+body.quality+". User brief: "+(body.prompt||"Create an original anime-stylized VFX concept."),
  ].join("\n");
}
async function generateDeepseek(env, body) {
  if (!env.BANSOS_API_KEY) throw new Error("BANSOS_API_KEY secret is not configured");
  const perSkillTokens = body.quality === "Extreme" ? 3000 : body.quality === "Ultra" ? 2600 : 2200;
  const generated = await Promise.all(SLOTS.map(async (slot) => {
    const response = await fetch(PROVIDER_BASE_URL + "/chat/completions", {
      method: "POST",
      headers: {
        "Authorization": "Bearer " + env.BANSOS_API_KEY,
        "Content-Type": "application/json",
        "Accept": "application/json",
      },
      body: JSON.stringify({
        model: PROVIDER_MODEL,
        messages: [
          { role: "system", content: systemPrompt(body, slot) },
          { role: "user", content: "Create only slot " + slot + " now. Return {category, skill} as valid JSON. Each layer must have original geometry and timing for this exact visual idea." }
        ],
        response_format: { type: "json_object" },
        max_tokens: perSkillTokens,
        temperature: 0.94,
        stream: false,
      }),
      signal: AbortSignal.timeout(110000),
    });
    const text = await response.text();
    let data;
    try { data = JSON.parse(text); } catch { throw new Error("DeepSeek API returned invalid JSON (HTTP " + response.status + ")"); }
    if (!response.ok) {
      const detail = data?.error?.message || data?.error || data?.message || ("HTTP " + response.status);
      throw new Error("DeepSeek API error: " + String(detail).slice(0, 350));
    }
    const parsed = extractObject(data);
    if (!parsed || typeof parsed !== "object" || !parsed.skill) throw new Error("DeepSeek omitted skill " + slot);
    return parsed;
  }));
  const category = cleanText(generated[0].category, "Original VFX", 48);
  const skills = generated.map((entry, index) => {
    if (!entry.skill || entry.skill.slot !== SLOTS[index]) throw new Error("DeepSeek returned an invalid slot for " + SLOTS[index]);
    return entry.skill;
  });
  const result = normalizeModel({ category, skills }, body.element, body.quality, body.prompt || "");
  result.providerUsed = "deepseek";
  return result;
}

async function generateCloudflare(env, body) {
  if (!env.AI || typeof env.AI.run !== "function") throw new Error("Cloudflare Workers AI binding is unavailable");
  const perSkillTokens = body.quality === "Extreme" ? 3000 : body.quality === "Ultra" ? 2600 : 2200;
  const generated = await Promise.all(SLOTS.map(async (slot) => {
    const output = await env.AI.run(CLOUDFLARE_MODEL, {
      messages: [
        { role: "system", content: systemPrompt(body, slot) },
        { role: "user", content: "Create only slot " + slot + " now. Return {category, skill} as valid JSON. Each layer must have original geometry and timing for this exact visual idea." }
      ],
      response_format: { type: "json_object" },
      max_tokens: perSkillTokens,
      temperature: 0.94,
    });
    const parsed = extractObject(output);
    if (!parsed || typeof parsed !== "object" || !parsed.skill) throw new Error("Cloudflare AI omitted skill " + slot);
    return parsed;
  }));
  const category = cleanText(generated[0].category, "Original VFX", 48);
  const skills = generated.map((entry, index) => {
    if (!entry.skill || entry.skill.slot !== SLOTS[index]) throw new Error("Cloudflare AI returned an invalid slot for " + SLOTS[index]);
    return entry.skill;
  });
  const result = normalizeModel({ category, skills }, body.element, body.quality, body.prompt || "");
  result.providerUsed = "cloudflare";
  return result;
}

async function generate(env, body) {
  const requested = body.provider === "DEEPSEEK" ? "DEEPSEEK" : "AUTO";
  if (requested === "DEEPSEEK") return generateDeepseek(env, body);
  let cloudflareError = null;
  try {
    return await generateCloudflare(env, body);
  } catch (error) {
    cloudflareError = String(error).slice(0, 300);
  }
  if (!env.BANSOS_API_KEY) {
    throw new Error("Cloudflare AI failed and DeepSeek fallback key is not configured. Cloudflare: " + cloudflareError);
  }
  const fallback = await generateDeepseek(env, body);
  fallback.fallbackReason = cloudflareError;
  return fallback;
}
async function rateAllowed(env, ip) {
  if (!env.JOBS) return false;
  const ipStub = env.JOBS.get(env.JOBS.idFromName("rate:" + ip));
  const ipResponse = await ipStub.fetch("https://aetherforge-jobs/rate", { method: "POST" });
  if (!ipResponse.ok || (await ipResponse.json()).allowed !== true) return false;
  const globalStub = env.JOBS.get(env.JOBS.idFromName("global:daily"));
  const globalResponse = await globalStub.fetch("https://aetherforge-jobs/global", { method: "POST" });
  if (!globalResponse.ok || (await globalResponse.json()).allowed !== true) return false;
  return true;
}
export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (request.method==="GET" && url.pathname==="/health") {
      return json({status:"ok",service:"AetherForge Magic Lab",provider:"Cloudflare AUTO + DeepSeek fallback",configured:Boolean(env.AI)||Boolean(env.BANSOS_API_KEY),cloudflareReady:Boolean(env.AI),deepseekReady:Boolean(env.BANSOS_API_KEY),models:{cloudflare:CLOUDFLARE_MODEL,deepseek:PROVIDER_MODEL},supportedElements:ELEMENTS.length});
    }
    if (request.method==="OPTIONS") return new Response(null,{status:204,headers:{"access-control-allow-origin":"*","access-control-allow-methods":"GET, POST, OPTIONS","access-control-allow-headers":"Content-Type"}});
    if (request.method!=="POST" || url.pathname!=="/generate-skill") return json({error:"Not found"},404);
    const len = Number(request.headers.get("Content-Length")||0);
    if (len>MAX_BODY_BYTES) return json({error:"Request body too large"},413);
    const ip = request.headers.get("CF-Connecting-IP")||"unknown";
    try { if (!await rateAllowed(env,ip)) return json({error:"Rate limit exceeded"},429); }
    catch { return json({error:"Rate limiter unavailable"},503); }
    let raw;
    try { raw=await request.text(); } catch { return json({error:"Could not read request"},400); }
    if (new TextEncoder().encode(raw).byteLength>MAX_BODY_BYTES) return json({error:"Request body too large"},413);
    let input;
    try { input=JSON.parse(raw); } catch { return json({error:"Invalid JSON"},400); }
    if (!input || typeof input!=="object") return json({error:"Expected JSON object"},400);
    const body=input;
    if (body.element!==undefined && body.element!=="AUTO" && !oneOf(body.element,ELEMENTS)) return json({error:"Invalid element",allowed:ELEMENTS},400);
    if (!oneOf(body.quality,QUALITIES)) return json({error:"Invalid quality",allowed:QUALITIES},400);
    if (body.prompt!==undefined && (typeof body.prompt!=="string" || body.prompt.length>100)) return json({error:"prompt must be a string up to 100 characters"},400);
    const requestBody = {
      element:body.element || "AUTO", quality:body.quality,
      prompt:typeof body.prompt==="string" ? body.prompt.replace(/[\u0000-\u001f]/g," ").trim() : undefined,
      provider:body.provider==="DEEPSEEK" ? "DEEPSEEK" : "AUTO",
    };
    try {
      const result=await generate(env,requestBody);
      return json(result);
    } catch (error) {
      const detail = String(error).slice(0, 500);
      const quotaExhausted = /used up your daily free allocation|daily free allocation|neurons|quota|rate limit|insufficient balance/i.test(detail);
      return json({
        error: quotaExhausted ? "External AI provider quota exhausted" : "External AI generation failed; no local fallback is enabled",
        detail,
        provider: "Cloudflare AUTO + DeepSeek fallback"
      }, quotaExhausted ? 429 : 502);
    }
  }
};
