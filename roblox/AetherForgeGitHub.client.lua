-- AetherForge Studio UI v2 | StarterPlayerScripts
-- White workspace, chat-style prompt history, isolated 3D ViewportFrame, Improve, ModuleScript output.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local bridge = ReplicatedStorage:WaitForChild("AetherForge", 30)
if not bridge then warn("[AetherForge] Server bridge missing"); return end
local generateAI = bridge:WaitForChild("GenerateVFX", 30)
local fetchManifest = bridge:WaitForChild("FetchManifest", 30)
if not generateAI or not fetchManifest then warn("[AetherForge] Remotes missing"); return end

local TYPES = {"Beam","Crater","Fireball","Shockwave","Flame Rain","Aura"}
local COLORS = {
 Beam=Color3.fromRGB(45,145,245), Crater=Color3.fromRGB(235,125,55),
 Fireball=Color3.fromRGB(245,85,35), Shockwave=Color3.fromRGB(55,165,245),
 ["Flame Rain"]=Color3.fromRGB(245,105,35), Aura=Color3.fromRGB(145,95,235)
}
local selectedType, currentSpec, currentPrompt = "Fireball", nil, ""
local busy, darkTheme = false, false
local themeObjects = {}
local function make(class, props, parent)
 local o=Instance.new(class)
 for k,v in pairs(props or {}) do o[k]=v end
 o.Parent=parent
 return o
