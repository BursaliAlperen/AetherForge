const $ = id => document.getElementById(id);
const TEXTURES=[
 {id:"125642517214853",name:"Anime Flame Wisps",role:"flipbook flame"},
 {id:"115360200531267",name:"Spiral Embers",role:"flipbook spiral"},
 {id:"7484042555",name:"Cinder Sparks",role:"sparks"},
 {id:"8388159816",name:"Flame Rings",role:"shockwave ring"},
 {id:"7511840121",name:"Core Beam",role:"beam texture"},
 {id:"7435090396",name:"Volcanic Smoke",role:"smoke"},
 {id:"104640407878363",name:"Impact Burst",role:"impact"},
 {id:"7483882144",name:"Embers & Sparks",role:"embers"},
 {id:"7382246703",name:"Energy Beam",role:"beam streak"},
 {id:"10418703650",name:"Rotating Inferno",role:"rotating flame"},
 {id:"9922947813",name:"Smoke Mist Cloud",role:"smoke cloud"},
 {id:"7382243964",name:"Core Flame Streak",role:"flame trail"}
];
const DATA={
 Flame:{a:[255,91,28],b:[255,196,65],dark:[65,18,8]},
 Ice:{a:[80,190,255],b:[220,250,255],dark:[15,55,105]},
 Water:{a:[25,125,255],b:[100,235,255],dark:[8,35,100]},
 Electric:{a:[255,220,55],b:[190,245,255],dark:[65,45,10]},
 Wind:{a:[85,225,175],b:[220,255,240],dark:[20,75,65]},
 Shadow:{a:[105,65,170],b:[210,100,240],dark:[22,10,45]},
 Light:{a:[255,225,125],b:[255,255,235],dark:[115,75,20]}
};
const ARCHETYPES={
 beam:{name:"Beam",aliases:["beam","laser","ray","kamehameha","energy line"],description:"A long, directional 3D beam with a tapered core, outer glow, traveling pulse and impact flare."},
 crater:{name:"Crater",aliases:["crater","ground slam","meteor crater","earth impact"],description:"A ground-centered impact with a wide broken-looking 3D rim, debris chunks, dust plume and expanding shock ring."},
 fireball:{name:"Fireball",aliases:["fireball","flame projectile","fire orb","flaming projectile"],description:"A moving spherical projectile with layered flame particles, ember trail and a large impact burst."},
 shockwave:{name:"Shockwave",aliases:["shockwave","shock wave","blast wave","wave ring","sonic boom"],description:"A broad expanding ground-plane ring with a second offset ring, dust wall and outward debris."},
 pillar:{name:"Pillar",aliases:["pillar","column","eruption","volcanic pillar"],description:"A tall vertical cylinder core with orbiting rings, flame wisps and rising smoke."},
 rain:{name:"Rain",aliases:["rain","shower","barrage","falling"],description:"Multiple individually animated falling projectiles that impact around a target zone."},
 spear:{name:"Spear",aliases:["spear","lance","javelin","piercing"],description:"A directional elongated 3D projectile with pointed tip, trail and impact flash."},
 craterstorm:{name:"Crater Storm",aliases:["crater storm","multiple craters"],description:"A sequence of separate ground impacts, each producing its own crater geometry and dust."},
 nova:{name:"Nova",aliases:["nova","explosion","detonation","burst"],description:"A bright expanding 3D core, radial rings and outward particle burst."},
 aura:{name:"Aura",aliases:["aura","surrounding aura","power up"],description:"A persistent layered character-centered aura with orbiting bands and rising particles."}
};
let selectedTexture=TEXTURES[0].id,output="",zoom=1,emitEnabled=false;
function notify(msg){const s=$("status");s.textContent="● "+msg;s.classList.add("show");clearTimeout(notify.timer);notify.timer=setTimeout(()=>s.classList.remove("show"),2300);}
function renderLibrary(){
 $("libraryItems").innerHTML=TEXTURES.map(t=>'<button class="library-item '+(selectedTexture===t.id?"selected":"")+'" data-texture="'+t.id+'"><b>'+t.name+'</b><small>rbxassetid://'+t.id+' · '+t.role+'</small></button>').join("");
 $("libraryItems").querySelectorAll("[data-texture]").forEach(b=>b.addEventListener("click",()=>{selectedTexture=b.dataset.texture;$("customTexture").value="";renderLibrary();}));
}
function cleanLua(s){return s.replace(/[\\r\\n\\"]/g," ").replace(/\\s+/g," ").trim().slice(0,100);}
function inferTypes(prompt,count){
 const p=prompt.toLowerCase();
 const found=[];
 for(const [key,v] of Object.entries(ARCHETYPES)){
   if(v.aliases.some(a=>p.includes(a)) && !found.includes(key))found.push(key);
 }
 if(!found.length) return ["fireball","shockwave","pillar","beam","nova"].slice(0,count);
 return found.slice(0,count);
}
function makeModule(concept,element,profile,count,texture,grid,fps,worldScale){
 const d=DATA[element]||DATA.Flame,types=inferTypes(concept,count);
 const tex=texture?"rbxassetid://"+texture:"";
 const particleScale=profile==="Optimized"?.7:profile==="High"?1.25:1.7;
 const skills=types.map((key,i)=>{const a=ARCHETYPES[key];return ' ["Skill'+(i+1)+'"]={Name="'+a.name+'",Type="'+a.name+'",Cooldown='+(6+i*2)+',Radius='+(14+i*4)+'*'+worldScale+',Height='+(20+i*5)+'*'+worldScale+'}, -- '+a.description;}).join("\\n");
 const L=[
'-- AQUIL / AETHERFORGE | PROMPT-MATCHED 3D + SPRITE VFX',
'-- Concept: '+concept,'-- Element: '+element+' | Homestead v1 | '+profile,
'-- Output is one ModuleScript. Run locally in Studio: local VFX=require(path.To.Module); VFX.Cast("Skill1",position,targetPosition)',
'local TweenService=game:GetService("TweenService")','local Debris=game:GetService("Debris")','local RunService=game:GetService("RunService")',
'local VFX={}',
'local C={Primary=Color3.fromRGB('+d.a.join(",")+'),Secondary=Color3.fromRGB('+d.b.join(",")+'),Dark=Color3.fromRGB('+d.dark.join(",")+'),',
'Texture="'+tex+'",Smoke="rbxassetid://7435090396",Impact="rbxassetid://104640407878363",Sparks="rbxassetid://7483882144",',
'BeamTexture="rbxassetid://7382246703",Ring="rbxassetid://8388159816",Flame="rbxassetid://125642517214853",Spiral="rbxassetid://115360200531267",',
'Grid="'+grid+'",FPS='+Math.max(1,Math.min(60,Number(fps)||24))+',Scale='+particleScale+'}',
'local SKILLS={',skills,'}',
'local function part(parent,name,size,cf,color,shape,trans)',
' local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=Enum.Material.Neon;p.Transparency=trans or 0;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;if shape then p.Shape=shape end;p.Parent=parent;return p end',
'local function tw(o,t,props,style)local x=TweenService:Create(o,TweenInfo.new(t,style or Enum.EasingStyle.Quart,Enum.EasingDirection.Out),props);x:Play();return x end',
'local function emitter(parent,name,texture,size,life,speed,spread,rate)',
' local e=Instance.new("ParticleEmitter");e.Name=name;e.Texture=(C.Texture~="" and name=="PromptTexture" and C.Texture or texture);e.Color=ColorSequence.new(C.Primary,C.Secondary);e.LightEmission=1;e.LightInfluence=0;e.Size=size;e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.7,.2),NumberSequenceKeypoint.new(1,1)});e.Lifetime=life;e.Speed=speed;e.SpreadAngle=Vector2.new(spread,spread);e.Rate=0;e.Rotation=NumberRange.new(-180,180);e.RotSpeed=NumberRange.new(-240,240);e.Orientation=Enum.ParticleOrientation.FacingCamera;e.FlipbookLayout=Enum.ParticleFlipbookLayout[C.Grid] or Enum.ParticleFlipbookLayout.None;e.FlipbookFramerate=NumberRange.new(C.FPS,C.FPS);e.FlipbookMode=Enum.ParticleFlipbookMode.Loop;e.FlipbookStartRandom=true;e.Parent=parent;if rate and rate>0 then e:Emit(rate)end;return e end',
'local function container(pos,name)local f=Instance.new("Folder");f.Name="AQUIL_"..name;f.Parent=workspace;local root=part(f,"InvisibleVFXRoot",Vector3.one,CFrame.new(pos),C.Dark, nil,1);local at=Instance.new("Attachment");at.Parent=root;return f,root,at end',
'local function cleanup(f,t)Debris:AddItem(f,t or 5)end',
'local function ring(parent,pos,r,y,color,thick)',
' local pieces=20;local startRadius=r*.18;local finishRadius=r;local folder=Instance.new("Folder");folder.Name="3D_RingSegments";folder.Parent=parent',
' for i=1,pieces do local angle=(math.pi*2/pieces)*i;local p=part(folder,"Shockwave_Ring_Segment",Vector3.new(math.max(.18,thick or .35),.22,math.max(1,r*.22)),CFrame.new(pos+Vector3.new(math.cos(angle)*startRadius,y or .25,math.sin(angle)*startRadius))*CFrame.Angles(0,-angle,0),color)',
' tw(p,.62,{CFrame=CFrame.new(pos+Vector3.new(math.cos(angle)*finishRadius,y or .25,math.sin(angle)*finishRadius))*CFrame.Angles(0,-angle,0),Transparency=1,Size=Vector3.new(math.max(.08,(thick or .35)*.25),.08,math.max(.3,r*.1))}) end;Debris:AddItem(folder,.75);return folder end',
'local function dust(at,n)emitter(at,"DustCloud",C.Smoke,NumberSequence.new({NumberSequenceKeypoint.new(0,3),NumberSequenceKeypoint.new(1,12)}),NumberRange.new(1,1.6),NumberRange.new(4,9),35,n or 24)end',
'local function sparks(at,n)emitter(at,"HotSparks",C.Sparks,NumberSequence.new({NumberSequenceKeypoint.new(0,.3),NumberSequenceKeypoint.new(1,1.5)}),NumberRange.new(.3,.8),NumberRange.new(12,25),65,n or 36)end',
'local function flame(at,n)emitter(at,"PromptTexture",C.Flame,NumberSequence.new({NumberSequenceKeypoint.new(0,2),NumberSequenceKeypoint.new(1,6)}),NumberRange.new(.5,.9),NumberRange.new(8,17),22,n or 30);emitter(at,"SpiralEmbers",C.Spiral,NumberSequence.new({NumberSequenceKeypoint.new(0,.5),NumberSequenceKeypoint.new(1,3)}),NumberRange.new(.5,.8),NumberRange.new(5,13),35,18)end',
'local function beam(f,from,to,r)',
' local delta=to-from;if delta.Magnitude<1 then to=from+Vector3.new(0,0,-60);delta=to-from end;local mid=(from+to)/2;',
' local core=part(f,"BEAM_Core",Vector3.new(r,r,delta.Magnitude),CFrame.lookAt(mid,to),C.Secondary);local outer=part(f,"BEAM_OuterGlow",Vector3.new(r*2.8,r*2.8,delta.Magnitude),core.CFrame,C.Primary,nil,.55);',
' local a=Instance.new("Attachment");a.Position=Vector3.new(0,0,-delta.Magnitude/2);a.Parent=core;local b=Instance.new("Attachment");b.Position=Vector3.new(0,0,delta.Magnitude/2);b.Parent=core;',
' local tr=Instance.new("Trail");tr.Attachment0=a;tr.Attachment1=b;tr.Lifetime=.18;tr.Color=ColorSequence.new(C.Secondary,C.Primary);tr.LightEmission=1;tr.Parent=core;',
' local hit=part(f,"BEAM_ImpactFlare",Vector3.one*r*4,CFrame.new(to),C.Secondary,Enum.PartType.Ball);tw(hit,.45,{Size=Vector3.one*r*10,Transparency=1});tw(core,.55,{Transparency=1});tw(outer,.55,{Transparency=1});Debris:AddItem(hit,.6)',
'end',
'local function crater(f,pos,r)',
' local ground=part(f,"CRATER_BrokenRim",Vector3.new(.8,r*2,r*2),CFrame.new(pos+Vector3.new(0,.25,0))*CFrame.Angles(0,0,math.pi/2),C.Dark,Enum.PartType.Cylinder,.12);',
' local inner=part(f,"CRATER_InnerBowl",Vector3.new(.35,r*1.45,r*1.45),ground.CFrame,C.Primary,Enum.PartType.Cylinder,.22);',
' tw(ground,.5,{Size=Vector3.new(.35,r*2.3,r*2.3),Transparency=.25});tw(inner,.65,{Size=Vector3.new(.12,r*1.65,r*1.65),Transparency=1});',
' for i=1,12 do local ang=math.pi*2*i/12;local h=math.random(3,8);local rock=part(f,"CRATER_Debris",Vector3.new(math.random(2,4),h,math.random(2,4)),CFrame.new(pos+Vector3.new(math.cos(ang)*r*.8,1,math.sin(ang)*r*.8))*CFrame.Angles(math.random(),math.random(),math.random()),C.Dark);tw(rock,.7,{Position=rock.Position+Vector3.new(math.cos(ang)*r*.25,math.random(3,9),math.sin(ang)*r*.25),Transparency=1,Size=Vector3.one*.2});Debris:AddItem(rock,.8)end',
' ring(f,pos,r*1.7,.35,C.Primary,.45);',
'end',
'local function shockwave(f,pos,r,at)',
' ring(f,pos,r,.35,C.Primary,.45);ring(f,pos,r*.72,1.1,C.Secondary,.22);dust(at,35);sparks(at,28);',
' for i=1,16 do local a=math.pi*2*i/16;local p=part(f,"SHOCKWAVE_DustShard",Vector3.new(.6,2,1),CFrame.new(pos+Vector3.new(math.cos(a)*r*.3,1,math.sin(a)*r*.3)),C.Secondary);tw(p,.55,{Position=pos+Vector3.new(math.cos(a)*r,math.random(2,5),math.sin(a)*r),Transparency=1});Debris:AddItem(p,.65)end end',
'local function fireball(f,pos,target,r,at)',
' local dir=(target-pos);if dir.Magnitude<1 then dir=Vector3.new(0,0,-50)end;local orb=part(f,"FIREBALL_3D_Core",Vector3.one*r,CFrame.new(pos),C.Secondary,Enum.PartType.Ball);',
' local glow=part(f,"FIREBALL_OuterFlame",Vector3.one*r*1.7,orb.CFrame,C.Primary,Enum.PartType.Ball,.35);local a=Instance.new("Attachment");a.Parent=orb;emitter(a,"FireballTrail",C.Flame,NumberSequence.new(2,5),NumberRange.new(.4,.7),NumberRange.new(5,12),25,45);',
' local dest=pos+dir.Unit*math.min(dir.Magnitude,100);local duration=math.clamp(dir.Magnitude/100,.25,.8);tw(orb,duration,{CFrame=CFrame.new(dest),Size=Vector3.one*.2});tw(glow,duration,{CFrame=CFrame.new(dest),Size=Vector3.one*.3,Transparency=1});',
' task.delay(duration,function()if f.Parent then shockwave(f,dest,r*2,at);crater(f,dest,r*1.2)end end)end',
'local function pillar(f,pos,h,r,at)',
' local core=part(f,"PILLAR_3D_Core",Vector3.new(r,h,r),CFrame.new(pos+Vector3.new(0,h/2,0))*CFrame.Angles(0,0,math.pi/2),C.Primary,Enum.PartType.Cylinder,.08);',
' for i=1,3 do ring(f,pos+Vector3.new(0,h*i/4,0),r*(1+i*.2),0,i==2 and C.Secondary or C.Primary,.25)end;flame(at,55);dust(at,22);tw(core,.8,{Transparency=1,Size=Vector3.new(.1,h*1.1,.1)});end',
'local function castType(kind,f,pos,target,r,h,at)',
' if kind=="Beam" then beam(f,pos+Vector3.new(0,h*.5,0),target or pos+Vector3.new(0,0,-r*5),r*.22)',
' elseif kind=="Crater" then crater(f,pos,r);dust(at,45);sparks(at,45)',
' elseif kind=="Fireball" then fireball(f,pos,target or pos+Vector3.new(0,0,-r*5),r,at)',
' elseif kind=="Shockwave" then shockwave(f,pos,r,at)',
' elseif kind=="Pillar" then pillar(f,pos,h,r,at)',
' elseif kind=="Rain" then for i=1,10 do local off=Vector3.new(math.random(-r,r),h+math.random(5,18),math.random(-r,r));local m=part(f,"RAIN_FallingProjectile",Vector3.new(2,4,2),CFrame.new(pos+off),C.Primary,Enum.PartType.Ball);tw(m,.55,{Position=pos+Vector3.new(off.X*.2,1,off.Z*.2),Transparency=1,Size=Vector3.one*.1});Debris:AddItem(m,.65)end;shockwave(f,pos,r*.8,at)',
' elseif kind=="Spear" then beam(f,pos+Vector3.new(0,h*.5,0),target or pos+Vector3.new(0,0,-r*5),r*.12)',
' elseif kind=="Crater Storm" then for i=1,4 do local off=Vector3.new(math.random(-r,r),0,math.random(-r,r));task.delay(i*.18,function()if f.Parent then crater(f,pos+off,r*.45)end end)end',
' elseif kind=="Nova" then local core=part(f,"NOVA_3D_Core",Vector3.one*2,CFrame.new(pos),C.Secondary,Enum.PartType.Ball);tw(core,.35,{Size=Vector3.one*r,Transparency=.25},Enum.EasingStyle.Back);shockwave(f,pos,r,at);task.delay(.35,function()if core.Parent then tw(core,.3,{Size=Vector3.one*.1,Transparency=1})end end)',
' elseif kind=="Aura" then for i=1,3 do ring(f,pos+Vector3.new(0,i*2,0),r*(.55+i*.2),i*1.5,C.Primary,.2)end;flame(at,60)',
' end end',
'function VFX.Cast(key,position,targetPosition)',
' local skill=SKILLS[key];if not skill then return false,"Unknown skill key"end;if typeof(position)~="Vector3"then return false,"position must be Vector3"end;if targetPosition~=nil and typeof(targetPosition)~="Vector3"then return false,"targetPosition must be Vector3"end',
' local f,root,at=container(position,skill.Type);castType(skill.Type,f,position,targetPosition,skill.Radius,skill.Height,at);cleanup(f,4);return true,f',
'end',
'function VFX.GetSkills()return table.clone(SKILLS)end',
'return VFX'
 ];
 return L.join("\n");
}
function updateCount(){$("countText").textContent=String($("concept").value.length);}
$("concept").addEventListener("input",updateCount);
$("themeBtn").addEventListener("click",()=>$("themeModal").hidden=false);
document.querySelectorAll("[data-close]").forEach(b=>b.addEventListener("click",()=>b.closest(".modal-backdrop").hidden=true));
document.querySelectorAll(".modal-backdrop").forEach(m=>m.addEventListener("click",e=>{if(e.target===m)m.hidden=true;}));
$("homesteadChoice").addEventListener("click",()=>{$("themeLabel").textContent="Homestead v1 (7x0)";$("themeModal").hidden=true;notify("HOMESTEAD V1 ACTIVE");});
$("emitBtn").addEventListener("click",()=>{emitEnabled=!emitEnabled;$("preview").classList.toggle("active",emitEnabled);notify(emitEnabled?"EMIT PREVIEW ON":"EMIT PREVIEW OFF");});
$("zoomBtn").addEventListener("click",()=>{zoom=zoom>=1.5?1:zoom+.25;$("preview").style.scale=String(zoom);notify("PREVIEW ZOOM "+Math.round(zoom*100)+"%");});
$("clear").addEventListener("click",()=>{$("concept").value="";updateCount();output="";$("copy").disabled=true;notify("PROMPT CLEARED");});
$("applyTexture").addEventListener("click",()=>{const c=$("customTexture").value.trim();if(c&&!/^rbxassetid:\/\/\d+$/.test(c)){notify("INVALID TEXTURE ID");return;}if(c)selectedTexture=c.replace("rbxassetid://","");$("libraryModal").hidden=true;notify("FLIPBOOK SETTINGS APPLIED");});
$("generate").addEventListener("click",()=>{
 const concept=cleanLua($("concept").value);if(!concept){notify("INSERT A PROMPT FIRST");return;}
 const custom=$("customTexture").value.trim();if(custom&&!/^rbxassetid:\/\/\d+$/.test(custom)){notify("INVALID TEXTURE ID");return;}
 const texture=custom?custom.replace("rbxassetid://",""):selectedTexture;
 output=makeModule(concept,$("elementSelect").value,$("qualitySelect").value,Number($("skillCount").value),texture,$("flipGrid").value,$("flipFps").value,Number($("worldScale").value));
 $("copy").disabled=false;$("preview").classList.add("active");emitEnabled=true;notify("PROMPT-MATCHED MODULE GENERATED");
});
$("copy").addEventListener("click",async()=>{if(!output)return;try{await navigator.clipboard.writeText(output);notify("LUAU CODE COPIED");}catch{const a=document.createElement("textarea");a.value=output;document.body.appendChild(a);a.select();document.execCommand("copy");a.remove();notify("CODE COPIED");}});
$("menuBtn").addEventListener("click",()=>{$("libraryModal").hidden=false;renderLibrary();});
renderLibrary();updateCount();
