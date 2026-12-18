const $ = (id) => document.getElementById(id);
let element = "Flame";
let output = "";

$("elements").addEventListener("click", (event) => {
  const button = event.target.closest("[data-el]");
  if (!button) return;
  element = button.dataset.el;
  document.querySelectorAll("[data-el]").forEach((item) => item.classList.toggle("active", item === button));
});

const DATA = {
  Flame: {names:["Flame Rain","Inferno Pillar","Blazing Spear","Solar Detonation","Phoenix Break"],a:[255,91,28],b:[255,196,65],dark:[65,18,8]},
  Ice: {names:["Glacier Rain","Frost Pillar","Crystal Lance","Absolute Nova","Shatter Storm"],a:[80,190,255],b:[220,250,255],dark:[15,55,105]},
  Water: {names:["Tidal Rain","Aqua Pillar","Riptide Lance","Ocean Burst","Leviathan Surge"],a:[25,125,255],b:[100,235,255],dark:[8,35,100]},
  Electric: {names:["Thunder Rain","Volt Pillar","Raijin Spear","Storm Nova","Skybreaker"],a:[255,220,55],b:[190,245,255],dark:[65,45,10]},
  Wind: {names:["Cyclone Rain","Tempest Pillar","Gale Spear","Sky Nova","Hurricane Break"],a:[85,225,175],b:[220,255,240],dark:[20,75,65]},
  Shadow: {names:["Umbral Rain","Abyss Pillar","Night Fang","Eclipse Nova","Void Break"],a:[105,65,170],b:[210,100,240],dark:[22,10,45]},
  Light: {names:["Radiant Rain","Halo Pillar","Dawn Spear","Heaven Nova","Divine Break"],a:[255,225,125],b:[255,255,235],dark:[115,75,20]}
};