end
local gui=make("ScreenGui",{Name="AetherForgeUI",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=50},player:WaitForChild("PlayerGui"))
local root=make("Frame",{Name="Root",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(244,247,252),BorderSizePixel=0},gui)
local top=make("Frame",{Size=UDim2.new(1,0,0,62),BackgroundColor3=Color3.fromRGB(255,255,255),BorderSizePixel=0},root)
make("UIStroke",{Color=Color3.fromRGB(220,226,236),Thickness=1},top)
local brand=make("TextLabel",{BackgroundTransparency=1,Position=UDim2.fromOffset(20,7),Size=UDim2.new(.5,0,0,27),Font=Enum.Font.GothamBlack,Text="AETHERFORGE",TextSize=22,TextColor3=Color3.fromRGB(28,39,61),TextXAlignment=Enum.TextXAlignment.Left},top)
local sub=make("TextLabel",{BackgroundTransparency=1,Position=UDim2.fromOffset(21,34),Size=UDim2.new(.7,0,0,18),Font=Enum.Font.Gotham,Text="AI VFX WORKSPACE  •  3D PREVIEW  •  MODULESCRIPT",TextSize=10,TextColor3=Color3.fromRGB(112,126,150),TextXAlignment=Enum.TextXAlignment.Left},top)
local themeBtn=make("TextButton",{AnchorPoint=Vector2.new(1,.5),Position=UDim2.new(1,-16,.5,0),Size=UDim2.fromOffset(112,34),Text="☾  DARK MODE",Font=Enum.Font.GothamBold,TextSize=10,TextColor3=Color3.fromRGB(55,70,95),BackgroundColor3=Color3.fromRGB(239,243,249),BorderSizePixel=0},top)
make("UICorner",{CornerRadius=UDim.new(0,9)},themeBtn)
local body=make("Frame",{BackgroundTransparency=1,Position=UDim2.fromOffset(14,76),Size=UDim2.new(1,-28,1,-90)},root)
local left=make("Frame",{Position=UDim2.new(0,0,0,0),Size=UDim2.new(.39,-7,1,0),BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0},body)
make("UICorner",{CornerRadius=UDim.new(0,14)},left)
make("UIStroke",{Color=Color3.fromRGB(222,228,238),Thickness=1},left)
local right=make("Frame",{Position=UDim2.new(.39,7,0,0),Size=UDim2.new(.61,-7,1,0),BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0},body)
make("UICorner",{CornerRadius=UDim.new(0,14)},right)
make("UIStroke",{Color=Color3.fromRGB(222,228,238),Thickness=1},right)
local chatTitle=make("TextLabel",{BackgroundTransparency=1,Position=UDim2.fromOffset(14,10),Size=UDim2.new(1,-28,0,24),Text="AI CREATION CHAT",Font=Enum.Font.GothamBold,TextSize=13,TextColor3=Color3.fromRGB(35,48,70),TextXAlignment=Enum.TextXAlignment.Left},left)
local chat=make("ScrollingFrame",{Position=UDim2.fromOffset(10,42),Size=UDim2.new(1,-20,1,-178),BackgroundColor3=Color3.fromRGB(247,249,252),BorderSizePixel=0,ScrollBarThickness=4,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y},left)
make("UICorner",{CornerRadius=UDim.new(0,10)},chat)
local chatLayout=make("UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder},chat)
make("UIPadding",{PaddingTop=UDim.new(0,9),PaddingBottom=UDim.new(0,9),PaddingLeft=UDim.new(0,9),PaddingRight=UDim.new(0,9)},chat)
local function message(text,isAI)
 local bubble=make("TextLabel",{AutomaticSize=Enum.AutomaticSize.Y,Size=UDim2.new(isAI and .94 or .88,0,0,0),BackgroundColor3=isAI and Color3.fromRGB(235,241,250) or Color3.fromRGB(229,239,255),TextColor3=Color3.fromRGB(43,57,79),Font=Enum.Font.Gotham,TextSize=11,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,Text="  "..text.."  ",BorderSizePixel=0},chat)
 make("UICorner",{CornerRadius=UDim.new(0,9)},bubble)
 make("UIPadding",{PaddingTop=UDim.new(0,8),PaddingBottom=UDim.new(0,8),PaddingLeft=UDim.new(0,5),PaddingRight=UDim.new(0,5)},bubble)
 return bubble
end
message("Hi! Describe a Roblox VFX. I will create a design, show it in the 3D viewport and prepare a complete ModuleScript.",true)
local typeLabel=make("TextLabel",{BackgroundTransparency=1,Position=UDim2.new(0,12,1,-169),Size=UDim2.new(1,-24,0,18),Text="EFFECT TYPE",Font=Enum.Font.GothamBold,TextSize=10,TextColor3=Color3.fromRGB(105,120,145),TextXAlignment=Enum.TextXAlignment.Left},left)
local typeHolder=make("Frame",{BackgroundTransparency=1,Position=UDim2.new(0,10,1,-147),Size=UDim2.new(1,-20,0,54)},left)
make("UIGridLayout",{CellSize=UDim2.new(1/3,-5,0,23),CellPadding=UDim2.fromOffset(5,5)},typeHolder)
local typeButtons={}
local function setType(t)
 selectedType=t
 for name,b in pairs(typeButtons) do b.BackgroundColor3=name==t and Color3.fromRGB(67,112,210) or Color3.fromRGB(239,243,249); b.TextColor3=name==t and Color3.new(1,1,1) or Color3.fromRGB(68,82,106) end
end
for i,t in ipairs(TYPES) do
 local b=make("TextButton",{Name=t:gsub("%W",""),LayoutOrder=i,Text=t,Font=Enum.Font.GothamSemibold,TextSize=10,BackgroundColor3=Color3.fromRGB(239,243,249),TextColor3=Color3.fromRGB(68,82,106),BorderSizePixel=0},typeHolder)
 make("UICorner",{CornerRadius=UDim.new(0,7)},b); typeButtons[t]=b; b.Activated:Connect(function() setType(t) end)
end
setType(selectedType)
local prompt=make("TextBox",{Position=UDim2.new(0,10,1,-87),Size=UDim2.new(1,-20,0,42),BackgroundColor3=Color3.fromRGB(247,249,252),TextColor3=Color3.fromRGB(35,48,70),PlaceholderColor3=Color3.fromRGB(135,147,165),PlaceholderText="Describe your effect...",Text="Anime flame vortex with layered fire rings",Font=Enum.Font.Gotham,TextSize=11,TextWrapped=true,ClearTextOnFocus=false,MultiLine=true,TextXAlignment=Enum.TextXAlignment.Left,BorderSizePixel=0},left)
make("UICorner",{CornerRadius=UDim.new(0,9)},prompt)
make("UIPadding",{PaddingLeft=UDim.new(0,9),PaddingRight=UDim.new(0,9),PaddingTop=UDim.new(0,6)},prompt)
local actions=make("Frame",{BackgroundTransparency=1,Position=UDim2.new(0,10,1,-38),Size=UDim2.new(1,-20,0,30)},left)
make("UIListLayout",{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,6)},actions)
local function actionButton(text,color,parent,width)
 local b=make("TextButton",{Size=UDim2.new(width,0,1,0),Text=text,Font=Enum.Font.GothamBold,TextSize=10,TextColor3=Color3.new(1,1,1),BackgroundColor3=color,BorderSizePixel=0},parent)
 make("UICorner",{CornerRadius=UDim.new(0,8)},b); return b
