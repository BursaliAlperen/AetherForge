import legacyWorker, { VFXJobs } from "../worker.js";
export { VFXJobs };

export interface Env {
  AI: { run(model: string, input: Record<string, unknown>): Promise<unknown> };
  JOBS?: DurableObjectNamespace;
  AETHERFORGE_SECRET: string;
  AI_API_KEY?: string;
  AI_MODEL_HIGH?: string;
  AI_MODEL_ULTRA?: string;
  AI_MODEL_EXTREME?: string;
}

type ElementName =
  | "FIRE" | "ICE" | "LIGHTNING" | "WATER" | "WIND" | "EARTH" | "VOID"
  | "SOLAR" | "LUNAR" | "PLASMA" | "SHADOW" | "LIGHT" | "CRYSTAL" | "MAGMA"
  | "NATURE" | "BLOOD" | "GRAVITY" | "TIME" | "SPACE" | "SOUND" | "POISON"
  | "METAL" | "SAND" | "STORM" | "SPIRIT" | "ARCANE" | "ASTRAL" | "DRAGON"
  | "PHOENIX" | "FROST" | "CURSE" | "COSMIC";
type Quality = "High" | "Ultra" | "Extreme";
type Slot = "Z" | "X" | "C" | "V" | "B" | "M2";
type LayerKind = "ParticleEmitter" | "Beam" | "Trail" | "NeonRing" | "CoreFlash";
type TextureKey = "Smoke" | "Impact" | "Spark" | "Beam" | "BeamAlt" | "Inferno" | "BaseplateStud";

interface Layer {
  name: string; kind: LayerKind; textureKey: TextureKey;
  lightEmission: number; lightInfluence: number; brightness: number; zOffset: number;
  emitCount: number; lifetime: number; speed: number; sizeStart: number; sizeEnd: number; rate: number;
}
interface Skill {
  slot: Slot; name: string; effectType: string; damage: number; cooldown: number;
  primaryColor: string; secondaryColor: string; layers: Layer[];
}
interface GenerateBody { element: ElementName; quality: Quality; prompt?: string; }

