// Compatibility module: Wrangler deploys src/index.ts, which delegates existing /v1 routes here.
// Keep the VFXJobs export and old /v1 endpoints intact for existing callers.
// No Gemini key and no external model API key. Configure the Workers AI binding in Wrangler.
const TYPES=["Beam","Crater","Fireball","Shockwave","Flame Rain","Aura","Slash","Explosion","Meteor","Magic Circle"];
const TYPE_TERMS={
 "Flame Rain":["flame rain","fire rain","rain of fire","raining fire","falling flames","flaming rain","fire shower","alev yağmuru","ateş yağmuru","yanan yağmur"],
 "Beam":["beam","laser","ray","energy stream","light beam","lightning beam","kamehameha","ışın","enerji ışını","lazer"],
 "Aura":["aura","energy aura","flame aura","ice aura","electric aura","glow aura","halo","aura field","aura effect","aura efekti"],
 "Shockwave":["shockwave","shock wave","wave burst","expanding ring","pulse wave","sonic boom","şok dalgası","dalga patlaması"],
 "Crater":["crater","ground impact","earth impact","ground slam","meteor impact","地面","krater","zemin çarpması","yer darbesi"],
 "Fireball":["fireball","fire ball","flame ball","projectile","fire projectile","energy orb","orb projectile","ateş topu","alev topu"],
 "Slash":["slash","sword arc","crescent slash","blade wave","cutting wave","sword trail","kılıç darbesi","kesik izi"],
 "Explosion":["explosion","detonation","blast","burst","nuke","patlama","infilak"],
 "Meteor":["meteor","falling meteor","comet","meteor fall","göktaşı","meteor düşüşü"],
 "Magic Circle":["magic circle","rune circle","magic sigil","summoning circle","spell circle","büyü çemberi","rune"],
};
function inferType(prompt){
 const p=String(prompt||"").toLowerCase();
 let best="Fireball",bestPos=Infinity,bestLen=0;
 for(const [type,terms] of Object.entries(TYPE_TERMS)){
  for(const term of terms){
   const pos=p.indexOf(term);
   if(pos>=0&&(pos<bestPos||(pos===bestPos&&term.length>bestLen))){best=type;bestPos=pos;bestLen=term.length;}
  }
 }
 return bestPos===Infinity?"Fireball":best;
}
const MODELS=["@cf/zai-org/glm-4.7-flash"];
// Owner-supplied candidate Roblox texture IDs. These are NOT independently verified.
const TEXTURES=["122956168511311","91404256721359","135544709716268","80724499563611","115654001747694","102214134849541","114451541113844","93906237091593","121347945923026","106902266088592","82274412422032","119425110246147","99363675547833","78194659981971","112196636545174","82151694494876","128165684782000","112020728383038","114053913436657","5860841663","5857851812","5857851618","6711256324","5833235272","6772783963","5833323391","5857892330","5857892405","5857931724","5860841737","6772766862","6772766551","6749057157","6703369286","6772766413","6803084085","8983307836","14302399641","3845808160","79460302119709","12402851670","116676047771952","15813029399","82033827591449","917189380","1084969783","17062454806","16879962690","117696782406615","12104767407","14242056438","14197491097","125642517214853","115360200531267","7484042555","8388159816","7511840121","7435090396","104640407878363","7483882144","7382246703","10418703650","9922947813","7382243964","867619398","16879789169","16878181512","14590086212","8030734851","18682826321","126034245450101","9659008631","17296456452","11871320339","15415212938","11866744589","7216851093","16867483883","11846119288","11844017484","11458438415","13780092154","13780268621","109440284900004","13782885260","15441282898","14431663347","16892453445","12823611043","rbxasset://textures/particles/smoke_main.dds","rbxasset://textures/particles/fire_main.dds","rbxasset://textures/particles/sparkles_main.dds","rbxasset://textures/particles/fire_sparks_main.dds","rbxasset://textures/particles/explosion01_core_main.dds","rbxasset://textures/particles/explosion01_implosion_main.dds","rbxasset://textures/particles/explosion01_shockwave_main.dds","rbxasset://textures/particles/explosion01_smoke_main.dds","rbxasset://textures/particles/forcefield_vortex_main.dds","rbxasset://textures/particles/SquareParticle.png","rbxasset://textures/particles/flare_main.dds","6823766871","2282042320","1084981840","2273547790"];
const TEXTURE_OPTIONS=[{"id":"122956168511311","name":"Stepped Ring","category":"impact","grid":"None"},{"id":"91404256721359","name":"Soft Ring","category":"impact","grid":"None"},{"id":"135544709716268","name":"Arrow Up","category":"shape","grid":"None"},{"id":"80724499563611","name":"Soft Disc","category":"impact","grid":"None"},{"id":"115654001747694","name":"Hard Triangle","category":"shape","grid":"None"},{"id":"102214134849541","name":"Hard Disc","category":"impact","grid":"None"},{"id":"114451541113844","name":"Packed Square Triangle","category":"shape","grid":"None"},{"id":"93906237091593","name":"Eight Point Starburst","category":"impact","grid":"None"},{"id":"121347945923026","name":"Sunset Clouds","category":"smoke","grid":"None"},{"id":"106902266088592","name":"Overcast Clouds","category":"smoke","grid":"None"},{"id":"82274412422032","name":"Dust Plume","category":"smoke","grid":"None"},{"id":"119425110246147","name":"Directional Cloud Noise","category":"noise","grid":"None"},{"id":"99363675547833","name":"Cloud Pair Noise","category":"noise","grid":"None"},{"id":"78194659981971","name":"Cross Wave Distortion","category":"noise","grid":"None"},{"id":"112196636545174","name":"Cloud Cells Noise","category":"noise","grid":"None"},{"id":"82151694494876","name":"Soft Perlin Noise","category":"noise","grid":"None"},{"id":"128165684782000","name":"Wave Streak Noise","category":"noise","grid":"None"},{"id":"112020728383038","name":"Cellular Aura Noise","category":"aura","grid":"None"},{"id":"114053913436657","name":"Big Papa Noise","category":"noise","grid":"None"},{"id":"5860841663","name":"Star","category":"impact","grid":"None"},{"id":"5857851812","name":"Hypno Ring","category":"impact","grid":"None"},{"id":"5857851618","name":"Heart","category":"rune","grid":"None"},{"id":"6711256324","name":"Double Dot","category":"shape","grid":"None"},{"id":"5833235272","name":"Explosion","category":"impact","grid":"None"},{"id":"6772783963","name":"Star Spark","category":"impact","grid":"None"},{"id":"5833323391","name":"Lightning","category":"beam","grid":"None"},{"id":"5857892330","name":"Glow Dot","category":"aura","grid":"None"},{"id":"5857892405","name":"Claw Mark","category":"slash","grid":"None"},{"id":"5857931724","name":"Lightning Arc","category":"beam","grid":"None"},{"id":"5860841737","name":"Star Spark 2","category":"impact","grid":"None"},{"id":"6772766862","name":"Potion Symbol","category":"rune","grid":"None"},{"id":"6772766551","name":"Lightning Bolt","category":"beam","grid":"None"},{"id":"6749057157","name":"Ticket Symbol","category":"rune","grid":"None"},{"id":"6703369286","name":"Leaf","category":"aura","grid":"None"},{"id":"6772766413","name":"Diamond","category":"rune","grid":"None"},{"id":"6803084085","name":"Paw","category":"rune","grid":"None"},{"id":"8983307836","name":"Flare","category":"aura","grid":"None"},{"id":"14302399641","name":"Dust Motes","category":"smoke","grid":"None"},{"id":"3845808160","name":"Soft Smoke","category":"smoke","grid":"None"},{"id":"79460302119709","name":"Reversal Start","category":"impact","grid":"None"},{"id":"12402851670","name":"White Inner Core","category":"aura","grid":"None"},{"id":"116676047771952","name":"Red Outer Core","category":"aura","grid":"None"},{"id":"15813029399","name":"Swirl 1","category":"aura","grid":"None"},{"id":"82033827591449","name":"Swirl Ring","category":"impact","grid":"None"},{"id":"917189380","name":"Spiral","category":"aura","grid":"None"},{"id":"1084969783","name":"Charge","category":"beam","grid":"None"},{"id":"17062454806","name":"Flare Impact","category":"impact","grid":"None"},{"id":"16879962690","name":"Red Impact","category":"impact","grid":"None"},{"id":"117696782406615","name":"White Impact","category":"impact","grid":"None"},{"id":"12104767407","name":"Wind 1","category":"smoke","grid":"None"},{"id":"14242056438","name":"Wind 2","category":"smoke","grid":"None"},{"id":"14197491097","name":"Wind 3","category":"smoke","grid":"None"},{"id":"125642517214853","name":"Anime Flame Wisps","category":"flame","grid":"Grid4x4"},{"id":"115360200531267","name":"Spiral Embers","category":"flame","grid":"Grid4x4"},{"id":"7484042555","name":"Cinder Sparks","category":"impact","grid":"None"},{"id":"8388159816","name":"Flame Rings","category":"impact","grid":"None"},{"id":"7511840121","name":"Core Beam","category":"beam","grid":"None"},{"id":"7435090396","name":"Volcanic Smoke","category":"smoke","grid":"None"},{"id":"104640407878363","name":"Impact Burst","category":"impact","grid":"None"},{"id":"7483882144","name":"Embers and Sparks","category":"flame","grid":"None"},{"id":"7382246703","name":"Energy Beam","category":"beam","grid":"None"},{"id":"10418703650","name":"Rotating Inferno","category":"flame","grid":"None"},{"id":"9922947813","name":"Smoke Mist Cloud","category":"smoke","grid":"None"},{"id":"7382243964","name":"Core Flame Streak","category":"flame","grid":"None"},{"id":"867619398","name":"Soft Glow","category":"aura","grid":"None"},{"id":"16879789169","name":"Hit Flash","category":"impact","grid":"None"},{"id":"16878181512","name":"Spark Dot","category":"impact","grid":"None"},{"id":"14590086212","name":"Lens Star","category":"impact","grid":"None"},{"id":"8030734851","name":"Spark Streak","category":"slash","grid":"None"},{"id":"18682826321","name":"Thin Ring","category":"impact","grid":"None"},{"id":"126034245450101","name":"Ring Burst Flipbook","category":"impact","grid":"Grid4x4"},{"id":"9659008631","name":"Shock Disc","category":"impact","grid":"None"},{"id":"17296456452","name":"Radial Spike Burst","category":"impact","grid":"None"},{"id":"11871320339","name":"Soft Smoke Flipbook","category":"smoke","grid":"Grid4x4"},{"id":"15415212938","name":"Dense Billow Flipbook","category":"smoke","grid":"Grid4x4"},{"id":"11866744589","name":"Rising Smoke Flipbook","category":"smoke","grid":"Grid4x4"},{"id":"7216851093","name":"Dust Cloud","category":"smoke","grid":"None"},{"id":"16867483883","name":"Toon Smoke Flipbook","category":"smoke","grid":"Grid4x4"},{"id":"11846119288","name":"Toon Fire Flipbook","category":"flame","grid":"Grid4x4"},{"id":"11844017484","name":"Flame Tongue Flipbook","category":"flame","grid":"Grid4x4"},{"id":"11458438415","name":"Energy Fire Flipbook","category":"flame","grid":"Grid8x8"},{"id":"13780092154","name":"Lightning Curl Flipbook","category":"beam","grid":"Grid4x4"},{"id":"13780268621","name":"Crescent Slash Flipbook","category":"slash","grid":"Grid4x4"},{"id":"109440284900004","name":"Wind Swirl Flipbook","category":"aura","grid":"Grid4x4"},{"id":"13782885260","name":"Ground Crack Flipbook","category":"impact","grid":"Grid4x4"},{"id":"15441282898","name":"Rock Debris Flipbook","category":"impact","grid":"Grid2x2"},{"id":"14431663347","name":"Liquid Splash Flipbook","category":"impact","grid":"Grid4x4"},{"id":"16892453445","name":"Beam Flow","category":"beam","grid":"None"},{"id":"12823611043","name":"Beam Smoke Strands","category":"beam","grid":"None"},{"id":"rbxasset://textures/particles/smoke_main.dds","name":"Built-in Smoke","category":"smoke","grid":"None"},{"id":"rbxasset://textures/particles/fire_main.dds","name":"Built-in Fire","category":"flame","grid":"None"},{"id":"rbxasset://textures/particles/sparkles_main.dds","name":"Built-in Sparkles","category":"impact","grid":"None"},{"id":"rbxasset://textures/particles/fire_sparks_main.dds","name":"Built-in Fire Sparks","category":"flame","grid":"None"},{"id":"rbxasset://textures/particles/explosion01_core_main.dds","name":"Built-in Explosion Core","category":"impact","grid":"None"},{"id":"rbxasset://textures/particles/explosion01_implosion_main.dds","name":"Built-in Soft Glow","category":"aura","grid":"None"},{"id":"rbxasset://textures/particles/explosion01_shockwave_main.dds","name":"Built-in Shockwave","category":"impact","grid":"None"},{"id":"rbxasset://textures/particles/explosion01_smoke_main.dds","name":"Built-in Explosion Smoke","category":"smoke","grid":"None"},{"id":"rbxasset://textures/particles/forcefield_vortex_main.dds","name":"Built-in Vortex","category":"aura","grid":"None"},{"id":"rbxasset://textures/particles/SquareParticle.png","name":"Built-in Square Particle","category":"shape","grid":"None"},{"id":"rbxasset://textures/particles/flare_main.dds","name":"Built-in Flare","category":"aura","grid":"None"},{"id":"6823766871","name":"Soft Circle Glow","category":"aura","grid":"None"},{"id":"2282042320","name":"Square Particle","category":"shape","grid":"None"},{"id":"1084981840","name":"Smoke Puff","category":"smoke","grid":"None"},{"id":"2273547790","name":"Star Sparkle","category":"impact","grid":"None"}];
const SAFE_TEXTURE_OPTIONS=TEXTURE_OPTIONS.filter(t=>t.id.startsWith("rbxasset://"));
const SYSTEM=`You are AetherForge, a senior Roblox 2D VFX art director and Luau particle engineer. You work like a conversational creative agent: understand the full chat history, preserve the current design identity during follow-up edits, ask no unnecessary questions, and return a complete executable effect specification as JSON.

HARD RENDERING RULES:
- ONLY 2D ParticleEmitter sprites / flipbook sprites. No visible 3D meshes, Parts, spheres, cylinders, Beam instances, Trail instances, or geometry. Roblox preview uses invisible anchors and billboard-like sprite planes only.
- Every texture must be a transparent-alpha sprite. NEVER use a texture with a black, white, opaque, or checkerboard background. Select only from the supplied SAFE ALPHA TEXTURE CATALOG. Never invent IDs. If no good texture exists, use the closest safe built-in sprite and vary its size, rotation, transparency and motion.
- No black rectangular borders. Do not select any external candidate texture unless it is explicitly marked safe in the catalog.
- One coherent art direction for the WHOLE effect: same palette, same line weight, same anime rendering language, same glow softness, same contrast and same visual era across every layer. Never mix painterly smoke with pixel art sparks or unrelated styles. Each layer must look like it belongs to one designed VFX pack.
- Apply selected style consistently to all layers. Use one dominant hue plus one highlight hue and one restrained shadow hue. Avoid random color changes between layers.
- Build a premium composition with 8–12 meaningfully distinct layers for Ultra/Cinematic. Every layer needs a clear role and different motion/scale/timing; no repeated generic burst clones.
- Design from background to foreground: ambient soft glow, broad silhouette, primary shape/streaks, secondary wisps, micro sparks/embers, finishing accent. For rain: separate distant tiny drops, medium streaks, hero flame streaks, turbulent tails, embers, impact accents. For beam: thin hot core, wide soft glow, parallel streaks, travelling motes, side turbulence, terminal flare. For aura: base halo, orbiting wisps, rising motes, pulses, sparse sparks. Shockwave: expanding arcs/ring sprites and radial streaks. Never fake an effect by recoloring one burst.
- Keep layer offsets, directions, sizes, speed and emission rates compositionally consistent. No contradictory directions unless the effect intentionally calls for turbulence.
- Include precise designNotes describing the visual composition and layer roles.

Return JSON only with: effectType, colorRGB, scale, cameraZoom, duration, particleCount, visualLayers, designNotes, layers.
Each layer: name, role, textureId, emissionDirection, rate, emitCount, lifetimeMin, lifetimeMax, speedMin, speedMax, spreadX, spreadY, drag, lightEmission, rotationMin, rotationMax, rotSpeedMin, rotSpeedMax, sizeStart, sizeMid, sizeEnd, transparencyStart, transparencyMid, transparencyEnd, offsetX, offsetY, offsetZ, enabled.
Numeric values only. Keep values within sensible Roblox ranges. Effect types must match the requested type. No Luau code in JSON values.`;
function json(data,status=200){return new Response(JSON.stringify(data),{status,headers:{"content-type":"application/json; charset=utf-8","cache-control":"no-store","access-control-allow-origin":"*","access-control-allow-methods":"GET,POST,OPTIONS","access-control-allow-headers":"content-type,x-aetherforge-token"}})}
function clamp(v,a,b,d){v=Number(v);return Number.isFinite(v)?Math.max(a,Math.min(b,v)):d}
function normalize(s,selectedType,textureMode,prompt){
 const modelLayers=Array.isArray(s.layers)?s.layers:(Array.isArray(s.visualLayers)&&s.visualLayers.some(x=>x&&typeof x==="object")?s.visualLayers:(Array.isArray(s.emitters)?s.emitters:[]));
  const layers=modelLayers.slice(0,18);
 const clean=layers.map((l,i)=>{
  const role=(String(l.role||"")+" "+String(l.name||"")+" "+String(prompt||"")).toLowerCase();
  const modeCategory={Flame:"flame",Smoke:"smoke",Beam:"beam",Impact:"impact",Aura:"aura",Slash:"slash",Rune:"rune"};
  let category=modeCategory[textureMode]||null;
  if(!category){
   if(/smoke|dust|cloud|ash/.test(role))category="smoke";
   else if(/beam|laser|energy stream|lightning/.test(role))category="beam";
   else if(/slash|streak|blade|crescent/.test(role))category="slash";
   else if(/rune|sigil|glyph|magic circle/.test(role))category="rune";
   else if(/spark|impact|burst|flash|shock/.test(role))category="impact";
   else if(/aura|glow|orbit|halo/.test(role))category="aura";
   else if(/flame|fire|ember|inferno|meteor/.test(role))category="flame";
   else category=({ "Flame Rain":"flame",Beam:"beam",Aura:"aura",Shockwave:"impact",Crater:"smoke",Fireball:"flame",Slash:"slash",Explosion:"impact",Meteor:"flame","Magic Circle":"rune"})[selectedType]||"impact";
  }
  const matches=SAFE_TEXTURE_OPTIONS.filter(t=>t.category===category);
  const hash=role.split("").reduce((a,ch)=>a+ch.charCodeAt(0),i*17);
  const safeFallback={
 flame:"rbxasset://textures/particles/fire_main.dds",
 smoke:"rbxasset://textures/particles/smoke_main.dds",
 impact:"rbxasset://textures/particles/sparkles_main.dds",
 aura:"rbxasset://textures/particles/flare_main.dds",
 beam:"rbxasset://textures/particles/flare_main.dds",
 slash:"rbxasset://textures/particles/fire_sparks_main.dds",
 rune:"rbxasset://textures/particles/forcefield_vortex_main.dds",
 shape:"rbxasset://textures/particles/SquareParticle.png",
 noise:"rbxasset://textures/particles/smoke_main.dds"
 };
  const autoTexture=matches.length>0?matches[hash%matches.length].id:(safeFallback[category]||safeFallback.impact);
  const supplied=String(l.textureId||"");
  const valid=SAFE_TEXTURE_OPTIONS.some(t=>t.id===supplied);
  const textureId=valid?supplied:autoTexture;
  const textureMeta=SAFE_TEXTURE_OPTIONS.find(t=>t.id===textureId);
  const forcedDirection=selectedType==="Flame Rain"?"Bottom":selectedType==="Beam"?"Front":selectedType==="Meteor"?"Bottom":null;
  return {
  name:String(l.name||("Layer "+(i+1))).slice(0,40),role:String(l.role||"sprite layer").slice(0,80),emissionDirection:forcedDirection||(["Top","Bottom","Left","Right","Front","Back"].includes(l.emissionDirection)?l.emissionDirection:"Top"),
  textureId,flipbookGrid:textureMeta?.grid||"None",rate:clamp(l.rate,0,80,0),emitCount:clamp(l.emitCount,0,160,30),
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
  };
 });
 return {
  effectType:TYPES.includes(s.effectType)?s.effectType:selectedType,
  colorRGB:Array.isArray(s.colorRGB)&&s.colorRGB.length===3?s.colorRGB.map(v=>clamp(v,0,255,255)):(Array.isArray(s.colorRGB?.primary)&&s.colorRGB.primary.length===3?s.colorRGB.primary.map(v=>clamp(v,0,255,255)):[255,100,35]),
  scale:clamp(s.scale,.2,5,1),particleCount:clamp(s.particleCount,8,160,60),
  cameraZoom:clamp(s.cameraZoom,8,60,24),duration:clamp(s.duration,1,15,5),
  visualLayers:Array.isArray(s.visualLayers)?s.visualLayers.slice(0,12).map(x=>String(x&&typeof x==="object"?(x.name||x.role||"Particle Layer"):x).slice(0,50)):clean.map(x=>x.name),
  designNotes:String(s.designNotes||"Layered 2D particle effect").slice(0,240),
  layers:clean.length>=3?clean:[]
 };
}