end
local generate=actionButton("GENERATE",Color3.fromRGB(64,112,215),actions,.42)
local improve=actionButton("IMPROVE",Color3.fromRGB(35,155,125),actions,.30)
local clear=actionButton("CLEAR",Color3.fromRGB(130,143,164),actions,.22)

local previewTitle=make("TextLabel",{BackgroundTransparency=1,Position=UDim2.fromOffset(14,10),Size=UDim2.new(1,-28,0,24),Text="3D LIVE PREVIEW  •  EMPTY STAGE",Font=Enum.Font.GothamBold,TextSize=13,TextColor3=Color3.fromRGB(35,48,70),TextXAlignment=Enum.TextXAlignment.Left},right)
local viewport=make("ViewportFrame",{Name="EffectViewport",Position=UDim2.fromOffset(10,42),Size=UDim2.new(1,-20,.66,0),BackgroundColor3=Color3.fromRGB(239,244,251),BorderSizePixel=0,Ambient=Color3.fromRGB(190,200,220),LightColor=Color3.new(1,1,1),LightDirection=Vector3.new(-1,-1,-1)},right)
make("UICorner",{CornerRadius=UDim.new(0,10)},viewport)
local world=make("WorldModel",{},viewport)
local camera=Instance.new("Camera"); camera.Parent=viewport; viewport.CurrentCamera=camera
camera.CFrame=CFrame.lookAt(Vector3.new(0,8,25),Vector3.new(0,5,0))
local previewHint=make("TextLabel",{BackgroundTransparency=1,Position=UDim2.new(0,12,.66,45),Size=UDim2.new(1,-24,0,18),Text="No character required • isolated 3D effect stage",Font=Enum.Font.Gotham,TextSize=10,TextColor3=Color3.fromRGB(120,133,154),TextXAlignment=Enum.TextXAlignment.Left},right)
local moduleLabel=make("TextLabel",{BackgroundTransparency=1,Position=UDim2.new(0,12,.66,69),Size=UDim2.new(1,-24,0,20),Text="GENERATED MODULESCRIPT",Font=Enum.Font.GothamBold,TextSize=11,TextColor3=Color3.fromRGB(35,48,70),TextXAlignment=Enum.TextXAlignment.Left},right)
local code=make("TextBox",{Name="ModuleScriptOutput",Position=UDim2.new(0,10,.66,92),Size=UDim2.new(1,-20,.34,-132),BackgroundColor3=Color3.fromRGB(247,249,252),TextColor3=Color3.fromRGB(44,59,83),PlaceholderText="Generate an effect to build its ModuleScript...",Text="",Font=Enum.Font.Code,TextSize=10,TextWrapped=false,MultiLine=true,ClearTextOnFocus=false,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,BorderSizePixel=0},right)
make("UICorner",{CornerRadius=UDim.new(0,8)},code)
make("UIPadding",{PaddingTop=UDim.new(0,8),PaddingLeft=UDim.new(0,8),PaddingRight=UDim.new(0,8)},code)
local codeActions=make("Frame",{BackgroundTransparency=1,AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-10,1,-8),Size=UDim2.fromOffset(220,29)},right)
make("UIListLayout",{FillDirection=Enum.FillDirection.Horizontal,HorizontalAlignment=Enum.HorizontalAlignment.Right,Padding=UDim.new(0,6)},codeActions)
local copy=actionButton("SELECT / COPY CODE",Color3.fromRGB(65,112,210),codeActions,.64)
local saveModule=actionButton("MODULE INFO",Color3.fromRGB(105,120,145),codeActions,.34)
local status=make("TextLabel",{BackgroundTransparency=1,Position=UDim2.new(0,12,1,-22),Size=UDim2.new(1,-24,0,16),Text="Connecting to server...",Font=Enum.Font.Gotham,TextSize=9,TextColor3=Color3.fromRGB(120,133,154),TextXAlignment=Enum.TextXAlignment.Left},right)

local function clearWorld()
 for _,v in ipairs(world:GetChildren()) do v:Destroy() end
