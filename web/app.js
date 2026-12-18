const $ = id => document.getElementById(id);
const TEXTURES=[
 {id:"125642517214853",name:"Anime Flame Wisps",role:"4×4 flame flipbook"},
 {id:"115360200531267",name:"Spiral Embers",role:"4×4 spiral flipbook"},
 {id:"7484042555",name:"Cinder Sparks",role:"spark burst"},
 {id:"8388159816",name:"Flame Rings",role:"ring / shockwave"},
 {id:"7511840121",name:"Core Beam",role:"energy streak"},
 {id:"7435090396",name:"Volcanic Smoke",role:"smoke / ash"},
 {id:"104640407878363",name:"Impact Burst",role:"impact / explosion"},
 {id:"7483882144",name:"Embers & Sparks",role:"spark / ember"},
 {id:"7382246703",name:"Energy Beam",role:"beam / streak"},
 {id:"10418703650",name:"Rotating Inferno",role:"spiral / flame"},
 {id:"9922947813",name:"Smoke Mist Cloud",role:"large smoke cloud"},
 {id:"7382243964",name:"Core Flame Streak",role:"fast flame trail"}
];
const DATA={
 Flame:{names:["Flame Rain","Inferno Pillar","Blazing Spear","Solar Detonation","Phoenix Break"],a:[255,91,28],b:[255,196,65],dark:[65,18,8]},
 Ice:{names:["Glacier Rain","Frost Pillar","Crystal Lance","Absolute Nova","Shatter Storm"],a:[80,190,255],b:[220,250,255],dark:[15,55,105]},
 Water:{names:["Tidal Rain","Aqua Pillar","Riptide Lance","Ocean Burst","Leviathan Surge"],a:[25,125,255],b:[100,235,255],dark:[8,35,100]},
 Electric:{names:["Thunder Rain","Volt Pillar","Raijin Spear","Storm Nova","Skybreaker"],a:[255,220,55],b:[190,245,255],dark:[65,45,10]},
 Wind:{names:["Cyclone Rain","Tempest Pillar","Gale Spear","Sky Nova","Hurricane Break"],a:[85,225,175],b:[220,255,240],dark:[20,75,65]},
 Shadow:{names:["Umbral Rain","Abyss Pillar","Night Fang","Eclipse Nova","Void Break"],a:[105,65,170],b:[210,100,240],dark:[22,10,45]},
 Light:{names:["Radiant Rain","Halo Pillar","Dawn Spear","Heaven Nova","Divine Break"],a:[255,225,125],b:[255,255,235],dark:[115,75,20]}
};
let selectedTexture=TEXTURES[0].id,output="",zoom=1,emitEnabled=false;
function notify(msg){const s=$("status");s.textContent="● "+msg;s.classList.add("show");clearTimeout(notify.timer);notify.timer=setTimeout(()=>s.classList.remove("show"),2300);}
function renderLibrary(){
 $("libraryItems").innerHTML=TEXTURES.map(t=>'<button class="library-item '+(selectedTexture===t.id?"selected":"")+'" data-texture="'+t.id+'"><b>'+t.name+'</b><small>rbxassetid://'+t.id+' · '+t.role+'</small></button>').join("");
 $("libraryItems").querySelectorAll("[data-texture]").forEach(b=>b.addEventListener("click",()=>{selectedTexture=b.dataset.texture;$("customTexture").value="";renderLibrary();}));
}
function cleanLua(s){return s.replace(/[\r\n\\"]/g," ").replace(/\s+/g," ").trim().slice(0,100);}
function makeModule(concept,element,profile,count,texture,grid,fps,worldScale){
 const d=DATA[element],types=["Rain","Pillar","Spear","Nova","Phoenix"],cd=[7,10,8,14,18],rad=[15,12,10,22,26],hei=[24,34,16,12,30];
 const skills=d.names.slice(0,count).map((n,i)=>'  ["Skill'+(i+1)+'"]={Name="'+n+'",Type="'+types[i]+'",Cooldown='+cd[i]+',Radius='+rad[i]+'*'+worldScale+',Height='+hei[i]+'*'+worldScale+'},').join("\n");
 const scale=profile==="Optimized"?"0.6":profile==="High"?"1.35":"1";
 const lines=[
'-- AQUIL / AETHERFORGE | '+element.toUpperCase()+' SPRITE FLIPBOOK + 3D VFX',
'-- Concept: '+concept,
'-- Homestead v1 | '+profile+' quality | Single ModuleScript',
'-- Usage: local VFX=require(script.Parent.AquilVFX); VFX.Cast("Skill1",workspace.Target.Position)',
'local TweenService=game:GetService("TweenService")',
'local Debris=game:GetService("Debris")',
'local VFX={}',
'local CONFIG={',
' Element="'+element+'",',
' Primary=Color3.fromRGB('+d.a.join(",")+'),',
' Secondary=Color3.fromRGB('+d.b.join(",")+'),',
' Dark=Color3.fromRGB('+d.dark.join(",")+'),',
' TextureOverride="'+(texture===""?"":"rbxassetid://"+texture)+'",',
' Textures={Smoke="rbxassetid://7435090396",Impact="rbxassetid://104640407878363",Sparks="rbxassetid://7483882144",Beam="rbxassetid://7382246703",Spiral="rbxassetid://10418703650"},',
' FlipbookLayout="'+grid+'",',
' FlipbookFPS='+Math.max(1,Math.min(60,Number(fps)||24))+',',
' ParticleScale='+scale+', CleanupAfter=5,',
' Skills={',
skills,
' }',
'}',
'local function makePart(parent,name,size,cf,color,material,transparency,shape)',
' local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color',
' p.Material=material or Enum.Material.Neon;p.Transparency=transparency or 0',
' p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false',
' if shape then p.Shape=shape end;p.Parent=parent;return p',
'end',
'local function tween(obj,duration,props,style)',
' local t=TweenService:Create(obj,TweenInfo.new(duration,style or Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props);t:Play();return t',
'end',
'local function particle(parent,name,texture,size,life,speed,spread)',
' local e=Instance.new("ParticleEmitter");e.Name=name;e.Texture=(name=="AnimeFlameWisps" and CONFIG.TextureOverride~="" and CONFIG.TextureOverride or texture)',
' e.Color=ColorSequence.new(CONFIG.Primary,CONFIG.Secondary);e.LightEmission=1;e.LightInfluence=0',
' e.Size=size;e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.03),NumberSequenceKeypoint.new(0.65,0.25),NumberSequenceKeypoint.new(1,1)})',
' e.Lifetime=life;e.Speed=speed;e.Rate=0;e.Rotation=NumberRange.new(-180,180);e.RotSpeed=NumberRange.new(-160,160)',
' e.SpreadAngle=Vector2.new(spread,spread);e.EmissionDirection=Enum.NormalId.Top;e.Orientation=Enum.ParticleOrientation.FacingCamera',
' e.FlipbookLayout=Enum.ParticleFlipbookLayout[CONFIG.FlipbookLayout];e.FlipbookFramerate=NumberRange.new(CONFIG.FlipbookFPS,CONFIG.FlipbookFPS)',
' e.FlipbookMode=Enum.ParticleFlipbookMode.Loop;e.FlipbookStartRandom=true;e.Parent=parent;return e',
'end',
'local function root(parent,pos)',
' local p=makePart(parent,"VFX_Root",Vector3.one,CFrame.new(pos),CONFIG.Dark,Enum.Material.SmoothPlastic,1)',
' local a=Instance.new("Attachment");a.Name="SpriteFlipbookAttachment";a.Parent=p',
' local l=Instance.new("PointLight");l.Color=CONFIG.Primary;l.Range=24;l.Brightness=2;l.Parent=p;return p,a',
'end',
'local function ring(parent,pos,r,color,rot)',
' local p=makePart(parent,"3D_Energy_Ring",Vector3.new(.25,r*2,r*2),CFrame.new(pos)*CFrame.Angles(0,0,math.rad(90))*CFrame.Angles(0,math.rad(rot or 0),0),color,Enum.Material.Neon,.1,Enum.PartType.Cylinder)',
' tween(p,.6,{Size=Vector3.new(.07,r*2.5,r*2.5),Transparency=1});Debris:AddItem(p,.75)',
'end',
'local function pillar(parent,pos,h,r)',
' local core=makePart(parent,"3D_Pillar_Core",Vector3.new(r,h,r),CFrame.new(pos+Vector3.new(0,h/2,0))*CFrame.Angles(0,0,math.rad(90)),CONFIG.Primary,Enum.Material.Neon,.08,Enum.PartType.Cylinder)',
' tween(core,.42,{Size=Vector3.new(r*.65,h*1.08,r*.65)},Enum.EasingStyle.Back)',
' for i=1,3 do local y=h*i/4;local q=makePart(parent,"Pillar_Orbit_Ring_"..i,Vector3.new(.22,r*(2+i*.3),r*(2+i*.3)),CFrame.new(pos+Vector3.new(0,y,0))*CFrame.Angles(0,0,math.rad(90)),i==2 and CONFIG.Secondary or CONFIG.Primary,Enum.Material.Neon,.15,Enum.PartType.Cylinder);tween(q,.9+i*.18,{CFrame=q.CFrame*CFrame.Angles(0,math.rad(160*i),0),Transparency=1,Size=q.Size*1.3},Enum.EasingStyle.Sine);Debris:AddItem(q,1.4) end',
' task.delay(.48,function()if core.Parent then tween(core,.6,{Transparency=1,Size=Vector3.new(.08,h*1.2,.08)})end end);Debris:AddItem(core,1.2)',
'end',
'local function spear(parent,fromPos,toPos,r)',
' local delta=toPos-fromPos;if delta.Magnitude<.1 then delta=Vector3.new(0,0,-1)end;local mid=fromPos+delta*.5',
' local shaft=makePart(parent,"3D_Energy_Spear",Vector3.new(r,r,delta.Magnitude),CFrame.lookAt(mid,toPos),CONFIG.Primary,Enum.Material.Neon,.06)',
' local tip=makePart(parent,"Spear_Impact_Core",Vector3.one*r*2,CFrame.new(toPos),CONFIG.Secondary,Enum.Material.Neon,.02,Enum.PartType.Ball)',
' local a=Instance.new("Attachment");a.Parent=shaft;local b=Instance.new("Attachment");b.Parent=tip',
' local beam=Instance.new("Beam");beam.Name="Spear_Trail";beam.Attachment0=a;beam.Attachment1=b;beam.Color=ColorSequence.new(CONFIG.Primary,CONFIG.Secondary);beam.LightEmission=1;beam.Width0=r*.7;beam.Width1=.08;beam.FaceCamera=true;beam.Parent=parent',
' tween(shaft,.4,{Transparency=1,Size=Vector3.new(.05,.05,delta.Magnitude)});tween(tip,.4,{Transparency=1,Size=Vector3.one*r*5});Debris:AddItem(shaft,.5);Debris:AddItem(tip,.5)',
'end',
'local function nova(parent,pos,r)',
' local core=makePart(parent,"3D_Nova_Core",Vector3.one*2,CFrame.new(pos),CONFIG.Secondary,Enum.Material.Neon,.02,Enum.PartType.Ball)',
' local l=Instance.new("PointLight");l.Color=CONFIG.Primary;l.Range=r*2;l.Brightness=4;l.Parent=core',
' tween(core,.45,{Size=Vector3.one*r*.6,Transparency=.3},Enum.EasingStyle.Back);ring(parent,pos,r,CONFIG.Primary,0);ring(parent,pos+Vector3.new(0,.15,0),r*.72,CONFIG.Secondary,35)',
' task.delay(.45,function()if core.Parent then tween(core,.35,{Transparency=1,Size=Vector3.one})end end);Debris:AddItem(core,.9)',
'end',
'local function phoenix(parent,pos,h,r)',
' pillar(parent,pos,h,r*.7)',
' for _,side in ipairs({-1,1})do local wing=makePart(parent,"3D_Phoenix_Wing",Vector3.new(r*1.8,.35,r*.55),CFrame.new(pos+Vector3.new(side*r*.8,h*.55,0))*CFrame.Angles(0,0,math.rad(side*-28)),CONFIG.Secondary,Enum.Material.Neon,.12);tween(wing,.72,{CFrame=wing.CFrame*CFrame.new(side*r,h*.2,0),Transparency=1,Size=wing.Size*.2},Enum.EasingStyle.Quint);Debris:AddItem(wing,.9)end',
' ring(parent,pos,r*2,CONFIG.Secondary,20)',
'end',
'local function create(skill,pos,target)',
' local folder=Instance.new("Folder");folder.Name="AQUIL_'+element+'_VFX_"..skill.Type;folder.Parent=workspace',
' local anchor,att=root(folder,pos);local scale=CONFIG.ParticleScale',
' local smoke=particle(att,"Smoke_Flipbook",CONFIG.Textures.Smoke,NumberSequence.new({NumberSequenceKeypoint.new(0,3),NumberSequenceKeypoint.new(1,10)}),NumberRange.new(1.2,2),NumberRange.new(3,7),25)',
' local impact=particle(att,"Impact_Flipbook",CONFIG.Textures.Impact,NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.5,8),NumberSequenceKeypoint.new(1,14)}),NumberRange.new(.35,.7),NumberRange.new(0,2),15)',
' local sparks=particle(att,"Spark_Flipbook",CONFIG.SpriteLibrary.Sparks,NumberSequence.new({NumberSequenceKeypoint.new(0,.25),NumberSequenceKeypoint.new(1,1.3)}),NumberRange.new(.35,.8),NumberRange.new(10,24),45)',
' local wisps=particle(att,"AnimeFlameWisps",CONFIG.SpriteLibrary.Flame,NumberSequence.new({NumberSequenceKeypoint.new(0,2),NumberSequenceKeypoint.new(1,5)}),NumberRange.new(.5,.8),NumberRange.new(10,20),15)',
' local spiral=particle(att,"SpiralEmbers",CONFIG.SpriteLibrary.Spiral,NumberSequence.new({NumberSequenceKeypoint.new(0,.5),NumberSequenceKeypoint.new(1,2.5)}),NumberRange.new(.6,.6),NumberRange.new(5,15),30)',
' local flameRings=particle(att,"FlameRings",CONFIG.SpriteLibrary.Rings,NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(1,6)}),NumberRange.new(.3,.3),NumberRange.new(0,0),0)',
' local coreBeam=particle(att,"CoreBeam",CONFIG.SpriteLibrary.Core,NumberSequence.new({NumberSequenceKeypoint.new(0,.5),NumberSequenceKeypoint.new(1,3)}),NumberRange.new(.4,.4),NumberRange.new(20,30),5)',
' wisps:Emit(math.floor(18*scale));spiral:Emit(math.floor(16*scale));flameRings:Emit(math.floor(6*scale));coreBeam:Emit(math.floor(12*scale))',
' impact:Emit(math.floor((skill.Type=="Nova" and 28 or 16)*scale));sparks:Emit(math.floor((skill.Type=="Pillar" and 36 or 24)*scale));smoke:Emit(math.floor(10*scale))',
' Debris:AddItem(smoke,2.5);Debris:AddItem(impact,1.5);Debris:AddItem(sparks,1.5);Debris:AddItem(wisps,1.5);Debris:AddItem(spiral,1.5);Debris:AddItem(flameRings,1);Debris:AddItem(coreBeam,1.2)',
' if skill.Type=="Rain"then ring(folder,pos,skill.Radius,CONFIG.Primary);for i=1,8 do local a=math.pi*2*i/8;local off=Vector3.new(math.cos(a)*skill.Radius*.65,skill.Height,math.sin(a)*skill.Radius*.65);local m=makePart(folder,"3D_Falling_Meteor",Vector3.new(1.8,4.5,1.8),CFrame.new(pos+off),CONFIG.Primary,Enum.Material.Neon,.03,Enum.PartType.Ball);tween(m,.58,{CFrame=CFrame.new(pos+Vector3.new(off.X*.3,1,off.Z*.3)),Size=Vector3.one*.15,Transparency=1},Enum.EasingStyle.Quint);Debris:AddItem(m,.7)end',
' elseif skill.Type=="Pillar"then pillar(folder,pos,skill.Height,skill.Radius*.32)',
' elseif skill.Type=="Spear"then spear(folder,pos+Vector3.new(0,4,0),target or pos+Vector3.new(0,0,-skill.Radius*2),skill.Radius*.16)',
' elseif skill.Type=="Nova"then nova(folder,pos,skill.Radius)',
' elseif skill.Type=="Phoenix"then phoenix(folder,pos,skill.Height,skill.Radius*.4)end',
' Debris:AddItem(folder,CONFIG.CleanupAfter);return folder',
'end',
'function VFX.Cast(key,pos,target)',
' local skill=CONFIG.Skills[key];if not skill then return false,"Unknown skill key"end',
' if typeof(pos)~="Vector3"then return false,"position must be a Vector3"end',
' if target~=nil and typeof(target)~="Vector3"then return false,"target must be a Vector3"end',
' create(skill,pos,target);return true',
'end',
'function VFX.GetSkills()return table.clone(CONFIG.Skills)end',
'return VFX'
 ];
 return lines.join("\n");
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
 $("copy").disabled=false;$("preview").classList.add("active");emitEnabled=true;notify("MODULESCRIPT GENERATED · FLIPBOOK + 3D VFX");
});
$("copy").addEventListener("click",async()=>{if(!output)return;try{await navigator.clipboard.writeText(output);notify("LUAU CODE COPIED");}catch{const a=document.createElement("textarea");a.value=output;document.body.appendChild(a);a.select();document.execCommand("copy");a.remove();notify("CODE COPIED");}});
$("menuBtn").addEventListener("click",()=>{$("libraryModal").hidden=false;renderLibrary();});
renderLibrary();updateCount();