const ELEMENTS: ElementName[] = ["EARTH","FIRE","ICE","LIGHTNING","VOID","WATER","WIND"];
const QUALITIES: Quality[] = ["High","Ultra","Extreme"];
const SLOTS: Slot[] = ["Z","X","C","V","B","M2"];
const KINDS: LayerKind[] = ["ParticleEmitter","Beam","Trail","NeonRing","CoreFlash"];
const TEXTURES: TextureKey[] = ["Smoke","Impact","Spark","Beam","BeamAlt","Inferno","BaseplateStud"];
const MODEL_HIGH = "@cf/meta/llama-3.1-8b-instruct";
const MODEL_ULTRA = "@cf/meta/llama-3.3-70b-instruct-fp8-fast";
const MODEL_EXTREME = "@cf/meta/llama-3.3-70b-instruct-fp8-fast";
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
  },
  required: ["name","kind","textureKey","lightEmission","lightInfluence","brightness","zOffset","emitCount","lifetime","speed","sizeStart","sizeEnd","rate"],
  additionalProperties: false,
};
const OUTPUT_SCHEMA = {
  type: "object",
  properties: {
    element: { type: "string", enum: ELEMENTS },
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
  required: ["element","style","quality","skills"],
  additionalProperties: false,
};
const RESPONSE_FORMAT = { type: "json_schema", json_schema: OUTPUT_SCHEMA };

function json(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "content-type": "application/json; charset=utf-8", "cache-control": "no-store" },
  });
}
function safeEqual(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i=0;i<a.length;i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}
function oneOf<T extends string>(value: unknown, values: readonly T[]): value is T {
  return typeof value === "string" && values.includes(value as T);
}
function clamp(value: unknown, min: number, max: number, fallback: number): number {
  const n = typeof value === "number" ? value : Number(value);
  return Number.isFinite(n) ? Math.max(min, Math.min(max,n)) : fallback;
}
function cleanText(value: unknown, fallback: string, max: number): string {
  if (typeof value !== "string") return fallback;
  const s = value.replace(/[\u0000-\u001f<>]/g,"").trim().slice(0,max);
  return s || fallback;
}
function hash(text: string): number {
  let h = 2166136261;
  for (let i=0;i<text.length;i++) h = Math.imul(h ^ text.charCodeAt(i),16777619);
  return h >>> 0;
}
function seeded(seed: number, offset: number, min: number, max: number): number {
  let x = (seed + Math.imul(offset + 1, 0x9e3779b1)) >>> 0;
  x ^= x >>> 16; x = Math.imul(x,0x7feb352d); x ^= x >>> 15; x = Math.imul(x,0x846ca68b); x ^= x >>> 16;
  return min + ((x >>> 0) / 4294967295) * (max-min);
}
function fallbackTexture(element: ElementName, kind: LayerKind, index: number): TextureKey {
  if (kind === "Beam") return index % 2 ? "BeamAlt" : "Beam";
  if (kind === "Trail") return index % 2 ? "Spark" : "BeamAlt";
  if (kind === "NeonRing" || kind === "CoreFlash") return "Impact";
  if (element === "FIRE" || element === "MAGMA" || element === "PHOENIX" || element === "DRAGON") return index % 3 ? "Spark" : "Inferno";
  if (element === "ICE" || element === "FROST" || element === "CRYSTAL") return index % 2 ? "BeamAlt" : "Impact";
  if (element === "WATER" || element === "NATURE" || element === "POISON") return index % 2 ? "Smoke" : "Spark";
  if (element === "VOID" || element === "SHADOW" || element === "CURSE" || element === "COSMIC") return index % 2 ? "BeamAlt" : "Smoke";
  return index % 2 ? "Spark" : "Impact";
}
function repairLayer(raw: unknown, element: ElementName, quality: Quality, prompt: string, slot: Slot, index: number): Layer {
  const seed = hash(element + "|" + quality + "|" + prompt + "|" + slot + "|" + index);
  const v = raw && typeof raw === "object" ? raw as Record<string,unknown> : {};
  const kind = oneOf(v.kind,KINDS) ? v.kind : KINDS[seed % KINDS.length];
  const textureKey = oneOf(v.textureKey,TEXTURES) && v.textureKey !== "BaseplateStud"
    ? v.textureKey : fallbackTexture(element,kind,index);
  const q = quality === "High" ? 0.88 : quality === "Extreme" ? 1.28 : 1;
  return {
    name: cleanText(v.name, element + " " + slot + " Detail " + index,64),
    kind,
    textureKey,
    lightEmission: clamp(v.lightEmission,0,1,seeded(seed,1,0.65,1)),
    lightInfluence: clamp(v.lightInfluence,0,1,seeded(seed,2,0,0.25)),
    brightness: clamp(v.brightness,0.1,8,seeded(seed,3,2.5,7.5)),
    zOffset: clamp(v.zOffset,-10,10,seeded(seed,4,-1.5,1.5)),
    emitCount: Math.max(1,Math.round(clamp(v.emitCount,1,100,seeded(seed,5,5,28)))),
    lifetime: clamp(v.lifetime,0.05,10,seeded(seed,6,0.25,1.25)),
    speed: clamp(v.speed,0,100,seeded(seed,7,kind === "CoreFlash" || kind === "NeonRing" ? 0 : 4,kind === "CoreFlash" || kind === "NeonRing" ? 0 : 42)),
    sizeStart: clamp(v.sizeStart,0,50,seeded(seed,8,1,9)*q),
    sizeEnd: clamp(v.sizeEnd,0,50,seeded(seed,9,0.05,2.5)*q),
    rate: clamp(v.rate,0,1000,0),
  };
}
function extractObject(result: unknown): unknown {
  if (result && typeof result === "object") {
    const r = result as Record<string,unknown>;
    if (r.response && typeof r.response === "object") return r.response;
    if (typeof r.response === "string") return JSON.parse(r.response.replace(/^\s*```(?:json)?\s*/i,"").replace(/\s*```\s*$/,""));
    const choices = r.choices;
    if (Array.isArray(choices) && choices[0] && typeof choices[0] === "object") {
      const msg = (choices[0] as Record<string,unknown>).message as Record<string,unknown> | undefined;
      if (typeof msg?.content === "string") return JSON.parse(msg.content.replace(/^\s*```(?:json)?\s*/i,"").replace(/\s*```\s*$/,""));
    }
    if (r.skills) return r;
  }
  if (typeof result === "string") return JSON.parse(result);
  throw new Error("Workers AI returned no JSON object");
}
const ELEMENT_COLORS: Record<string,[string,string]> = {
  EARTH: ["#B87943","#F2D19B"],
  FIRE: ["#FF542E","#FFD166"],
  ICE: ["#66D9FF","#E9FAFF"],
  LIGHTNING: ["#B58CFF","#F6F0FF"],
  VOID: ["#542B87","#D9B8FF"],
  WATER: ["#238DFF","#A8F2FF"],
  WIND: ["#58DDB4","#E1FFF5"],
};
const FALLBACK_SKILL_DESIGNS: Array<{name:string;effectType:string;damage:number;cooldown:number}> = [
  {name:"Opening Pulse",effectType:"Projectile",damage:18,cooldown:4},
  {name:"Rising Breaker",effectType:"RisingBurst",damage:24,cooldown:7},
  {name:"Spiral Lance",effectType:"PiercingBeam",damage:30,cooldown:9},
  {name:"Dominion Field",effectType:"AreaField",damage:34,cooldown:12},
  {name:"Cataclysm",effectType:"ImpactDetonation",damage:48,cooldown:18},
  {name:"Arcane Finale",effectType:"UltimateBurst",damage:65,cooldown:28},
];
const FALLBACK_KIND_SEQUENCES: LayerKind[][] = [
  ["CoreFlash","Trail","ParticleEmitter","Beam","ParticleEmitter","NeonRing","ParticleEmitter","Trail","ParticleEmitter","CoreFlash"],
  ["NeonRing","ParticleEmitter","Trail","ParticleEmitter","Beam","ParticleEmitter","CoreFlash","Trail","ParticleEmitter","NeonRing"],
  ["Beam","Trail","ParticleEmitter","CoreFlash","Beam","ParticleEmitter","NeonRing","ParticleEmitter","Trail","CoreFlash"],
  ["NeonRing","Beam","ParticleEmitter","Trail","ParticleEmitter","CoreFlash","ParticleEmitter","Beam","ParticleEmitter","NeonRing"],
  ["CoreFlash","ParticleEmitter","NeonRing","Trail","Beam","ParticleEmitter","Trail","ParticleEmitter","NeonRing","CoreFlash"],
  ["CoreFlash","Beam","Trail","ParticleEmitter","NeonRing","Beam","ParticleEmitter","CoreFlash","Trail","NeonRing"],
];
const FALLBACK_LAYER_NAMES = ["Opening core","Primary shape","Directional motion","Energy contour","Secondary motion","Shock ring","Atmosphere","Micro fragments","Impact accent","Residual glow"];