end
local function p3(name,size,cf,color,shape,material)
 local p=Instance.new("Part"); p.Name=name; p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.CastShadow=false
 p.Size=size; p.CFrame=cf; p.Color=color; p.Material=material or Enum.Material.Neon; p.Shape=shape or Enum.PartType.Block; p.Parent=world; return p
end
local function ring(name,radius,color,y,thickness)
 local p=p3(name,Vector3.new(radius*2,thickness,radius*2),CFrame.new(0,y,0),color,Enum.PartType.Cylinder)
 p.CFrame=p.CFrame*CFrame.Angles(0,0,math.rad(90)); return p
end
local function render(kind,spec)
 clearWorld()
 local rgb=spec and spec.colorRGB or {255,105,35}
 local color=Color3.fromRGB(math.clamp(tonumber(rgb[1]) or 255,0,255),math.clamp(tonumber(rgb[2]) or 105,0,255),math.clamp(tonumber(rgb[3]) or 35,0,255))
 local scale=math.clamp(tonumber(spec and spec.scale) or 1,.25,4)
 p3("PreviewFloor",Vector3.new(28,.3,28),CFrame.new(0,-.35,0),Color3.fromRGB(218,225,237),Enum.PartType.Block,Enum.Material.SmoothPlastic)
 if kind=="Beam" then
  local a=Instance.new("Attachment"); local b=Instance.new("Attachment")
  local leftPart=p3("BeamStart",Vector3.new(.2,.2,.2),CFrame.new(-8,5,0),color)
  local rightPart=p3("BeamEnd",Vector3.new(.2,.2,.2),CFrame.new(8,5,0),color)
  a.Parent=leftPart; b.Parent=rightPart
  local beam=Instance.new("Beam"); beam.Attachment0=a; beam.Attachment1=b; beam.Width0=2.2*scale; beam.Width1=.5*scale; beam.FaceCamera=true; beam.LightEmission=1; beam.Color=ColorSequence.new(color,Color3.new(1,1,1)); beam.Parent=world
 elseif kind=="Crater" then
  for i=1,20 do local ang=i*math.pi*2/20; local r=5*scale; local rock=p3("CraterRimRock",Vector3.new(1.6,2.3,1.5),CFrame.new(math.cos(ang)*r,1,math.sin(ang)*r)*CFrame.Angles(0,ang,math.rad(18)),Color3.fromRGB(83,78,75),Enum.PartType.Block,Enum.Material.Slate) end
  ring("CraterEnergyRing",5.8*scale,color,.2,.25)
 elseif kind=="Fireball" then
  local core=p3("FireballCore",Vector3.new(4,4,4)*scale,CFrame.new(0,5,0),color,Enum.PartType.Ball)
  local light=Instance.new("PointLight"); light.Color=color; light.Brightness=3; light.Range=18; light.Parent=core
  for i=1,9 do local ember=p3("OrbitingEmber",Vector3.new(.45,.45,.45),CFrame.new(math.cos(i*math.pi*2/9)*4*scale,5+math.sin(i*math.pi*2/9)*2,0),Color3.fromRGB(255,210,110),Enum.PartType.Ball) end
 elseif kind=="Shockwave" then
  for i=1,4 do ring("ShockwaveRing",2+i*1.45*scale,color,.35+i*.12,.18) end
 elseif kind=="Flame Rain" then
  for i=1,12 do local x=math.cos(i*2.4)*7; local z=math.sin(i*2.4)*6; local meteor=p3("FallingFlame",Vector3.new(.7,2.6,.7)*scale,CFrame.new(x,3+(i%4)*2,z)*CFrame.Angles(0,0,math.rad(18)),color,Enum.PartType.Ball) end
 elseif kind=="Aura" then
  local core=p3("AuraCore",Vector3.new(2.8,2.8,2.8)*scale,CFrame.new(0,4,0),color,Enum.PartType.Ball)
  for i=1,3 do ring("AuraOrbit",2.5+i*.8*scale,color,3+i*.65,.12) end
 end
 camera.CFrame=CFrame.lookAt(Vector3.new(0,9,25+scale*2),Vector3.new(0,4,0))
 previewTitle.Text="3D LIVE PREVIEW  •  "..string.upper(kind)
end

