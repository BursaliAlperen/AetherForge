-- AetherForge Studio UI v2 | StarterPlayerScripts
-- White workspace, chat-style prompt history, isolated 3D ViewportFrame, Improve, ModuleScript output.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local viewportEmitterModule = ReplicatedStorage:WaitForChild("ViewportEmitter", 15)
local ViewportEmitter = viewportEmitterModule and require(viewportEmitterModule) or nil
local player = Players.LocalPlayer
local bridge = ReplicatedStorage:WaitForChild("AetherForge", 30)
if not bridge then warn("[AetherForge] Server bridge missing"); return end
local startAI = bridge:WaitForChild("StartVFX", 30)
local pollAI = bridge:WaitForChild("PollVFX", 30)
local fetchManifest = bridge:WaitForChild("FetchManifest", 30)
if not startAI or not pollAI or not fetchManifest then warn("[AetherForge] Remotes missing"); return end

local TYPES = {"Auto","Beam","Crater","Fireball","Shockwave","Flame Rain","Aura","Slash","Explosion","Meteor","Magic Circle"}
local COLORS = {
 Beam=Color3.fromRGB(45,145,245), Crater=Color3.fromRGB(235,125,55),
 Fireball=Color3.fromRGB(245,85,35), Shockwave=Color3.fromRGB(55,165,245),
 ["Flame Rain"]=Color3.fromRGB(245,105,35), Aura=Color3.fromRGB(145,95,235)
}
local selectedType, currentSpec, currentPrompt = "Auto", nil, ""
local historyEntries = {}
local conversationHistory = {}
local selectedStyle="Anime Sprite"
local selectedQuality="Ultra"
local textureMode="Auto Best"
local modelPreference="@cf/zai-org/glm-4.7-flash"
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
local chatTitle=make("TextLabel",{BackgroundTransparency=1,Position=UDim2.fromOffset(14,10),Size=UDim2.new(1,-28,0,24),Text="AI CHAT  •  HISTORY",Font=Enum.Font.GothamBold,TextSize=13,TextColor3=Color3.fromRGB(35,48,70),TextXAlignment=Enum.TextXAlignment.Left},left)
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
local typeLabel=make("TextLabel",{BackgroundTransparency=1,Position=UDim2.new(0,12,1,-225),Size=UDim2.new(1,-24,0,18),Text="EFFECT TYPE  •  AUTO DETECTS FROM PROMPT",Font=Enum.Font.GothamBold,TextSize=10,TextColor3=Color3.fromRGB(105,120,145),TextXAlignment=Enum.TextXAlignment.Left},left)
local typeHolder=make("Frame",{BackgroundTransparency=1,Position=UDim2.new(0,10,1,-203),Size=UDim2.new(1,-20,0,56)},left)
make("UIGridLayout",{CellSize=UDim2.new(1/3,-5,0,14),CellPadding=UDim2.fromOffset(5,3)},typeHolder)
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



local optionRow=make("Frame",{BackgroundTransparency=1,Position=UDim2.new(0,10,1,-141),Size=UDim2.new(1,-20,0,27)},left)
make("UIListLayout",{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,5)},optionRow)
local function optionButton(title,width)
 local b=make("TextButton",{Size=UDim2.new(width,0,1,0),Text=title,Font=Enum.Font.GothamBold,TextSize=9,TextColor3=Color3.fromRGB(55,75,105),BackgroundColor3=Color3.fromRGB(232,239,250),BorderSizePixel=0},optionRow)
 make("UICorner",{CornerRadius=UDim.new(0,7)},b); return b