function deterministicFallback(element: ElementName, quality: Quality, prompt: string) {
  const [primaryColor,secondaryColor] = ELEMENT_COLORS[element] || ["#FFFFFF","#B9C7FF"];
  const skills = FALLBACK_SKILL_DESIGNS.map((design,skillIndex) => {
    const slot = SLOTS[skillIndex];
    const layers = Array.from({length:10},(_,layerIndex) => {
      const kind = FALLBACK_KIND_SEQUENCES[skillIndex][layerIndex];
      const textureKey = fallbackTexture(element,kind,layerIndex+1);
      return repairLayer({
        name: slot + " " + FALLBACK_LAYER_NAMES[layerIndex],
        kind,
        textureKey,
      },element,quality,prompt,slot,layerIndex+1);
    });
    return {
      slot,
      name: element + " " + design.name,
      effectType: design.effectType,
      damage: design.damage,
      cooldown: design.cooldown,
      primaryColor,
      secondaryColor,
      layers,
    };
  });
  return {element,style:"Anime Stylized" as const,quality,skills};
}

function normalizeModel(raw: unknown, element: ElementName, quality: Quality, prompt: string) {
  const fallback = deterministicFallback(element,quality,prompt);
  if (!raw || typeof raw !== "object") return fallback;
  const root = raw as Record<string,unknown>;
  const incoming = Array.isArray(root.skills) ? root.skills as unknown[] : [];
  const usedNames = new Set<string>();
  const usedStructures = new Set<string>();
  const normalized: Skill[] = [];

  for (let skillIndex=0;skillIndex<SLOTS.length;skillIndex++) {
    const slot = SLOTS[skillIndex];
    const base = fallback.skills[skillIndex];
    const item = incoming.find(x => x && typeof x === "object" && (x as Record<string,unknown>).slot === slot) as Record<string,unknown> | undefined;
    if (!item) {
      normalized.push(base);
      usedNames.add(base.name.toLowerCase());
      usedStructures.add(base.layers.map(l=>l.kind+":"+l.textureKey+":"+Math.round(l.emitCount/3)).join("|"));
      continue;
    }

    const rawLayers = Array.isArray(item.layers) ? item.layers as unknown[] : [];
    const layers = Array.from({length:10},(_,index)=>repairLayer(rawLayers[index],element,quality,prompt,slot,index+1));
    const signature = layers.map(l=>l.kind+":"+l.textureKey+":"+Math.round(l.emitCount/3)).join("|");
    if (usedStructures.has(signature)) {
      normalized.push(base);
      usedNames.add(base.name.toLowerCase());
      usedStructures.add(base.layers.map(l=>l.kind+":"+l.textureKey+":"+Math.round(l.emitCount/3)).join("|"));
      continue;
    }
    usedStructures.add(signature);

    const baseName = cleanText(item.name,base.name,48);
    const uniqueName = usedNames.has(baseName.toLowerCase()) ? baseName + " " + slot : baseName;
    usedNames.add(uniqueName.toLowerCase());
    const [defaultPrimary,defaultSecondary] = ELEMENT_COLORS[element] || ["#FFFFFF","#B9C7FF"];
    normalized.push({
      slot,
      name: uniqueName,
      effectType: cleanText(item.effectType,base.effectType,40),
      damage: clamp(item.damage,0,500,base.damage),
      cooldown: clamp(item.cooldown,0.25,120,base.cooldown),
      primaryColor: typeof item.primaryColor==="string" && /^#[0-9a-fA-F]{6}$/.test(item.primaryColor) ? item.primaryColor : defaultPrimary,
      secondaryColor: typeof item.secondaryColor==="string" && /^#[0-9a-fA-F]{6}$/.test(item.secondaryColor) ? item.secondaryColor : defaultSecondary,
      layers,
    });
  }
  return {element,style:"Anime Stylized" as const,quality,skills:normalized};
}
function systemPrompt(body: GenerateBody): string {
  return [
    "You are the principal VFX technical artist and procedural spell designer for AetherForge Magic Lab.",
    "Design original Roblox VFX from the user's brief. This is not a library lookup and not a template recolor task.",
    "Return one JSON object only, matching the supplied JSON Schema. No markdown.",
    "Generate exactly six independently designed skills in slot order Z, X, C, V, B, M2. Each must have exactly ten original visual layers.",
    "Every skill must have a different silhouette, motion language, spatial layout, timing rhythm, and layer composition. Do not reuse the same layer sequence, counts, or effectType. Do not merely recolor another skill.",
    "Think through each skill as a designed visual event: anticipation, main shape, directional motion, secondary motion, energy contour, fragments, atmosphere, impact, residual particles, final accent. Choose and arrange those roles differently per skill; these are design considerations, not fixed layer presets.",
    "Use only these layer kinds: ParticleEmitter, Beam, Trail, NeonRing, CoreFlash. All output is VFX only. Never create sound, animation, UI, gameplay code, damage scripts, or 3D mesh models.",
    "Use only verified texture keys: Smoke, Impact, Spark, Beam, BeamAlt, Inferno, BaseplateStud. Never output raw asset IDs. Prefer not to use BaseplateStud as a particle sprite.",
    "Each layer must define all fields. emitCount must be an integer >= 1; never output Emit(0). Keep numeric values in the schema ranges.",
    "Use detailed, specific layer names and meaningful numeric differences. Keep the visual style consistently Anime Stylized: sharp readable silhouettes, layered glow, crisp high-contrast cores, controlled particles, intentional negative space, cohesive elemental palette.",
    "The selected element is "+body.element+". Its elemental identity must be unmistakable in the physics and shapes, not just color.",
    "The seven supported elements are: "+ELEMENTS.join(", ")+".",
    "Quality "+body.quality+": "+(body.quality==="High"?"clean efficient composition, moderate particle density":body.quality==="Ultra"?"dense multi-pass composition, refined motion and strong silhouettes":"extreme detail, carefully layered micro-particles, multiple spatial planes, premium anime impact design")+".",
    "Slot intent is loose guidance only: Z quick signature technique, X directional/cleaving technique, C sustained field or control technique, V defensive or spatial technique, B large construct or multi-stage technique, M2 ultimate. Invent a distinct visual concept for each.",
    "Element: "+body.element+". Quality: "+body.quality+". User brief: "+(body.prompt||"Invent a coherent six-skill moveset for this element."),
  ].join("\n");
}
async function generate(env: Env, body: GenerateBody) {
  const fallback = deterministicFallback(body.element,body.quality,body.prompt||"");
  if (!env.AI) return fallback;
  try {
  const model = body.quality==="High" ? (env.AI_MODEL_HIGH||MODEL_HIGH) :
    body.quality==="Extreme" ? (env.AI_MODEL_EXTREME||MODEL_EXTREME) : (env.AI_MODEL_ULTRA||MODEL_ULTRA);
  const result = await env.AI.run(model,{
    messages:[
      {role:"system",content:systemPrompt(body)},
      {role:"user",content:"Create the six original VFX skills now. Make every skill structurally unique. Return only schema-valid JSON."}
    ],
    response_format: RESPONSE_FORMAT,
    max_tokens: body.quality==="Extreme" ? 8192 : body.quality==="Ultra" ? 7000 : 5200,
    temperature: 0.92,
  });
  return normalizeModel(extractObject(result),body.element,body.quality,body.prompt||"");
  } catch {
    return fallback;
  }
}
const requestBuckets = new Map<string,{start:number;count:number}>();
function rateAllowed(ip: string): boolean {
  const now = Date.now();
  const current = requestBuckets.get(ip);
  if (!current || now-current.start >= RATE_WINDOW_MS) {
    requestBuckets.set(ip,{start:now,count:1});
    if (requestBuckets.size > 1000) {
      for (const [key,value] of requestBuckets) if (now-value.start >= RATE_WINDOW_MS) requestBuckets.delete(key);
    }
    return true;
  }
  if (current.count >= RATE_MAX) return false;
  current.count += 1;
  return true;
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);
    if (url.pathname.startsWith("/v1/")) return legacyWorker.fetch(request,env);
    if (request.method==="GET" && url.pathname==="/health") {
      return json({ok:true,status:"ok",service:"AetherForge Magic Lab",provider:"Cloudflare Workers AI",configured:Boolean(env.AI),models:{
        High:env.AI_MODEL_HIGH||MODEL_HIGH,Ultra:env.AI_MODEL_ULTRA||MODEL_ULTRA,Extreme:env.AI_MODEL_EXTREME||MODEL_EXTREME
      },supportedElements:ELEMENTS.length,aiBinding:Boolean(env.AI)});
    }
    if (request.method==="OPTIONS") return new Response(null,{status:204});
    if (request.method!=="POST" || url.pathname!=="/generate-skill") return json({error:"Not found"},404);
    const auth = request.headers.get("Authorization")||"";
    const supplied = auth.startsWith("Bearer ") ? auth.slice(7).trim() : "";
    if (!env.AETHERFORGE_SECRET || !supplied || !safeEqual(supplied,env.AETHERFORGE_SECRET)) return json({error:"Unauthorized"},401);
    const len = Number(request.headers.get("Content-Length")||0);
    if (len>MAX_BODY_BYTES) return json({error:"Request body too large"},413);
    const ip = request.headers.get("CF-Connecting-IP")||"unknown";
    try {
      if (!rateAllowed(ip)) return json({error:"Rate limit exceeded"},429);
    } catch { return json({error:"Rate limiter unavailable"},503); }
    let raw: string;
    try { raw=await request.text(); } catch { return json({error:"Could not read request"},400); }
    if (new TextEncoder().encode(raw).byteLength>MAX_BODY_BYTES) return json({error:"Request body too large"},413);
    let input: unknown;
    try { input=JSON.parse(raw); } catch { return json({error:"Invalid JSON"},400); }
    if (!input || typeof input!=="object") return json({error:"Expected JSON object"},400);
    const body=input as Record<string,unknown>;
    if (!oneOf(body.element,ELEMENTS)) return json({error:"Invalid element",allowed:ELEMENTS},400);
    if (!oneOf(body.quality,QUALITIES)) return json({error:"Invalid quality",allowed:QUALITIES},400);
    if (body.prompt!==undefined && (typeof body.prompt!=="string" || body.prompt.length>1200)) return json({error:"prompt must be a string up to 1200 characters"},400);
    const requestBody: GenerateBody = {
      element:body.element, quality:body.quality,
      prompt:typeof body.prompt==="string" ? body.prompt.replace(/[\u0000-\u001f]/g," ").trim() : undefined,
    };
    try {
      const result=await generate(env,requestBody);
      return json(result);
    } catch {
      return json(deterministicFallback(requestBody.element,requestBody.quality,requestBody.prompt||""));
    }
  }
};