local function moduleSource(kind,spec,promptText)
 local rgb=spec and spec.colorRGB or {255,105,35}
 local scale=math.clamp(tonumber(spec and spec.scale) or 1,.25,4)
 local count=math.clamp(math.floor(tonumber(spec and spec.particleCount) or 32),8,80)
 local safePrompt=string.gsub(string.sub(promptText or "",1,120),"[%c]"," ")
 local template=[=[-- AETHERFORGE GENERATED MODULESCRIPT
-- Effect: __TYPE__
-- Prompt: __PROMPT__
-- AI design layers: __LAYERS__
-- Usage:
-- local Effect = require(path.To.ThisModule)
-- local folder = Effect.Play(workspace, Vector3.new(0, 5, 0), Vector3.new(0, 0, -1), {})
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Effect = {}
local DEFAULT_COLOR = Color3.fromRGB(__R__, __G__, __B__)
local DEFAULT_SCALE = __SCALE__
local DEFAULT_COUNT = __COUNT__
local function makePart(parent, name, size, cf, color, shape, material)
 local p = Instance.new("Part")
 p.Name=name; p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false
 p.CastShadow=false; p.Size=size; p.CFrame=cf; p.Color=color
 p.Shape=shape or Enum.PartType.Block; p.Material=material or Enum.Material.Neon
 p.Parent=parent; return p
end
local function addParticles(parent, origin, color, count, textureId)
 local anchor=makePart(parent,"ParticleAnchor",Vector3.new(.2,.2,.2),CFrame.new(origin),color)
 anchor.Transparency=1
 local att=Instance.new("Attachment"); att.Parent=anchor
 local emitter=Instance.new("ParticleEmitter")
 if textureId and textureId~="" then emitter.Texture=textureId end
 emitter.Rate=0; emitter.Lifetime=NumberRange.new(.5,1.1); emitter.Speed=NumberRange.new(7,16)
 emitter.SpreadAngle=Vector2.new(180,180); emitter.Drag=3; emitter.LightEmission=1
 emitter.Color=ColorSequence.new(color,Color3.new(1,.75,.35))
 emitter.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.7),NumberSequenceKeypoint.new(1,0)})
 emitter.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.05),NumberSequenceKeypoint.new(1,1)})
 emitter.Parent=att; emitter:Emit(count); Debris:AddItem(anchor,3)
end
function Effect.Play(parent, origin, direction, config)
 config=config or {}; parent=parent or workspace
 local color=config.Color or DEFAULT_COLOR
 local scale=math.clamp(tonumber(config.Scale) or DEFAULT_SCALE,.25,5)
 local count=math.clamp(math.floor(tonumber(config.ParticleCount) or DEFAULT_COUNT),8,100)
 direction=(direction and direction.Magnitude>0) and direction.Unit or Vector3.new(0,0,-1)
 local target=origin+direction*24*scale
 local folder=Instance.new("Folder"); folder.Name="AetherForge__TYPE__"; folder.Parent=parent
 Debris:AddItem(folder,math.clamp(tonumber(config.Lifetime) or 6,1,20))
 __BODY__
 addParticles(folder,origin,color,count,config.TextureId)
 return folder