end
local styles={"Anime Sprite","Stylized Anime","Cel-Shaded","Painterly","Arcane","Dark Fantasy","Minimal"}
local qualities={"Performance","High","Ultra","Cinematic"}
local styleIndex,qualityIndex=1,3
local styleBtn=optionButton("STYLE: "..selectedStyle,.34)
local qualityBtn=optionButton("QUALITY: "..selectedQuality,.25)
local textureBtn=optionButton("TEXTURE: AUTO",.20)
local modelBtn=optionButton("AI: GLM FLASH",.20)
styleBtn.Activated:Connect(function() styleIndex=styleIndex%#styles+1; selectedStyle=styles[styleIndex]; styleBtn.Text="STYLE: "..selectedStyle end)
qualityBtn.Activated:Connect(function() qualityIndex=qualityIndex%#qualities+1; selectedQuality=qualities[qualityIndex]; qualityBtn.Text="QUALITY: "..selectedQuality end)
local textureModes={"Auto Best","Flame","Smoke","Beam","Impact","Aura","Slash","Rune","Flipbook"}
local textureIndex=1
textureBtn.Activated:Connect(function()
 textureIndex=textureIndex%#textureModes+1
 textureMode=textureModes[textureIndex]
 textureBtn.Text="TEXTURE: "..string.upper(textureMode)
end)
modelBtn.Activated:Connect(function()
 modelPreference=modelPreference=="@cf/zai-org/glm-4.7-flash" and "@cf/google/gemma-4-26b-a4b-it" or "@cf/zai-org/glm-4.7-flash"
 modelBtn.Text=modelPreference=="@cf/zai-org/glm-4.7-flash" and "AI: GLM FLASH" or "AI: GEMMA 4"
end)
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

local textureCard=make("Frame",{Name="TexturePreviewCard",AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-18,0,52),Size=UDim2.fromOffset(112,126),BackgroundColor3=Color3.fromRGB(255,255,255),BackgroundTransparency=.04,BorderSizePixel=0,ZIndex=5},viewport)
make("UICorner",{CornerRadius=UDim.new(0,9)},textureCard)
make("UIStroke",{Color=Color3.fromRGB(185,198,220),Thickness=1},textureCard)
local textureImage=make("ImageLabel",{Name="SelectedTextureImage",Position=UDim2.fromOffset(6,6),Size=UDim2.new(1,-12,1,-30),BackgroundColor3=Color3.fromRGB(236,241,249),BorderSizePixel=0,ScaleType=Enum.ScaleType.Fit,Image="",ZIndex=6},textureCard)
make("UICorner",{CornerRadius=UDim.new(0,6)},textureImage)
local textureCaption=make("TextLabel",{BackgroundTransparency=1,Position=UDim2.new(0,4,1,-22),Size=UDim2.new(1,-8,0,17),Text="AUTO TEXTURE",Font=Enum.Font.GothamBold,TextSize=8,TextColor3=Color3.fromRGB(55,75,105),TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=6},textureCard)
local world=make("WorldModel",{},viewport)
local camera=Instance.new("Camera"); camera.Parent=viewport; viewport.CurrentCamera=camera
camera.CFrame=CFrame.lookAt(Vector3.new(0,8,25),Vector3.new(0,5,0))
local previewHint=make("TextLabel",{BackgroundTransparency=1,Position=UDim2.new(0,12,.66,45),Size=UDim2.new(1,-270,0,18),Text="2D sprites only • no character or visible geometry",Font=Enum.Font.Gotham,TextSize=10,TextColor3=Color3.fromRGB(120,133,154),TextXAlignment=Enum.TextXAlignment.Left},right)
local previewControls=make("Frame",{BackgroundTransparency=1,AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-10,.66,42),Size=UDim2.fromOffset(250,24)},right)
make("UIListLayout",{FillDirection=Enum.FillDirection.Horizontal,HorizontalAlignment=Enum.HorizontalAlignment.Right,Padding=UDim.new(0,4)},previewControls)
local zoomOut=actionButton("−",Color3.fromRGB(105,120,145),previewControls,.13)
local zoomIn=actionButton("+",Color3.fromRGB(105,120,145),previewControls,.13)
local emitToggle=actionButton("EMIT VIEW: ON",Color3.fromRGB(35,155,125),previewControls,.70)
local previewZoom=24
local moduleLabel=make("TextLabel",{BackgroundTransparency=1,Position=UDim2.new(0,12,.66,69),Size=UDim2.new(1,-24,0,20),Text="GENERATED MODULESCRIPT",Font=Enum.Font.GothamBold,TextSize=11,TextColor3=Color3.fromRGB(35,48,70),TextXAlignment=Enum.TextXAlignment.Left},right)
local code=make("TextBox",{Name="ModuleScriptOutput",Position=UDim2.new(0,10,.66,92),Size=UDim2.new(1,-20,.34,-132),BackgroundColor3=Color3.fromRGB(247,249,252),TextColor3=Color3.fromRGB(44,59,83),PlaceholderText="Generate an effect to build its ModuleScript...",Text="",Font=Enum.Font.Code,TextSize=10,TextWrapped=false,MultiLine=true,ClearTextOnFocus=false,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,BorderSizePixel=0},right)
make("UICorner",{CornerRadius=UDim.new(0,8)},code)
make("UIPadding",{PaddingTop=UDim.new(0,8),PaddingLeft=UDim.new(0,8),PaddingRight=UDim.new(0,8)},code)
local codeActions=make("Frame",{BackgroundTransparency=1,AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-10,1,-8),Size=UDim2.fromOffset(220,29)},right)
make("UIListLayout",{FillDirection=Enum.FillDirection.Horizontal,HorizontalAlignment=Enum.HorizontalAlignment.Right,Padding=UDim.new(0,6)},codeActions)
local copy=actionButton("COPY MODULE",Color3.fromRGB(65,112,210),codeActions,.64)
local saveModule=actionButton("MODULE INFO",Color3.fromRGB(105,120,145),codeActions,.34)