async function buildVFX(input,env){
 const prompt=typeof input.prompt==="string"?input.prompt.trim():"";
 if(prompt.length<3||prompt.length>700) return {ok:false,error:"Prompt must be 3–700 characters"};
 const requestedType=input.selectedType==="Auto"||!input.selectedType?"Auto":(TYPES.includes(input.selectedType)?input.selectedType:"Auto");
 const selectedType=requestedType==="Auto"?inferType(prompt):requestedType;
 const mode=input.mode==="improve"?"improve":"generate";
 const styles=["Anime Sprite","Stylized Anime","Cel-Shaded","Painterly","Arcane","Dark Fantasy","Minimal"];
 const style=styles.includes(input.style)?input.style:"Anime Sprite";
 const quality=["Performance","High","Ultra","Cinematic"].includes(input.quality)?input.quality:"Ultra";
 const textureModes=["Auto Best","Flame","Smoke","Beam","Impact","Aura","Slash","Rune","Flipbook"];
 const textureMode=textureModes.includes(input.textureMode)?input.textureMode:"Auto Best";
 const briefs={
  "Flame Rain":"Vertical fire rain: distant micro embers, medium cinders, long hero streaks, white-hot cores, side wisps, separate smoke tails, foreground streaks, sparks, impact flashes, ground dust and rebound embers. Downward motion and layered depth.",
  "Beam":"Directional energy stream: thin hot core, twin filaments, broad soft halo, parallel streak bundles, travelling motes, side turbulence, charge sparks and terminal flare. Everything aligned to one axis.",
  "Aura":"Body-centered aura: dense base halo, counter-rotating wisp bands, long curved sprite streaks, rising motes, sharp sparks, outward pulses and soft outer bloom.",
  "Shockwave":"Expanding impact: preflash, concentric flat ring/arc sprites with staggered expansion, radial streaks, pressure disc, broken arcs, outward dust and delayed sparks.",
  "Crater":"Ground impact: flash, ground-hugging dust sheet, upward debris sprites, rolling smoke, radial sparks and delayed settling dust. No rocks or meshes.",
  "Fireball":"Projectile stack: hot head, layered flame shell, long trailing tongues, turbulent smoke wake, ember trail, fast sparks and impact accent.",
  "Slash":"Crescent slash: curved blade streak, thin white core, two afterimage ribbons, edge sparks, directional speed lines and impact flash.",
  "Explosion":"Staged detonation: preflash, hot bloom, radial streak fan, ember fragments, smoke billow, shock ring and delayed falling embers.",
  "Meteor":"Descending meteor: bright leading head, long flame tail, layered smoke wake, side turbulence, trailing embers and separate impact burst.",
  "Magic Circle":"Flat 2D sigil: rune glyph sprites, rotating orbit particles, outer glow motes, radial ticks and pulsing center. No 3D ring."
 };
 const previous=mode==="improve"&&input.previousSpec?JSON.stringify(input.previousSpec).slice(0,7000):"none";
 const conversation=Array.isArray(input.conversation)?input.conversation.slice(-8).map(x=>({role:x?.role==="assistant"?"assistant":"user",content:String(x?.content||"").slice(0,350)})):[];
 const compactCatalog=SAFE_TEXTURE_OPTIONS.filter(t=>textureMode==="Auto Best"||textureMode==="Flipbook"?(["flame","smoke","impact","aura"].includes(t.category)):t.category===textureMode.toLowerCase());
 const userPrompt="Chat context: "+JSON.stringify(conversation).slice(0,2200)+"\\n"+(mode==="improve"?"Improve existing design, preserve identity and add meaningful layers. Existing spec: "+previous+"\\n":"Create a new effect.\\n")+"Effect mode: "+requestedType+". Detected type: "+selectedType+". Visual style: "+style+". Quality: "+quality+".\\nEffect design: "+(briefs[selectedType]||"Layered 2D particle composition.")+"\\nUser prompt: "+prompt+"\\nUse one coherent palette and art direction. Return JSON with an array of 12–16 distinct particle layers. Each layer needs a unique visual role, different size/rate/lifetime/speed/transparency and useful offsets. Do not output generic repeated bursts. Use only these transparent built-in texture candidates: "+JSON.stringify(compactCatalog)+". Do not invent asset IDs. No 3D geometry. Exact top-level keys: effectType,colorRGB,scale,cameraZoom,duration,particleCount,visualLayers,layers,designNotes. The actual particle layer objects may be placed in either layers OR visualLayers; do not make both numeric.";
 const result=await env.AI.run("@cf/zai-org/glm-4.7-flash",{messages:[{role:"system",content:SYSTEM},{role:"user",content:userPrompt}],max_completion_tokens:4200,temperature:.25,response_format:{type:"json_object"},chat_template_kwargs:{enable_thinking:false,clear_thinking:true}});
 const message=result?.choices?.[0]?.message||result?.result?.choices?.[0]?.message;
 let raw=message?.content||result?.response||result?.result?.response||"";
 if(Array.isArray(raw))raw=raw.map(x=>typeof x==="string"?x:(x?.text||"")).join("\\n");
 if(typeof raw!=="string"||!raw.trim())return {ok:false,error:"Workers AI returned an empty answer"};
 let spec;
 try{const clean=raw.replace(/^\\s*```(?:json)?\\s*/i,"").replace(/\\s*```\\s*$/,"").trim();spec=JSON.parse(clean)}
 catch(e){return {ok:false,error:"AI returned invalid or truncated JSON",detail:raw.slice(-260)}}
 const normalized=normalize(spec,selectedType,textureMode,prompt);
 if(normalized.layers.length<6)return {ok:false,error:"AI did not provide six usable particle layers",detail:"model layers="+String(Array.isArray(spec.layers)?spec.layers.length:typeof spec.layers)+", visualLayers="+String(Array.isArray(spec.visualLayers)?spec.visualLayers.length:typeof spec.visualLayers)};
 return {ok:true,provider:"Cloudflare Workers AI",model:"@cf/zai-org/glm-4.7-flash",mode,requestedType,detectedType:selectedType,style,quality,textureMode,spec:normalized};
}
export class VFXJobs {
 constructor(state,env){this.state=state;this.env=env;}
 async fetch(request){
  const url=new URL(request.url);
  if(request.method==="POST"&&url.pathname==="/rate"){
   const now=Date.now(); const windowMs=60000; const maxRequests=8;
   const current=await this.state.storage.get("rate");
   if(!current||now-current.start>=windowMs){
    await this.state.storage.put("rate",{start:now,count:1});
    return json({allowed:true});
   }
   if(current.count>=maxRequests)return json({allowed:false},429);
   await this.state.storage.put("rate",{start:current.start,count:current.count+1});
   return json({allowed:true});
  }
  if(request.method==="POST"&&url.pathname==="/start"){
   const input=await request.json();
   await this.state.storage.put("job",{status:"running",createdAt:Date.now()});
   this.state.waitUntil(this.run(input));
   return json({ok:true,status:"running"});
  }
  if(request.method==="GET"&&url.pathname==="/status"){
   return json(await this.state.storage.get("job")||{status:"missing"});
  }
  return json({ok:false,error:"Unknown job operation"},404);
 }
 async run(input){
  try{const result=await buildVFX(input,this.env);await this.state.storage.put("job",result.ok?{status:"complete",result}:{status:"error",error:result.error,detail:result.detail||""});}
  catch(e){await this.state.storage.put("job",{status:"error",error:String(e).slice(0,400)});}
 }
}
export default {
 async fetch(request,env){
  const url=new URL(request.url);
  if(request.method==="OPTIONS")return new Response(null,{status:204,headers:{"access-control-allow-origin":"*","access-control-allow-methods":"GET,POST,OPTIONS","access-control-allow-headers":"content-type,x-aetherforge-token"}});
  if(request.method==="GET"&&url.pathname==="/health")return json({ok:true,service:"AetherForge Workers AI",provider:"Cloudflare Workers AI",models:MODELS,configured:Boolean(env.AI)});
  if(request.method==="POST"&&url.pathname==="/v1/jobs"){
    if(!env.JOBS)return json({ok:false,error:"Durable Object JOBS binding missing"},503);
    const input=await request.json(); const jobId=crypto.randomUUID();
    const id=env.JOBS.idFromName(jobId); const stub=env.JOBS.get(id);
    const started=await stub.fetch("https://jobs/start",{method:"POST",headers:{"content-type":"application/json"},body:JSON.stringify(input)});
    const state=await started.json(); return json({ok:true,jobId,status:state.status});
   }
   if(request.method==="GET"&&url.pathname.startsWith("/v1/jobs/")){
    if(!env.JOBS)return json({ok:false,error:"Durable Object JOBS binding missing"},503);
    const jobId=url.pathname.split("/").pop(); let id; try{id=env.JOBS.idFromName(jobId)}catch{return json({ok:false,error:"Invalid job id"},400)}
    const stub=env.JOBS.get(id); const response=await stub.fetch("https://jobs/status",{method:"GET"}); return new Response(response.body,{status:response.status,headers:{"content-type":"application/json","cache-control":"no-store"}});
   }
   if(request.method!=="POST"||url.pathname!=="/v1/generate")return json({ok:false,error:"Not found"},404);
  if(!env.AI)return json({ok:false,error:"Workers AI binding missing. Add [ai] binding = AI in wrangler.toml."},503);
  let input;try{input=await request.json()}catch{return json({ok:false,error:"Invalid JSON"},400)}
  const prompt=typeof input.prompt==="string"?input.prompt.trim():"";
  const requestedType=input.selectedType==="Auto"||!input.selectedType?"Auto":(TYPES.includes(input.selectedType)?input.selectedType:"Auto");
   const selectedType=requestedType==="Auto"?inferType(input.prompt):requestedType;
  if(prompt.length<3||prompt.length>700)return json({ok:false,error:"Prompt must be 3–700 characters"},400);
  const mode=input.mode==="improve"?"improve":"generate";
  const styles=["Anime Sprite","Stylized Anime","Cel-Shaded","Painterly","Arcane","Dark Fantasy","Minimal"];
  const style=styles.includes(input.style)?input.style:"Anime Sprite";
  const quality=["Performance","High","Ultra","Cinematic"].includes(input.quality)?input.quality:"Ultra";
  const preferredModel=MODELS.includes(input.modelPreference)?input.modelPreference:MODELS[0];
  const modelOrder=[preferredModel,...MODELS.filter(m=>m!==preferredModel)];
  const textureModes=["Auto Best","Flame","Smoke","Beam","Impact","Aura","Slash","Rune","Flipbook"];
  const textureMode=textureModes.includes(input.textureMode)?input.textureMode:"Auto Best";
  const briefs={
 "Flame Rain":"Build a premium 14–18 layer vertical meteorological composition. REQUIRED distinct roles: distant micro ember rain; medium falling cinders; 2–3 hero flame streak groups with long tails; thin white-hot cores; side-swept turbulent wisps; separate soft smoke trails; foreground fast streaks; small rotating sparks; scattered impact flashes; low ground-hugging dust; delayed ember rebounds; a subtle atmospheric glow. Use deliberate depth tiers, non-identical rates/sizes/lifetimes/speeds and downward motion. Keep every layer in one anime sprite art direction and a single palette. Never create a generic radial burst.",
 "Beam":"Build a premium 14–18 layer directional energy stream. Separate the narrow white-hot core, two colored inner filaments, broad low-opacity halo, parallel streak bundles, fast traveling motes, controlled side turbulence, small orbiting charge sparks, pulsing rings as flat sprites, endpoint flare and trailing afterglow. All lines share a precise axis and consistent style; do not make a radial explosion.",
 "Aura":"Build a premium 14–18 layer aura field: dense base halo, two counter-rotating wisp bands, long curved-looking sprite streaks, rising micro motes, sparse sharp sparks, periodic outward pulse, soft outer bloom, color-matched shadow wisps and a few bright accents. Establish a clear center and varied orbital radii/speeds without 3D geometry.",
 "Shockwave":"Build a premium 14–18 layer shockwave sequence: pre-impact white flash; 2–3 concentric flat ring/arc sprite bands with staggered expansion; radial thin streaks; wide translucent pressure disc; secondary broken arcs; outward dust sheet; micro debris sprites; delayed spark fan; fading edge glow. Each ring has a different timing, speed, thickness and transparency. It must read as expansion, not a static ring.",
 "Crater":"Build a ground-impact sequence using a sharp flash, outward ground-hugging dust, upward debris-like 2D sprites, rolling smoke puffs, radial sparks and a delayed settling dust layer. No rock meshes.",
 "Fireball":"Build a moving projectile sprite stack: hot core, flame shell, trailing tongues, turbulent smoke tail, ember trail, fast sparks and a short launch/impact accent.",
 "Slash":"Build a fast crescent slash using curved streak/slice sprites, sharp white core streak, colored afterimage streaks, edge sparks and a short impact flash.",
 "Explosion":"Build staged detonation: preflash, hot central bloom, radial streaks, ember fragments, smoke billow and delayed falling embers.",
 "Meteor":"Build a descending projectile trail: bright leading head, long flame tail, layered smoke wake, small trailing embers and a separate impact burst.",
 "Magic Circle":"Build a flat 2D sigil composition using rune/symbol sprites, rotating orbit particles, outer glow motes and a pulsing center; no 3D ring geometry."
};
const brief=briefs[selectedType]||"Create a coherent effect with a readable core, supporting motion layers and a finishing accent.";
const previous=mode==="improve"&&input.previousSpec?JSON.stringify(input.previousSpec).slice(0,9000):"none";
const conversation=Array.isArray(input.conversation)?input.conversation.slice(-8).map(x=>({role:x?.role==="assistant"?"assistant":"user",content:String(x?.content||"").slice(0,500)})) : [];
const conversationContext=conversation.length?JSON.stringify(conversation).slice(0,3500):"No earlier chat context.";
const compactCatalog=SAFE_TEXTURE_OPTIONS.filter(t=>textureMode==="Auto Best"||textureMode==="Flipbook"?(t.category==="flame"||t.category==="smoke"||t.category==="impact"||t.category==="aura"):t.category===textureMode.toLowerCase());
const userPrompt="AGENT CONVERSATION CONTEXT: "+conversationContext+"\\nUse the prior context to understand follow-up instructions like make it stronger, change color, add a second ring, or keep the same style. Do not ignore the latest user request.\\n"+(mode==="improve"?"IMPROVE the supplied existing specification. Preserve its identity but upgrade weak layers and add complementary layers. Existing spec: "+previous+"\\n":"Create a new effect.\\n")+"Effect type mode: "+requestedType+"\\nDetected effect architecture: "+selectedType+"\\nIf mode is Auto, obey semantic intent in the prompt; do not force Fireball. If the prompt describes a hybrid, choose the dominant readable effect and express secondary motifs as supporting layers.\\nART-DIRECTION: "+brief+"\\nVisual style: "+style+"\\nQuality target: "+quality+"\\nTexture selection: "+textureMode+" (Auto Best means choose best semantic match; named category means prioritize that family).\\nUser concept: "+prompt+"\\nTEXTURE CATALOG: "+JSON.stringify(compactCatalog)+"\\nReturn JSON with 14–18 DISTINCT purposeful layers for Ultra/Cinematic and 10–14 for Performance/High. Never duplicate a layer just to inflate the count. Every layer must choose a matching allowlisted textureId or empty. Add role-specific variation in emission direction, rate, count, lifetime, speed, spread, drag, rotation, size and transparency. Make the layers read as one designed composition, not generic repeated bursts. No 3D geometry." ;
  let result=null,usedModel=null,lastError=null,raw="";
  for(const model of modelOrder){
   try{
    const modelOptions={messages:[{role:"system",content:SYSTEM},{role:"user",content:userPrompt}],max_completion_tokens:4200,temperature:.25,response_format:{type:"json_object"}};
    if(model==="@cf/zai-org/glm-4.7-flash"){
     modelOptions.chat_template_kwargs={enable_thinking:false,clear_thinking:true};
     modelOptions.reasoning_effort=null;
    }
    const candidate=await env.AI.run(model,modelOptions);
    const message=candidate?.choices?.[0]?.message||candidate?.result?.choices?.[0]?.message||candidate?.response?.choices?.[0]?.message;
    let candidateRaw=message?.content||candidate?.response||candidate?.result?.response||(typeof candidate?.result==="string"?candidate.result:"");
    if(Array.isArray(candidateRaw))candidateRaw=candidateRaw.map(x=>typeof x==="string"?x:(x?.text||"")).join("\\n");
    if(typeof candidateRaw!=="string")candidateRaw="";
    if(candidateRaw.trim()){
     result=candidate; raw=candidateRaw; usedModel=model; break;
    }
    lastError=model+" returned no final text";
   }catch(e){lastError=model+": "+String(e).slice(0,200)}
  }
  if(!result||!raw)return json({ok:false,error:"Cloudflare AI returned no final answer text",detail:lastError,models:modelOrder},502);
  let spec;try{const clean=raw.replace(/^\\s*```(?:json)?\\s*/i,"").replace(/\\s*```\\s*$/,"").trim();spec=JSON.parse(clean)}catch{return json({ok:false,error:"AI returned invalid JSON",detail:raw.slice(0,500)},502)}
  const normalized=normalize(spec,selectedType,textureMode,prompt);
  if(normalized.layers.length<6)return json({ok:false,error:"AI returned fewer than six useful layers. Retry Generate or Improve."},502);
  return json({ok:true,provider:"Cloudflare Workers AI",model:usedModel,mode,requestedType,detectedType:selectedType,style,quality,textureMode,spec:normalized});
 }
};