end
return Effect
]=]
 local body=""
 if kind=="Beam" then body="local a=makePart(folder,'BeamA',Vector3.new(.2,.2,.2),CFrame.new(origin),color); local b=makePart(folder,'BeamB',Vector3.new(.2,.2,.2),CFrame.new(target),color); local at0=Instance.new('Attachment',a); local at1=Instance.new('Attachment',b); local beam=Instance.new('Beam'); beam.Attachment0=at0; beam.Attachment1=at1; beam.Width0=2.5*scale; beam.Width1=.3*scale; beam.FaceCamera=true; beam.LightEmission=1; beam.Color=ColorSequence.new(color); beam.Parent=folder"
 elseif kind=="Crater" then body="for i=1,24 do local a=i*math.pi*2/24; local r=6*scale; local rock=makePart(folder,'CraterRock',Vector3.new(2,2.5,1.8)*scale,CFrame.new(origin+Vector3.new(math.cos(a)*r,1,math.sin(a)*r))*CFrame.Angles(0,a,math.rad(20)),Color3.fromRGB(78,72,68),nil,Enum.Material.Slate); TweenService:Create(rock,TweenInfo.new(.45),{Position=rock.Position+Vector3.new(0,2*scale,0)}):Play() end; local ring=makePart(folder,'CraterRing',Vector3.new(1,.2,1),CFrame.new(origin),color,Enum.PartType.Cylinder); ring.CFrame=ring.CFrame*CFrame.Angles(0,0,math.rad(90)); TweenService:Create(ring,TweenInfo.new(.8),{Size=Vector3.new(15*scale,.2,15*scale),Transparency=1}):Play()"
 elseif kind=="Fireball" then body="local ball=makePart(folder,'Fireball',Vector3.new(3.5,3.5,3.5)*scale,CFrame.new(origin),color,Enum.PartType.Ball); local light=Instance.new('PointLight',ball); light.Color=color; light.Brightness=3; light.Range=18*scale; local x=Instance.new('Attachment',ball); x.Position=Vector3.new(0,0,1.3); local y=Instance.new('Attachment',ball); y.Position=Vector3.new(0,0,-1.3); local trail=Instance.new('Trail'); trail.Attachment0=x; trail.Attachment1=y; trail.Lifetime=.45; trail.Color=ColorSequence.new(color); trail.Parent=ball; TweenService:Create(ball,TweenInfo.new(.9),{Position=target,Size=Vector3.new(.3,.3,.3)}):Play()"
 elseif kind=="Shockwave" then body="for i=1,4 do local ring=makePart(folder,'ShockwaveRing',Vector3.new(1,.18,1),CFrame.new(origin+Vector3.new(0,i*.12,0)),color,Enum.PartType.Cylinder); ring.CFrame=ring.CFrame*CFrame.Angles(0,0,math.rad(90)); TweenService:Create(ring,TweenInfo.new(.85),{Size=Vector3.new((12+i*4)*scale,.18,(12+i*4)*scale),Transparency=1}):Play() end"
 elseif kind=="Flame Rain" then body="for i=1,12 do local offset=Vector3.new(math.random(-12,12),math.random(16,28),math.random(-12,12))*scale; local meteor=makePart(folder,'FlameMeteor',Vector3.new(1.2,2.5,1.2)*scale,CFrame.new(origin+offset),color,Enum.PartType.Ball); TweenService:Create(meteor,TweenInfo.new(.9),{Position=origin+Vector3.new(offset.X,-2,offset.Z),Transparency=1}):Play() end"
 else body="local core=makePart(folder,'AuraCore',Vector3.new(2,2,2)*scale,CFrame.new(origin),color,Enum.PartType.Ball); TweenService:Create(core,TweenInfo.new(1.2),{Size=Vector3.new(7,7,7)*scale,Transparency=1}):Play(); for i=1,3 do local ring=makePart(folder,'AuraRing',Vector3.new(1,.15,1),CFrame.new(origin+Vector3.new(0,i*.4,0)),color,Enum.PartType.Cylinder); ring.CFrame=ring.CFrame*CFrame.Angles(0,0,math.rad(90)); TweenService:Create(ring,TweenInfo.new(1.2),{Size=Vector3.new((7+i*2)*scale,.15,(7+i*2)*scale),Transparency=1}):Play() end"
 end
 local layers=spec and type(spec.visualLayers)=="table" and table.concat(spec.visualLayers,", ") or "Core, particles"
 local replacements={__TYPE__=kind,__PROMPT__=safePrompt,__LAYERS__=layers,__R__=tostring(math.floor(rgb[1] or 255)),__G__=tostring(math.floor(rgb[2] or 105)),__B__=tostring(math.floor(rgb[3] or 35)),__SCALE__=tostring(scale),__COUNT__=tostring(count),__BODY__=body}
 for key,value in pairs(replacements) do template=template:gsub(key,function() return value end) end
 local s=template
 return s
end