function makeModule(concept, count, profile, texture) {
  const d = DATA[element];
  const rgbA = d.a.join(", ");
  const rgbB = d.b.join(", ");
  const rgbDark = d.dark.join(", ");
  const skillTypes = ["Rain","Pillar","Spear","Nova","Phoenix"];
  const cooldowns = [7,10,8,14,18];
  const radii = [15,12,10,22,26];
  const heights = [24,34,16,12,30];
  const rows = d.names.slice(0,count).map((name,i) =>
    '    ["Skill'+(i+1)+'"] = {Name="'+name+'", Type="'+skillTypes[i]+'", Cooldown='+cooldowns[i]+', Radius='+radii[i]+', Height='+heights[i]+'},'
  ).join("\n");

  const L = [
'-- AETHERFORGE | '+element.toUpperCase()+' 3D VFX MODULE',
'-- Concept: '+concept,
'-- Profile: '+profile,
'-- Single copy-ready ModuleScript. Creates real 3D Roblox Instances.',
'-- Usage: local VFX = require(path.To.Module); VFX.Cast("Skill1", workspace.Part.Position)',
'-- Visuals only: implement damage and hit validation separately on the server.',
'',
'local TweenService = game:GetService("TweenService")',
'local Debris = game:GetService("Debris")',
'local VFX = {}',
'',
'local CONFIG = {',
'  Primary = Color3.fromRGB('+rgbA+'),',
'  Secondary = Color3.fromRGB('+rgbB+'),',
'  Dark = Color3.fromRGB('+rgbDark+'),',
'  TextureOverride = "'+texture+'",',
'  Profile = "'+profile+'",',
'  ParticleScale = '+(profile === "Optimized" ? "0.65" : profile === "High" ? "1.3" : "1")+',
'  Skills = {',
rows,
'  },',
'}',
'',
'local function makePart(parent, name, size, cf, color, material, transparency, shape)',
'  local p = Instance.new("Part")',
'  p.Name, p.Size, p.CFrame = name, size, cf',
'  p.Color, p.Material = color, material or Enum.Material.Neon',
'  p.Transparency = transparency or 0',
'  p.Anchored = true',
'  p.CanCollide, p.CanTouch, p.CanQuery = false, false, false',
'  p.CastShadow = false',
'  if shape then p.Shape = shape end',
'  p.Parent = parent',
'  return p',
'end',
'',
'local function tween(p, duration, props, style)',
'  local t = TweenService:Create(p, TweenInfo.new(duration, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)',
'  t:Play()',
'  return t',
'end',
'',
'local function emitter(parent, name, texture, color, size, life, speed, spread)',
'  local e = Instance.new("ParticleEmitter")',
'  e.Name, e.Texture = name, (CONFIG.TextureOverride ~= "" and CONFIG.TextureOverride or texture)',
'  e.Color = ColorSequence.new(color, CONFIG.Secondary)',
'  e.LightEmission, e.LightInfluence = 1, 0',
'  e.Size = size',
'  e.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0,0.05),NumberSequenceKeypoint.new(0.65,0.25),NumberSequenceKeypoint.new(1,1)})',
'  e.Lifetime, e.Speed = life, speed',
'  e.Rate = 0',
'  e.Rotation, e.RotSpeed = NumberRange.new(-180,180), NumberRange.new(-140,140)',
'  e.SpreadAngle = Vector2.new(spread,spread)',
'  e.EmissionDirection = Enum.NormalId.Top',
'  e.Orientation = Enum.ParticleOrientation.FacingCamera',
'  e.Parent = parent',
'  return e',
'end',
'',
'local function groundRing(parent, pos, radius, color)',
'  local ring = makePart(parent,"3D_Ground_Ring",Vector3.new(0.3,radius*2,radius*2),CFrame.new(pos)*CFrame.Angles(0,0,math.rad(90)),color,Enum.Material.Neon,0.12,Enum.PartType.Cylinder)',
'  tween(ring,0.55,{Size=Vector3.new(0.12,radius*2.5,radius*2.5),Transparency=1})',
'  Debris:AddItem(ring,0.7)',
'end',
'',
'local function energyBeam(parent,fromPos,toPos)',
'  local fromPart=makePart(parent,"Beam_Origin",Vector3.one,CFrame.new(fromPos),CONFIG.Primary,Enum.Material.SmoothPlastic,1)',
'  local toPart=makePart(parent,"Beam_Target",Vector3.one,CFrame.new(toPos),CONFIG.Secondary,Enum.Material.SmoothPlastic,1)',
'  local a0=Instance.new("Attachment"); a0.Parent=fromPart',
'  local a1=Instance.new("Attachment"); a1.Parent=toPart',
'  local beam=Instance.new("Beam")',
'  beam.Name="3D_Energy_Beam"; beam.Attachment0=a0; beam.Attachment1=a1',
'  beam.Color=ColorSequence.new(CONFIG.Primary,CONFIG.Secondary)',
'  beam.LightEmission=1; beam.LightInfluence=0; beam.FaceCamera=true',
'  beam.Width0=2.6; beam.Width1=0.15; beam.CurveSize0=2; beam.CurveSize1=-2',
'  beam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.05),NumberSequenceKeypoint.new(1,1)})',
'  beam.Parent=parent',
'  Debris:AddItem(fromPart,0.55); Debris:AddItem(toPart,0.55)',
'end',
''
'local function pillar(parent,pos,height,radius)',
'  local core = makePart(parent,"3D_Element_Pillar",Vector3.new(radius,2,radius),CFrame.new(pos+Vector3.new(0,1,0))*CFrame.Angles(0,0,math.rad(90)),CONFIG.Primary,Enum.Material.Neon,0.08,Enum.PartType.Cylinder)',
'  tween(core,0.4,{Size=Vector3.new(radius*0.7,height,radius*0.7),CFrame=CFrame.new(pos+Vector3.new(0,height/2,0))},Enum.EasingStyle.Back)',
'  task.delay(0.45,function() if core.Parent then tween(core,0.55,{Transparency=1,Size=Vector3.new(0.1,height*1.2,0.1)}) end end)',
'  for i=1,3 do',
'    local r=makePart(parent,"3D_Rotating_Ring",Vector3.new(0.22,radius*(1.5+i*0.2),radius*(1.5+i*0.2)),CFrame.new(pos+Vector3.new(0,height*i/4,0))*CFrame.Angles(0,0,math.rad(90)),i==2 and CONFIG.Secondary or CONFIG.Primary,Enum.Material.Neon,0.16,Enum.PartType.Cylinder)',
'    tween(r,0.9+i*0.2,{CFrame=r.CFrame*CFrame.Angles(0,math.rad(180*i),0),Transparency=1,Size=r.Size*1.25},Enum.EasingStyle.Sine)',
'    Debris:AddItem(r,1.3)',
'  end',
'end',
'',
'local function spear(parent,fromPos,toPos,radius)',
'  local delta=toPos-fromPos',
'  if delta.Magnitude<0.1 then delta=Vector3.new(0,0,-1) end',
'  local mid=fromPos+delta*0.5',
'  energyBeam(parent,fromPos,toPos)',
'  local beam=makePart(parent,"3D_Energy_Spear",Vector3.new(radius,radius,delta.Magnitude),CFrame.lookAt(mid,toPos),CONFIG.Primary,Enum.Material.Neon,0.08)',
'  local tip=makePart(parent,"Spear_Core",Vector3.one*radius*2,CFrame.new(toPos),CONFIG.Secondary,Enum.Material.Neon,0.05,Enum.PartType.Ball)',
'  tween(beam,0.38,{Transparency=1,Size=Vector3.new(0.05,0.05,delta.Magnitude)})',
'  tween(tip,0.38,{Transparency=1,Size=Vector3.one*radius*5})',
'  Debris:AddItem(beam,0.5); Debris:AddItem(tip,0.5)',
'end',
'',
'local function nova(parent,pos,radius)',
'  local core=makePart(parent,"3D_Nova_Core",Vector3.one*2,CFrame.new(pos),CONFIG.Secondary,Enum.Material.Neon,0.04,nil,Enum.PartType.Ball)',
'  local light=Instance.new("PointLight"); light.Color=CONFIG.Primary; light.Range=radius*2; light.Brightness=3; light.Parent=core',
'  tween(core,0.45,{Size=Vector3.one*radius*0.5,Transparency=0.3})',
'  groundRing(parent,pos,radius,CONFIG.Primary)',
'  groundRing(parent,pos+Vector3.new(0,0.2,0),radius*0.72,CONFIG.Secondary)',
'  task.delay(0.45,function() if core.Parent then tween(core,0.35,{Transparency=1,Size=Vector3.one}) end end)',
'  Debris:AddItem(core,0.9)',
'end',
'',
'local function phoenix(parent,pos,height,radius)',
'  pillar(parent,pos,height,radius*0.7)',
'  for _,side in ipairs({-1,1}) do',
'    local wing=makePart(parent,"3D_Phoenix_Wing",Vector3.new(radius*1.8,0.35,radius*0.55),CFrame.new(pos+Vector3.new(side*radius*0.8,height*0.55,0))*CFrame.Angles(0,0,math.rad(side*-28)),CONFIG.Secondary,Enum.Material.Neon,0.15)',
'    tween(wing,0.7,{CFrame=wing.CFrame*CFrame.new(side*radius,height*0.2,0),Transparency=1,Size=wing.Size*0.2},Enum.EasingStyle.Quint)',
'    Debris:AddItem(wing,0.85)',
'  end',
'end',
'',
'local function create(skill,pos,target)',
'  local folder=Instance.new("Folder"); folder.Name="AetherForge_'+element+'_VFX"; folder.Parent=workspace',
'  local root=makePart(folder,"VFX_Root",Vector3.one,CFrame.new(pos),CONFIG.Dark,Enum.Material.SmoothPlastic,1)',
'  local att=Instance.new("Attachment"); att.Name="VFX_Attachment"; att.Parent=root',
'  local light=Instance.new("PointLight"); light.Color=CONFIG.Primary; light.Range=skill.Radius*1.5; light.Brightness=2.5; light.Parent=root',
'  local smoke=emitter(att,"VolcanicSmoke","rbxassetid://7435090396",CONFIG.Dark,NumberSequence.new({NumberSequenceKeypoint.new(0,3),NumberSequenceKeypoint.new(1,10)}),NumberRange.new(1.2,2),NumberRange.new(3,7),25)',
'  local impact=emitter(att,"ImpactBase","rbxassetid://104640407878363",CONFIG.Primary,NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(0.5,8),NumberSequenceKeypoint.new(1,14)}),NumberRange.new(0.4,0.8),NumberRange.new(0,2),15)',
'  local sparks=emitter(att,"EmbersSparks","rbxassetid://7483882144",CONFIG.Secondary,NumberSequence.new({NumberSequenceKeypoint.new(0,0.3),NumberSequenceKeypoint.new(1,1.3)}),NumberRange.new(0.4,0.9),NumberRange.new(10,24),45)',
'  impact:Emit(math.floor((skill.Type=="Nova" and 28 or 16)*CONFIG.ParticleScale)); sparks:Emit(math.floor((skill.Type=="Pillar" and 36 or 24)*CONFIG.ParticleScale)); smoke:Emit(math.floor(10*CONFIG.ParticleScale))',
'  Debris:AddItem(smoke,2.5); Debris:AddItem(impact,1.5); Debris:AddItem(sparks,1.5)',
'  if skill.Type=="Rain" then',
'    groundRing(folder,pos,skill.Radius,CONFIG.Primary)',
'    for i=1,8 do',
'      local angle=(math.pi*2/8)*i',
'      local offset=Vector3.new(math.cos(angle)*skill.Radius*0.65,skill.Height,math.sin(angle)*skill.Radius*0.65)',
'      local meteor=makePart(folder,"3D_Falling_Meteor",Vector3.new(1.8,4.5,1.8),CFrame.new(pos+offset),CONFIG.Primary,Enum.Material.Neon,0.04,Enum.PartType.Ball)',
'      tween(meteor,0.58,{CFrame=CFrame.new(pos+Vector3.new(offset.X*0.3,1,offset.Z*0.3)),Size=Vector3.one*0.2,Transparency=1},Enum.EasingStyle.Quint)',
'      Debris:AddItem(meteor,0.7)',
'    end',
'  elseif skill.Type=="Pillar" then pillar(folder,pos,skill.Height,skill.Radius*0.32)',
'  elseif skill.Type=="Spear" then spear(folder,pos+Vector3.new(0,4,0),target or pos+Vector3.new(0,0,-skill.Radius*2),skill.Radius*0.16)',
'  elseif skill.Type=="Nova" then nova(folder,pos,skill.Radius)',
'  elseif skill.Type=="Phoenix" then phoenix(folder,pos,skill.Height,skill.Radius*0.4); groundRing(folder,pos,skill.Radius,CONFIG.Secondary)',
'  end',
'  Debris:AddItem(folder,5)',
'end',
'',
'function VFX.Cast(skillKey,position,targetPosition)',
'  local skill=CONFIG.Skills[skillKey]',
'  if not skill then return false,"Unknown skill key" end',
'  if typeof(position)~="Vector3" then return false,"position must be a Vector3" end',
'  if targetPosition~=nil and typeof(targetPosition)~="Vector3" then return false,"targetPosition must be a Vector3" end',
'  create(skill,position,targetPosition)',
'  return true',
'end',
'',
'function VFX.GetSkills() return table.clone(CONFIG.Skills) end',
'return VFX'
  ];
  return L.join("\n");
}

$("generate").addEventListener("click", () => {
  const concept=$("concept").value.trim().replace(/[\r\n"]/g," ").slice(0,160);
  const texture=$("texture").value.trim();
  if(!concept){$("status").textContent="Enter an ability concept";return;}
  if(texture&&!/^rbxassetid:\/\/\d+$/.test(texture)){$("status").textContent="Use rbxassetid:// followed by digits";return;}
  output=makeModule(concept,Number($("count").value),$("intensity").value,texture);
  $("code").textContent=output;$("empty").hidden=true;$("codebox").hidden=false;$("copy").disabled=false;
  $("status").textContent="● 3D Instance VFX ModuleScript generated · "+element;
});

$("copy").addEventListener("click",async()=>{
  if(!output)return;
  try{await navigator.clipboard.writeText(output);$("copy").textContent="Copied ✓";$("status").textContent="● Copied to clipboard";setTimeout(()=>$("copy").textContent="Copy code",1500);}
  catch{$("status").textContent="Select the code and copy manually";}
});
