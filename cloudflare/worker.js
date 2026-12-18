// AetherForge — free-tier Cloudflare Workers AI gateway.
// No Gemini key and no external model API key. Configure the Workers AI binding in Wrangler.
const TYPES=["Beam","Crater","Fireball","Shockwave","Flame Rain","Aura","Slash","Explosion","Meteor","Magic Circle"];
const MODEL="@cf/meta/llama-3.1-8b-instruct";
// Owner-supplied candidate Roblox texture IDs. These are NOT independently verified.
const TEXTURES=["122956168511311","91404256721359","135544709716268","80724499563611","115654001747694","102214134849541","114451541113844","93906237091593","121347945923026","106902266088592","82274412422032","119425110246147","99363675547833","78194659981971","112196636545174","82151694494876","128165684782000","112020728383038","114053913436657","5860841663","5857851812","5857851618","6711256324","5833235272","6772783963","5833323391","5857892330","5857892405","5857931724","5860841737","6772766862","6772766551","6749057157","6703369286","6772766413","6803084085","8983307836","14302399641","3845808160","79460302119709","12402851670","116676047771952","15813029399","82033827591449","917189380","1084969783","17062454806","16879962690","117696782406615","12104767407","14242056438","14197491097","125642517214853","115360200531267","7484042555","8388159816","7511840121","7435090396","104640407878363","7483882144","7382246703","10418703650","9922947813","7382243964","867619398","16879789169","16878181512","14590086212","8030734851","18682826321","126034245450101","9659008631","17296456452","11871320339","15415212938","11866744589","7216851093","16867483883","11846119288","11844017484","11458438415","13780092154","13780268621","109440284900004","13782885260","15441282898","14431663347","16892453445","12823611043","rbxasset://textures/particles/smoke_main.dds","rbxasset://textures/particles/fire_main.dds","rbxasset://textures/particles/sparkles_main.dds","rbxasset://textures/particles/fire_sparks_main.dds","rbxasset://textures/particles/explosion01_core_main.dds","rbxasset://textures/particles/explosion01_implosion_main.dds","rbxasset://textures/particles/explosion01_shockwave_main.dds","rbxasset://textures/particles/explosion01_smoke_main.dds","rbxasset://textures/particles/forcefield_vortex_main.dds","rbxasset://textures/particles/SquareParticle.png","rbxasset://textures/particles/flare_main.dds","6823766871","2282042320","1084981840","2273547790"];
const SYSTEM=`You are AetherForge, a senior anime VFX technical artist specializing ONLY in Roblox 2D ParticleEmitter and flipbook effects.
Return JSON only. Never design visible 3D meshes, Parts, spheres, rocks, rings, beams, trails, or geometry. The only visible effect elements are 2D ParticleEmitter sprites attached to invisible Anchors/Attachments.
Create a premium, layered effect, not a simple burst. Use 5 to 8 distinct emitter layers with different roles, timing, motion, size curves, transparency curves, spread, speed, drag, rotation, and emission behavior. Avoid repeating identical layers. Think anime VFX: sharp bright core sprites, soft glow sprites, streaks, sparks, smoke wisps, embers, rune/sigil sprites only if a texture exists. Never invent texture asset IDs. Choose only from the supplied texture allowlist; select the most suitable image for each layer and never mismatch the texture to the role. Prefer a texture category requested by the user; otherwise infer the best match from the effect and style. If no good match exists, return an empty textureId.
For each layer provide: name, role, textureId, rate, emitCount, lifetimeMin, lifetimeMax, speedMin, speedMax, spreadX, spreadY, drag, lightEmission, rotationMin, rotationMax, rotSpeedMin, rotSpeedMax, sizeStart, sizeMid, sizeEnd, transparencyStart, transparencyMid, transparencyEnd, offsetX, offsetY, offsetZ, enabled.
Use only numeric values in bounded ranges. 2D sprites only. No 3D geometry. effectType must be one of allowed values. Color is RGB integers. Include cameraZoom, duration, particleCount, visualLayers (array of strings), designNotes, and layers array.
Make each layer genuinely distinct. Flame Rain means multiple falling sprite streaks; Aura means continuous orbiting/vertical sprite emissions; Beam means a dense directional line of sprites, not a Beam instance; Crater means a ground-level dust/debris sprite burst, not rocks or crater geometry; Shockwave means flat expanding ring-shaped sprite textures if available, otherwise radial streak/spark sprites, never cylinders.`;
function json(data,status=200){return new Response(JSON.stringify(data),{status,headers:{"content-type":"application/json; charset=utf-8","cache-control":"no-store","access-control-allow-origin":"*","access-control-allow-methods":"GET,POST,OPTIONS","access-control-allow-headers":"content-type,x-aetherforge-token"}})}
function clamp(v,a,b,d){v=Number(v);return Number.isFinite(v)?Math.max(a,Math.min(b,v)):d}
function normalize(s,selectedType){
 const layers=Array.isArray(s.layers)?s.layers.slice(0,8):[];
 const clean=layers.map((l,i)=>({
  name:String(l.name||("Layer "+(i+1))).slice(0,40),role:String(l.role||"sprite layer").slice(0,80),
  textureId:TEXTURES.includes(String(l.textureId||""))?String(l.textureId):"",rate:clamp(l.rate,0,80,0),emitCount:clamp(l.emitCount,0,160,30),
  lifetimeMin:clamp(l.lifetimeMin,.1,5,.35),lifetimeMax:clamp(l.lifetimeMax,.1,6,.9),
  speedMin:clamp(l.speedMin,0,100,2),speedMax:clamp(l.speedMax,0,120,8),
  spreadX:clamp(l.spreadX,0,180,35),spreadY:clamp(l.spreadY,0,180,35),
  drag:clamp(l.drag,0,30,2),lightEmission:clamp(l.lightEmission,0,1,1),
  rotationMin:clamp(l.rotationMin,-360,360,-180),rotationMax:clamp(l.rotationMax,-360,360,180),
  rotSpeedMin:clamp(l.rotSpeedMin,-720,720,-90),rotSpeedMax:clamp(l.rotSpeedMax,-720,720,90),
  sizeStart:clamp(l.sizeStart,0,20,.2),sizeMid:clamp(l.sizeMid,0,25,1),sizeEnd:clamp(l.sizeEnd,0,30,0),
  transparencyStart:clamp(l.transparencyStart,0,1,0),transparencyMid:clamp(l.transparencyMid,0,1,.2),transparencyEnd:clamp(l.transparencyEnd,0,1,1),
  offsetX:clamp(l.offsetX,-20,20,0),offsetY:clamp(l.offsetY,-20,20,0),offsetZ:clamp(l.offsetZ,-20,20,0),
  enabled:l.enabled!==false
 }));
 return {
  effectType:TYPES.includes(s.effectType)?s.effectType:selectedType,
  colorRGB:Array.isArray(s.colorRGB)&&s.colorRGB.length===3?s.colorRGB.map(v=>clamp(v,0,255,255)):[255,100,35],
  scale:clamp(s.scale,.2,5,1),particleCount:clamp(s.particleCount,8,160,60),
  cameraZoom:clamp(s.cameraZoom,8,60,24),duration:clamp(s.duration,1,15,5),
  visualLayers:Array.isArray(s.visualLayers)?s.visualLayers.slice(0,8).map(x=>String(x).slice(0,50)):clean.map(x=>x.name),
  designNotes:String(s.designNotes||"Layered 2D particle effect").slice(0,240),
  layers:clean.length>=3?clean:[]
 };
}
export default {
 async fetch(request,env){
  const url=new URL(request.url);
  if(request.method==="OPTIONS")return new Response(null,{status:204,headers:{"access-control-allow-origin":"*","access-control-allow-methods":"GET,POST,OPTIONS","access-control-allow-headers":"content-type,x-aetherforge-token"}});
  if(request.method==="GET"&&url.pathname==="/health")return json({ok:true,service:"AetherForge Workers AI",provider:"Cloudflare Workers AI",model:MODEL,configured:Boolean(env.AI)});
  if(request.method!=="POST"||url.pathname!=="/v1/generate")return json({ok:false,error:"Not found"},404);
  if(!env.AI)return json({ok:false,error:"Workers AI binding missing. Add [ai] binding = AI in wrangler.toml."},503);
  let input;try{input=await request.json()}catch{return json({ok:false,error:"Invalid JSON"},400)}
  const prompt=typeof input.prompt==="string"?input.prompt.trim():"";
  const selectedType=TYPES.includes(input.selectedType)?input.selectedType:"Fireball";
  if(prompt.length<3||prompt.length>700)return json({ok:false,error:"Prompt must be 3–700 characters"},400);
  const mode=input.mode==="improve"?"improve":"generate";
  const styles=["Anime Sprite","Stylized Anime","Cel-Shaded","Painterly","Arcane","Dark Fantasy","Minimal"];
  const style=styles.includes(input.style)?input.style:"Anime Sprite";
  const quality=["Performance","High","Ultra","Cinematic"].includes(input.quality)?input.quality:"Ultra";
  const textureModes=["Auto Best","Flame","Smoke","Beam","Impact","Aura","Slash","Rune","Flipbook"];
  const textureMode=textureModes.includes(input.textureMode)?input.textureMode:"Auto Best";
  const userPrompt=(mode==="improve"?"IMPROVE the current concept substantially. Add more unique layers, stronger visual hierarchy, varied timing and motion.\\n":"Create a new effect.\\n")+"Selected effect type: "+selectedType+"\\nVisual style: "+style+"\\nQuality target: "+quality+"\\nTexture selection: "+textureMode+" (Auto Best means rank all supplied candidate IDs by concept/style; a named category means prefer that category; never use random mismatched textures).\\nUser concept: "+prompt+"\\nReturn 5–8 high-quality distinct 2D ParticleEmitter layers. Respect style in shape language, color, motion and texture choices.";
  let result;
  try{
   result=await env.AI.run(MODEL,{messages:[{role:"system",content:SYSTEM},{role:"user",content:userPrompt}],max_tokens:2600,temperature:.55,response_format:{type:"json_object"}});
  }catch(e){return json({ok:false,error:"Workers AI inference failed",detail:String(e).slice(0,300)},502)}
  let raw=result?.response||result?.result||result?.choices?.[0]?.message?.content||"";
  if(typeof raw!=="string")raw=JSON.stringify(raw);
  let spec;try{const clean=raw.replace(/^```(?:json)?/i,"").replace(/```$/,"").trim();spec=JSON.parse(clean)}catch{return json({ok:false,error:"AI returned invalid JSON",detail:raw.slice(0,500)},502)}
  const normalized=normalize(spec,selectedType);
  if(normalized.layers.length<3)return json({ok:false,error:"AI returned too few particle layers. Try Improve or a more detailed prompt."},502);
  return json({ok:true,provider:"Cloudflare Workers AI",model:MODEL,mode,style,quality,textureMode,spec:normalized});
 }
};