local function runAI(mode)
 if busy then return end
 local text=prompt.Text
 if #text:gsub("%s","")<3 then status.Text="Enter a longer prompt first."; return end
 busy=true; generate.Text=mode=="improve" and "IMPROVING..." or "GENERATING..."
 message(text,false)
 local query=text
 if mode=="improve" then query="Improve and significantly refine this Roblox VFX design. Add more visual depth, distinct layered shapes, richer motion and better composition while keeping it performant. Existing idea: "..text end
 status.Text="Contacting Gemini through secure Cloudflare Worker..."
 local ok,result=pcall(function() return generateAI:InvokeServer(query,selectedType) end)
 local spec=nil
 if ok and type(result)=="table" and result.ok==true and type(result.spec)=="table" then
  spec=result.spec; selectedType=spec.effectType or selectedType; currentSpec=spec
  status.Text="Gemini AI • "..tostring(result.model or "connected").." • Design received"
  message("Created "..selectedType..". Layers: "..table.concat(spec.visualLayers or {},", ")..". "..tostring(spec.designNotes or ""),true)
 else
  local reason=type(result)=="table" and result.error or tostring(result)
  status.Text="AI unavailable: "..tostring(reason).." (local fallback)"
  spec={effectType=selectedType,colorRGB={255,105,35},scale=1,particleCount=32,visualLayers={"Core","Energy ring","Particle layer"},designNotes="Local fallback template"}
  currentSpec=spec; message("AI gateway is not connected yet. Showing local preview instead. "..tostring(reason),true)
 end
 currentPrompt=text
 render(selectedType,spec)
 code.Text=moduleSource(selectedType,spec,text)
 moduleLabel.Text="GENERATED MODULESCRIPT  •  "..selectedType
 generate.Text="GENERATE"; busy=false
end
generate.Activated:Connect(function() runAI("generate") end)
improve.Activated:Connect(function() runAI("improve") end)
clear.Activated:Connect(function() prompt.Text=""; code.Text=""; currentSpec=nil; currentPrompt=""; clearWorld(); previewTitle.Text="3D LIVE PREVIEW  •  EMPTY STAGE"; status.Text="Workspace cleared"; for _,v in ipairs(chat:GetChildren()) do if v:IsA("TextLabel") then v:Destroy() end end; message("Workspace cleared. Describe a new effect.",true) end)
copy.Activated:Connect(function() code:CaptureFocus(); code.CursorPosition=#code.Text+1; status.Text="Code selected in the ModuleScript box. Use Select All → Copy." end)
saveModule.Activated:Connect(function() status.Text="Create a ModuleScript in ReplicatedStorage and paste the full code from this panel." end)
themeBtn.Activated:Connect(function()
 darkTheme=not darkTheme
 if darkTheme then
  root.BackgroundColor3=Color3.fromRGB(20,24,33); top.BackgroundColor3=Color3.fromRGB(29,35,48); left.BackgroundColor3=Color3.fromRGB(31,38,52); right.BackgroundColor3=Color3.fromRGB(31,38,52); chat.BackgroundColor3=Color3.fromRGB(23,29,41); viewport.BackgroundColor3=Color3.fromRGB(17,22,32); code.BackgroundColor3=Color3.fromRGB(23,29,41); prompt.BackgroundColor3=Color3.fromRGB(23,29,41); themeBtn.Text="☀  LIGHT MODE"
  brand.TextColor3=Color3.new(1,1,1); chatTitle.TextColor3=Color3.new(1,1,1); previewTitle.TextColor3=Color3.new(1,1,1); moduleLabel.TextColor3=Color3.new(1,1,1); prompt.TextColor3=Color3.new(1,1,1); code.TextColor3=Color3.fromRGB(220,230,245)
 else
  root.BackgroundColor3=Color3.fromRGB(244,247,252); top.BackgroundColor3=Color3.new(1,1,1); left.BackgroundColor3=Color3.new(1,1,1); right.BackgroundColor3=Color3.new(1,1,1); chat.BackgroundColor3=Color3.fromRGB(247,249,252); viewport.BackgroundColor3=Color3.fromRGB(239,244,251); code.BackgroundColor3=Color3.fromRGB(247,249,252); prompt.BackgroundColor3=Color3.fromRGB(247,249,252); themeBtn.Text="☾  DARK MODE"
  brand.TextColor3=Color3.fromRGB(28,39,61); chatTitle.TextColor3=Color3.fromRGB(35,48,70); previewTitle.TextColor3=Color3.fromRGB(35,48,70); moduleLabel.TextColor3=Color3.fromRGB(35,48,70); prompt.TextColor3=Color3.fromRGB(35,48,70); code.TextColor3=Color3.fromRGB(44,59,83)
 end
end)
local manifestOk,manifest=pcall(function() return fetchManifest:InvokeServer() end)
if manifestOk and type(manifest)=="table" then status.Text="GitHub manifest "..tostring(manifest.version or "loaded").." • ready" else status.Text="Ready • manifest unavailable" end
print("[AetherForge] v2 white workspace + isolated 3D preview + chat + improve loaded")