local generatingOverlay=make("Frame",{Name="GeneratingOverlay",Visible=false,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(310,118),BackgroundColor3=Color3.fromRGB(255,255,255),BorderSizePixel=0,ZIndex=40},root)
make("UICorner",{CornerRadius=UDim.new(0,14)},generatingOverlay)
make("UIStroke",{Color=Color3.fromRGB(75,125,225),Thickness=2},generatingOverlay)
local generatingTitle=make("TextLabel",{BackgroundTransparency=1,Position=UDim2.fromOffset(16,12),Size=UDim2.new(1,-32,0,26),Text="DESIGNING YOUR VFX",Font=Enum.Font.GothamBlack,TextSize=15,TextColor3=Color3.fromRGB(45,83,160),TextXAlignment=Enum.TextXAlignment.Left,ZIndex=41},generatingOverlay)
local generatingDetail=make("TextLabel",{BackgroundTransparency=1,Position=UDim2.fromOffset(16,42),Size=UDim2.new(1,-32,0,20),Text="Planning layers • matching textures • building emitters",Font=Enum.Font.Gotham,TextSize=10,TextColor3=Color3.fromRGB(105,120,145),TextXAlignment=Enum.TextXAlignment.Left,ZIndex=41},generatingOverlay)
local progressBack=make("Frame",{Position=UDim2.fromOffset(16,78),Size=UDim2.new(1,-32,0,9),BackgroundColor3=Color3.fromRGB(229,236,248),BorderSizePixel=0,ZIndex=41},generatingOverlay)
make("UICorner",{CornerRadius=UDim.new(1,0)},progressBack)
local progressFill=make("Frame",{Size=UDim2.new(.08,0,1,0),BackgroundColor3=Color3.fromRGB(70,125,225),BorderSizePixel=0,ZIndex=42},progressBack)
make("UICorner",{CornerRadius=UDim.new(1,0)},progressFill)
local status=make("TextLabel",{BackgroundTransparency=1,Position=UDim2.new(0,12,1,-22),Size=UDim2.new(1,-24,0,16),Text="Connecting to server...",Font=Enum.Font.Gotham,TextSize=9,TextColor3=Color3.fromRGB(120,133,154),TextXAlignment=Enum.TextXAlignment.Left},right)
local historyButton=make("TextButton",{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-12,0,10),Size=UDim2.fromOffset(76,23),Text="HISTORY",Font=Enum.Font.GothamBold,TextSize=9,TextColor3=Color3.fromRGB(65,100,170),BackgroundColor3=Color3.fromRGB(235,241,250),BorderSizePixel=0},left)
make("UICorner",{CornerRadius=UDim.new(0,7)},historyButton)
local historyPanel=make("ScrollingFrame",{Visible=false,Position=UDim2.fromOffset(10,40),Size=UDim2.new(1,-20,1,-190),BackgroundColor3=Color3.fromRGB(250,252,255),BorderSizePixel=0,ScrollBarThickness=4,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ZIndex=20},left)
make("UICorner",{CornerRadius=UDim.new(0,9)},historyPanel)
make("UIListLayout",{Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.LayoutOrder},historyPanel)
make("UIPadding",{PaddingTop=UDim.new(0,7),PaddingBottom=UDim.new(0,7),PaddingLeft=UDim.new(0,7),PaddingRight=UDim.new(0,7)},historyPanel)
local function refreshHistory()
 for _,v in ipairs(historyPanel:GetChildren()) do if v:IsA("TextButton") then v:Destroy() end end
 for i=#historyEntries,1,-1 do
  local entry=historyEntries[i]
  local b=make("TextButton",{LayoutOrder=#historyEntries-i+1,Size=UDim2.new(1,-4,0,38),BackgroundColor3=Color3.fromRGB(235,241,250),BorderSizePixel=0,Text="  "..entry.kind.." • "..entry.prompt,TextColor3=Color3.fromRGB(48,64,92),Font=Enum.Font.Gotham,TextSize=9,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=21},historyPanel)
  make("UICorner",{CornerRadius=UDim.new(0,7)},b)
  b.Activated:Connect(function() prompt.Text=entry.prompt; historyPanel.Visible=false; status.Text="History prompt restored. Press Generate or Improve." end)
 end
end
historyButton.Activated:Connect(function() refreshHistory(); historyPanel.Visible=not historyPanel.Visible end)

local previewEmitters={}
local previewScale=1
local emitView=true
local function setGenerating(active,detail)
 generatingOverlay.Visible=active
 if active then
  generatingTitle.Text=detail or "DESIGNING YOUR VFX"
  generatingDetail.Text="Reading prompt • building layer plan • matching 2D sprites"
  progressFill.Size=UDim2.new(.08,0,1,0)
 end
end
local function clearWorld()
 for _,entry in ipairs(previewEmitters) do
  if entry.view then pcall(function() entry.view:Destroy() end) end
 end
 for _,v in ipairs(world:GetChildren()) do v:Destroy() end
 table.clear(previewEmitters)
end
local function curve(a,b,c)
 return NumberSequence.new({NumberSequenceKeypoint.new(0,a),NumberSequenceKeypoint.new(.5,b),NumberSequenceKeypoint.new(1,c)})
end
local function render(kind,spec)
 clearWorld()
 local textureId=""
 for _,layer in ipairs(spec and spec.layers or {}) do if type(layer.textureId)=="string" and layer.textureId~="" then textureId=layer.textureId; break end end
 textureImage.Image=textureId~="" and (string.sub(textureId,1,10)=="rbxasset://" and textureId or "rbxassetid://"..textureId) or ""
 textureCaption.Text=textureId~="" and (string.sub(textureId,1,10)=="rbxasset://" and "ROBLOX BUILT-IN" or "ID "..textureId) or "NO TEXTURE MATCH"
 textureCard.Visible=true
 local anchor=Instance.new("Part")
 anchor.Name="Invisible2DParticleAnchor"; anchor.Size=Vector3.new(.1,.1,.1); anchor.Transparency=1
 anchor.Anchored=true; anchor.CanCollide=false; anchor.CanTouch=false; anchor.CanQuery=false
 anchor.CFrame=CFrame.new(0,0,0); anchor.Parent=world
 local layers=spec and spec.layers or {}
 for index,layer in ipairs(layers) do
  if layer.enabled~=false then
   local attachment=Instance.new("Attachment")
   attachment.Name="Layer_"..tostring(index).."_"..tostring(layer.name or "Particle")
   attachment.Position=Vector3.new(tonumber(layer.offsetX) or 0,tonumber(layer.offsetY) or 0,tonumber(layer.offsetZ) or 0)
   attachment.Parent=anchor
   local emitter=Instance.new("ParticleEmitter")
   emitter.Name=tostring(layer.name or ("ParticleLayer"..index))
   if type(layer.textureId)=="string" and layer.textureId~="" then emitter.Texture=layer.textureId end
   if layer.flipbookGrid and layer.flipbookGrid~="None" then
    local okGrid,grid=pcall(function() return Enum.ParticleFlipbookLayout[layer.flipbookGrid] end)
    if okGrid and grid then
     emitter.FlipbookLayout=grid
     emitter.FlipbookMode=Enum.ParticleFlipbookMode.OneShot
     emitter.FlipbookFramerate=NumberRange.new(16,24)
     emitter.FlipbookBlendFrames=true
    end
   end
   local directionName=tostring(layer.emissionDirection or "Top")
    local directionOk,directionValue=pcall(function() return Enum.NormalId[directionName] end)
    emitter.EmissionDirection=(directionOk and directionValue) or Enum.NormalId.Top
   emitter.Enabled=emitView
   emitter.Rate=emitView and math.clamp(tonumber(layer.rate) or 0,0,80) or 0
   emitter.Lifetime=NumberRange.new(math.max(.1,tonumber(layer.lifetimeMin) or .3),math.max(.1,tonumber(layer.lifetimeMax) or .8))
   emitter.Speed=NumberRange.new(math.max(0,tonumber(layer.speedMin) or 1),math.max(0,tonumber(layer.speedMax) or 6))
   emitter.SpreadAngle=Vector2.new(math.clamp(tonumber(layer.spreadX) or 45,0,180),math.clamp(tonumber(layer.spreadY) or 45,0,180))
   emitter.Drag=math.clamp(tonumber(layer.drag) or 1,0,30)
   emitter.LightEmission=math.clamp(tonumber(layer.lightEmission) or 1,0,1)
   emitter.Rotation=NumberRange.new(tonumber(layer.rotationMin) or -180,tonumber(layer.rotationMax) or 180)
   emitter.RotSpeed=NumberRange.new(tonumber(layer.rotSpeedMin) or -90,tonumber(layer.rotSpeedMax) or 90)
   emitter.Size=curve((tonumber(layer.sizeStart) or .2)*2.5,(tonumber(layer.sizeMid) or 1)*2.5,(tonumber(layer.sizeEnd) or 0)*2.5)
   emitter.Transparency=curve(tonumber(layer.transparencyStart) or 0,tonumber(layer.transparencyMid) or .2,tonumber(layer.transparencyEnd) or 1)
   local rgb=spec.colorRGB or {255,105,35}
   local color=Color3.fromRGB(math.clamp(tonumber(rgb[1]) or 255,0,255),math.clamp(tonumber(rgb[2]) or 105,0,255),math.clamp(tonumber(rgb[3]) or 35,0,255))
   emitter.Color=ColorSequence.new(color,Color3.new(1,.78,.4))
   emitter.ZOffset=math.clamp(tonumber(layer.offsetZ) or 0,-10,10)
   emitter.Parent=attachment
   local viewEmitter=nil
   if ViewportEmitter then
    local okView,resultView=pcall(function() return ViewportEmitter.fromParticleEmitter(emitter,anchor,camera) end)
    if okView then viewEmitter=resultView end
   end
   local count=math.clamp(math.floor(tonumber(layer.emitCount) or 25),0,160)
   local rate=math.clamp(math.max(tonumber(layer.rate) or 0,count/math.max(1,tonumber(spec.duration) or 5)),0,80)
   emitter.Rate=emitView and rate or 0
   emitter.Enabled=emitView
   table.insert(previewEmitters,{emitter=emitter,view=viewEmitter,count=count,rate=rate})
   if viewEmitter then
    if emitView and rate>0 then viewEmitter:Start() else viewEmitter:Stop(); viewEmitter:Emit(count) end
   elseif not emitView then
    emitter:Emit(count)
   end
  end
 end
 local rgb=spec and spec.colorRGB or {255,105,35}
 viewport.BackgroundColor3=Color3.fromRGB(248,250,253)
 previewZoom=math.clamp(tonumber(spec and spec.cameraZoom) or 24,8,60)
 camera.CFrame=CFrame.lookAt(Vector3.new(0,0,previewZoom),Vector3.new(0,0,0))
 previewTitle.Text="2D PARTICLE PREVIEW  •  "..string.upper(kind)
 previewHint.Text=tostring(#layers).." layered ParticleEmitters • invisible anchor • no meshes or 3D geometry"
end

local function moduleSource(kind,spec,promptText)
 local layers=spec and spec.layers or {}
 local rows={}
 for _,l in ipairs(layers) do
  if l.enabled~=false then
   local function n(k,d) return tostring(tonumber(l[k]) or d) end
   rows[#rows+1]="{name="..string.format("%q",tostring(l.name or "ParticleLayer"))..",textureId="..string.format("%q",tostring(l.textureId or ""))..",rate="..n("rate",0)..",emitCount="..n("emitCount",30)..",lifeMin="..n("lifetimeMin",.3)..",lifeMax="..n("lifetimeMax",.8)..",speedMin="..n("speedMin",1)..",speedMax="..n("speedMax",7)..",spreadX="..n("spreadX",45)..",spreadY="..n("spreadY",45)..",drag="..n("drag",1)..",light="..n("lightEmission",1)..",rotMin="..n("rotationMin",-180)..",rotMax="..n("rotationMax",180)..",rotSpeedMin="..n("rotSpeedMin",-90)..",rotSpeedMax="..n("rotSpeedMax",90)..",sizeStart="..n("sizeStart",.2)..",sizeMid="..n("sizeMid",1)..",sizeEnd="..n("sizeEnd",0)..",transStart="..n("transparencyStart",0)..",transMid="..n("transparencyMid",.2)..",transEnd="..n("transparencyEnd",1)..",direction="..string.format("%q",tostring(l.emissionDirection or "Top"))..",flipbookGrid="..string.format("%q",tostring(l.flipbookGrid or "None"))..",offset=Vector3.new("..n("offsetX",0)..","..n("offsetY",0)..","..n("offsetZ",0)..")}"
  end
 end
 local rgb=spec and spec.colorRGB or {255,105,35}
 local promptSafe=string.gsub(string.sub(promptText or "",1,160),"[%c]"," ")
 local source=[=[-- AETHERFORGE • GENERATED 2D PARTICLE MODULE
-- Effect: __TYPE__
-- Prompt: __PROMPT__
-- Pure ParticleEmitter / flipbook sprite composition. No visible Parts, meshes, beams or 3D geometry.
-- Usage: local fx=require(path.To.Module).Play(workspace, Vector3.new(0,5,0), Vector3.new(0,0,-1), {Loop=true})\n-- Stop: fx:Stop()  Resume: fx:Resume()  Destroy: fx:Destroy()
local Debris=game:GetService("Debris")
local Effect={}
local DEFAULT_COLOR=Color3.fromRGB(__R__,__G__,__B__)
local DEFAULT_SCALE=__SCALE__
local LAYERS={__LAYERS__}
local function seq(a,b,c) return NumberSequence.new({NumberSequenceKeypoint.new(0,a),NumberSequenceKeypoint.new(.5,b),NumberSequenceKeypoint.new(1,c)}) end
function Effect.Play(parent,origin,direction,config)
 config=config or {}; parent=parent or workspace
 direction=(direction and direction.Magnitude>0) and direction.Unit or Vector3.new(0,0,-1)
 local scale=math.clamp(tonumber(config.Scale) or DEFAULT_SCALE,.2,5)
 local color=config.Color or DEFAULT_COLOR
 local folder=Instance.new("Folder"); folder.Name="AetherForge2D_ __TYPE__"; folder.Parent=parent
  local controller={Folder=folder,Emitters={},Stopped=false,Loop=config.Loop~=false}
  function controller:Stop()
   self.Stopped=true
   for _,em in ipairs(self.Emitters) do em.Enabled=false end
  end
  function controller:Resume()
   if not self.Folder or not self.Folder.Parent then return end
   self.Stopped=false
   if self.Loop then for _,em in ipairs(self.Emitters) do em.Enabled=true end end
  end
  function controller:Destroy()
   self.Stopped=true
   for _,em in ipairs(self.Emitters) do em.Enabled=false end
   if self.Folder then self.Folder:Destroy() end
  end
 local anchor=Instance.new("Part"); anchor.Name="InvisibleParticleAnchor"; anchor.Size=Vector3.new(.05,.05,.05); anchor.Transparency=1
 anchor.Anchored=true; anchor.CanCollide=false; anchor.CanTouch=false; anchor.CanQuery=false; anchor.CastShadow=false
 anchor.CFrame=CFrame.lookAt(origin,origin+direction); anchor.Parent=folder
 for i,layer in ipairs(LAYERS) do
  local attachment=Instance.new("Attachment"); attachment.Name=layer.name; attachment.Position=layer.offset*scale; attachment.Parent=anchor
  local emitter=Instance.new("ParticleEmitter")
  emitter.Name=layer.name
  local texture=config.TextureId or layer.textureId
  if texture and texture~="" then emitter.Texture=texture end
  local directionName=tostring(layer.direction or "Top")
   local directionOk,directionValue=pcall(function() return Enum.NormalId[directionName] end)
   emitter.EmissionDirection=(directionOk and directionValue) or Enum.NormalId.Top
  if layer.flipbookGrid and layer.flipbookGrid~="None" then
   local okGrid,grid=pcall(function() return Enum.ParticleFlipbookLayout[layer.flipbookGrid] end)
   if okGrid and grid then
    emitter.FlipbookLayout=grid
    emitter.FlipbookMode=Enum.ParticleFlipbookMode.OneShot
    emitter.FlipbookFramerate=NumberRange.new(16,24)
    emitter.FlipbookBlendFrames=true
   end
  end
  local loopRate=math.max(layer.rate,layer.emitCount/math.max(1,tonumber(config.Duration) or 5))
  emitter.Rate=(config.Loop==false) and 0 or loopRate
  emitter.Enabled=config.Loop~=false
  emitter.Lifetime=NumberRange.new(layer.lifeMin,layer.lifeMax)
  emitter.Speed=NumberRange.new(layer.speedMin*scale,layer.speedMax*scale)
  emitter.SpreadAngle=Vector2.new(layer.spreadX,layer.spreadY)
  emitter.Drag=layer.drag; emitter.LightEmission=layer.light
  emitter.Rotation=NumberRange.new(layer.rotMin,layer.rotMax)
  emitter.RotSpeed=NumberRange.new(layer.rotSpeedMin,layer.rotSpeedMax)
  emitter.Size=seq(layer.sizeStart*scale,layer.sizeMid*scale,layer.sizeEnd*scale)
  emitter.Transparency=seq(layer.transStart,layer.transMid,layer.transEnd)
  emitter.Color=ColorSequence.new(color,Color3.new(1,.78,.4))
  emitter.Parent=attachment
  table.insert(controller.Emitters,emitter)
  if config.Loop==false then
   emitter.Rate=0
   emitter.Enabled=false
   emitter:Emit(math.clamp(math.floor(layer.emitCount*(tonumber(config.ParticleMultiplier) or 1)),0,250))
  end
 end
 local duration=math.clamp(tonumber(config.Duration) or 6,1,30)
 if config.Loop==false then Debris:AddItem(folder,duration+2) end
 return controller
end
return Effect
]=]
 local replacements={__TYPE__=kind,__PROMPT__=promptSafe,__R__=tostring(math.floor(rgb[1] or 255)),__G__=tostring(math.floor(rgb[2] or 105)),__B__=tostring(math.floor(rgb[3] or 35)),__SCALE__=tostring(tonumber(spec and spec.scale) or 1),__LAYERS__=table.concat(rows,",\n ")}
 for key,value in pairs(replacements) do source=source:gsub(key,function() return value end) end
 return source
end

local function runAI(mode)
 if busy then return end
 local text=prompt.Text
 if #text:gsub("%s","")<3 then status.Text="Enter a longer prompt first."; return end
 busy=true; generate.Text=mode=="improve" and "IMPROVING..." or "GENERATING..."
 generatingTitle.Text=mode=="improve" and "IMPROVING YOUR VFX" or "DESIGNING YOUR VFX"
 generatingDetail.Text="Analyzing prompt • planning layers • selecting sprites"
 generatingOverlay.Visible=true; progressFill.Size=UDim2.new(.08,0,1,0)
 task.spawn(function()
  while busy and generatingOverlay.Visible do
   local tw=TweenService:Create(progressFill,TweenInfo.new(1.25,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{Size=UDim2.new(.88,0,1,0)})
   tw:Play(); tw.Completed:Wait()
   if not busy then break end
   progressFill.Size=UDim2.new(.08,0,1,0)
  end
 end)
 message(text,false)
 table.insert(historyEntries,{prompt=text,kind=selectedType,mode=mode,at=os.date("%H:%M:%S")}); while #historyEntries>40 do table.remove(historyEntries,1) end; refreshHistory()
 local query=text
 if mode=="improve" then query="Improve this effect while preserving its concept. Original prompt: "..text end
 status.Text=(selectedType=="Auto" and "AETHERFORGE AGENT • DETECTING EFFECT TYPE FROM PROMPT..." or "AETHERFORGE AGENT • BUILDING "..string.upper(selectedType).." LAYERS...")
 local options={style=selectedStyle,quality=selectedQuality,textureMode=textureMode,modelPreference=modelPreference,previousSpec=mode=="improve" and currentSpec or nil,conversation=conversationHistory}
 local ok,result=pcall(function()
  local started=startAI:InvokeServer(query,selectedType,mode,options)
  if type(started)~="table" or started.ok~=true or type(started.jobId)~="string" then return started or {ok=false,error="AI job could not start"} end
  generatingDetail.Text="Job queued • waiting for the free Workers AI model..."
  for attempt=1,75 do
   task.wait(1)
   local polled=pollAI:InvokeServer(started.jobId)
   if type(polled)=="table" and polled.status=="complete" and type(polled.result)=="table" then return polled.result end
   if type(polled)=="table" and polled.status=="error" then return {ok=false,error=polled.error or "AI job failed",detail=polled.detail} end
   generatingDetail.Text="AETHERFORGE AGENT • generating layer plan • "..tostring(attempt).."s"
   progressFill.Size=UDim2.new(math.min(.12+attempt/95,.92),0,1,0)
  end
  return {ok=false,error="AI job is still running after 75 seconds. Try again shortly."}
 end)
 local spec=nil
 if ok and type(result)=="table" and result.ok==true and type(result.spec)=="table" then
  spec=result.spec; currentSpec=spec
  status.Text="AETHERFORGE AGENT • "..selectedStyle.." • "..selectedQuality.." • "..tostring(#(spec.layers or {})).." LAYERS"
  message("Prompt analysis selected: "..tostring(spec.effectType or "Unknown")..". Created "..tostring(spec.effectType or "VFX").." • "..selectedStyle.." • "..selectedQuality..". Layers: "..table.concat(spec.visualLayers or {},", ")..". "..tostring(spec.designNotes or ""),true)
 else
  local reason=type(result)=="table" and result.error or tostring(result)
  status.Text="WORKERS AI ERROR: "..tostring(reason).." • LOCAL PREVIEW"
  spec={effectType=selectedType=="Auto" and "Fireball" or selectedType,colorRGB={255,105,35},scale=1,particleCount=32,visualLayers={"Core","Glow","Embers"},designNotes="Local fallback; AI not connected",layers={{name="Core Glow",emitCount=60,rate=0,lifetimeMin=.3,lifetimeMax=.7,speedMin=1,speedMax=4,spreadX=45,spreadY=45,lightEmission=1,sizeStart=.2,sizeMid=2,sizeEnd=0,transparencyStart=0,transparencyMid=.2,transparencyEnd=1},{name="Spark Streaks",emitCount=45,rate=0,lifetimeMin=.2,lifetimeMax=.5,speedMin=8,speedMax=18,spreadX=80,spreadY=80,lightEmission=1,sizeStart=.12,sizeMid=.3,sizeEnd=0,transparencyStart=0,transparencyMid=.2,transparencyEnd=1},{name="Soft Smoke",emitCount=30,rate=0,lifetimeMin=.5,lifetimeMax=1.2,speedMin=1,speedMax=3,spreadX=100,spreadY=100,lightEmission=.2,sizeStart=.4,sizeMid=1.8,sizeEnd=2.5,transparencyStart=.4,transparencyMid=.6,transparencyEnd=1}}}
  currentSpec=spec; message("Cloudflare Workers AI did not return a valid effect. Local preview is shown. Details: "..tostring(reason),true)
 end
 currentPrompt=text
 local renderType=spec.effectType or (selectedType=="Auto" and "Fireball" or selectedType)
 render(renderType,spec)
 code.Text=moduleSource(renderType,spec,text)
 moduleLabel.Text="GENERATED MODULESCRIPT  •  "..renderType
 generate.Text="GENERATE"; busy=false; generatingOverlay.Visible=false
end
generate.Activated:Connect(function() runAI("generate") end)
zoomIn.Activated:Connect(function() previewZoom=math.max(8,previewZoom-3); camera.CFrame=CFrame.lookAt(Vector3.new(0,0,previewZoom),Vector3.new(0,0,0)) end)
zoomOut.Activated:Connect(function() previewZoom=math.min(60,previewZoom+3); camera.CFrame=CFrame.lookAt(Vector3.new(0,0,previewZoom),Vector3.new(0,0,0)) end)
emitToggle.Activated:Connect(function()
 emitView=not emitView
 for _,entry in ipairs(previewEmitters) do
  entry.emitter.Enabled=false
  if entry.view then
   if emitView and entry.rate>0 then entry.view:Start() else entry.view:Stop(); if not emitView then entry.view:Emit(entry.count) end end
  else
   entry.emitter.Enabled=emitView
   entry.emitter.Rate=emitView and entry.rate or 0
   if not emitView then entry.emitter:Emit(entry.count) end
  end
 end
 emitToggle.Text=emitView and "EMIT VIEW: ON" or "EMIT VIEW: OFF"
end)
improve.Activated:Connect(function() runAI("improve") end)
clear.Activated:Connect(function() prompt.Text=""; code.Text=""; historyPanel.Visible=false; currentSpec=nil; currentPrompt=""; clearWorld(); previewTitle.Text="2D PARTICLE PREVIEW  •  EMPTY STAGE"; textureImage.Image=""; textureCaption.Text="NO TEXTURE"; status.Text="Workspace cleared"; message("Preview cleared. Previous prompts remain in chat history.",true) end)
copy.Activated:Connect(function()
 if code.Text=="" then status.Text="Generate an effect before copying."; return end
 code:CaptureFocus()
 pcall(function() code.SelectionStart=1; code.CursorPosition=#code.Text end)
 status.Text="All ModuleScript code selected. Use your device Copy action."
 copy.Text="CODE SELECTED"
 task.delay(1.8,function() if copy.Parent then copy.Text="COPY MODULE" end end)
end)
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
print("[AetherForge] 2D ParticleEmitter workspace + chat + improve loaded")
