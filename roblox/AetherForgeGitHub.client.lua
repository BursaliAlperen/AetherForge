-- AetherForge Roblox UI + local VFX preview
-- Place as LocalScript in StarterPlayer > StarterPlayerScripts.
-- GitHub supplies data only. Preview geometry is trusted local Luau.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local bridge = ReplicatedStorage:WaitForChild("AetherForge", 20)
if not bridge then warn("[AetherForge] Server bridge missing."); return end
local fetch = bridge:WaitForChild("FetchManifest", 20)
local generateAI = bridge:WaitForChild("GenerateVFX", 20)
if not fetch then warn("[AetherForge] FetchManifest missing."); return end
if not generateAI then warn("[AetherForge] GenerateVFX remote missing."); return end

local COLORS = {
    Beam = Color3.fromRGB(80, 190, 255),
    Crater = Color3.fromRGB(255, 145, 75),
    Fireball = Color3.fromRGB(255, 92, 35),
    Shockwave = Color3.fromRGB(255, 190, 80),
    ["Flame Rain"] = Color3.fromRGB(255, 105, 35),
    Aura = Color3.fromRGB(255, 135, 65),
}
local TYPES = {"Beam", "Crater", "Fireball", "Shockwave", "Flame Rain", "Aura"}
local selectedType = "Fireball"
local textureAssets = {}
local busy = false
local previewFolder

local function make(class, props, parent)
    local obj = Instance.new(class)
    for k, v in pairs(props or {}) do obj[k] = v end
    obj.Parent = parent
    return obj
end

local gui = make("ScreenGui", {
    Name = "AetherForgeUI", ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling
}, player:WaitForChild("PlayerGui"))

local main = make("Frame", {
    Name = "Main", AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.92, 0, 0, 490),
    BackgroundColor3 = Color3.fromRGB(13, 16, 25), BorderSizePixel = 0
}, gui)
make("UICorner", {CornerRadius = UDim.new(0, 16)}, main)
make("UIStroke", {Color = Color3.fromRGB(60, 75, 105), Transparency = 0.25, Thickness = 1}, main)
make("UISizeConstraint", {MinSize = Vector2.new(300, 420), MaxSize = Vector2.new(560, 560)}, main)

local header = make("Frame", {Size = UDim2.new(1,0,0,66), BackgroundColor3 = Color3.fromRGB(22,27,42), BorderSizePixel=0}, main)
make("UICorner", {CornerRadius=UDim.new(0,16)}, header)
local title = make("TextLabel", {
    BackgroundTransparency=1, Position=UDim2.fromOffset(18,9), Size=UDim2.new(1,-36,0,25),
    Font=Enum.Font.GothamBlack, Text="AETHERFORGE", TextColor3=Color3.fromRGB(240,245,255),
    TextSize=20, TextXAlignment=Enum.TextXAlignment.Left
}, header)
local subtitle = make("TextLabel", {
    BackgroundTransparency=1, Position=UDim2.fromOffset(19,35), Size=UDim2.new(1,-38,0,18),
    Font=Enum.Font.Gotham, Text="ROBLOX VFX GENERATOR  /  LIVE PREVIEW",
    TextColor3=Color3.fromRGB(125,153,190), TextSize=10, TextXAlignment=Enum.TextXAlignment.Left
}, header)

local status = make("TextLabel", {
    BackgroundTransparency=1, Position=UDim2.new(1,-155,0,13), Size=UDim2.fromOffset(135,18),
    Font=Enum.Font.GothamMedium, Text="CONNECTING...", TextColor3=Color3.fromRGB(255,190,95),
    TextSize=10, TextXAlignment=Enum.TextXAlignment.Right
}, header)

local content = make("Frame", {BackgroundTransparency=1, Position=UDim2.fromOffset(16,78), Size=UDim2.new(1,-32,1,-92)}, main)
local promptLabel = make("TextLabel", {
    BackgroundTransparency=1, Size=UDim2.new(1,0,0,20), Font=Enum.Font.GothamBold,
    Text="DESCRIBE YOUR EFFECT", TextColor3=Color3.fromRGB(205,215,235), TextSize=11,
    TextXAlignment=Enum.TextXAlignment.Left
}, content)
local prompt = make("TextBox", {
    Position=UDim2.fromOffset(0,25), Size=UDim2.new(1,0,0,68), BackgroundColor3=Color3.fromRGB(24,29,43),
    BorderSizePixel=0, ClearTextOnFocus=false, MultiLine=true, TextWrapped=true,
    PlaceholderText="e.g. anime flame beam with a wide impact ring...",
    Text="Anime fireball with a bright core and ember trail",
    Font=Enum.Font.Gotham, TextSize=13, TextColor3=Color3.fromRGB(235,240,250),
    PlaceholderColor3=Color3.fromRGB(105,118,140), TextXAlignment=Enum.TextXAlignment.Left,
    TextYAlignment=Enum.TextYAlignment.Top
}, content)
make("UICorner", {CornerRadius=UDim.new(0,9)}, prompt)
make("UIPadding", {PaddingTop=UDim.new(0,10), PaddingBottom=UDim.new(0,8), PaddingLeft=UDim.new(0,11), PaddingRight=UDim.new(0,11)}, prompt)

local typeLabel = make("TextLabel", {
    BackgroundTransparency=1, Position=UDim2.fromOffset(0,105), Size=UDim2.new(1,0,0,20),
    Font=Enum.Font.GothamBold, Text="EFFECT STRUCTURE", TextColor3=Color3.fromRGB(205,215,235),
    TextSize=11, TextXAlignment=Enum.TextXAlignment.Left
}, content)
local typeFrame = make("Frame", {BackgroundTransparency=1, Position=UDim2.fromOffset(0,130), Size=UDim2.new(1,0,0,82)}, content)
local grid = make("UIGridLayout", {
    CellSize=UDim2.new(1/3,-6,0,34), CellPadding=UDim2.fromOffset(7,7),
    SortOrder=Enum.SortOrder.LayoutOrder
}, typeFrame)
local typeButtons = {}
local function selectType(name)
    selectedType = name
    for key, button in pairs(typeButtons) do
        button.BackgroundColor3 = key == name and Color3.fromRGB(72,91,145) or Color3.fromRGB(27,33,49)
        button.TextColor3 = key == name and Color3.new(1,1,1) or Color3.fromRGB(170,185,210)
    end
end
for i, name in ipairs(TYPES) do
    local b = make("TextButton", {
        Name=name:gsub("%s",""), LayoutOrder=i, Text=name, AutoButtonColor=true,
        BackgroundColor3=Color3.fromRGB(27,33,49), BorderSizePixel=0,
        Font=Enum.Font.GothamSemibold, TextSize=11, TextColor3=Color3.fromRGB(170,185,210)
    }, typeFrame)
    make("UICorner", {CornerRadius=UDim.new(0,8)}, b)
    typeButtons[name] = b
    b.Activated:Connect(function() selectType(name) end)
end
selectType(selectedType)

local generate = make("TextButton", {
    Position=UDim2.new(0,0,0,225), Size=UDim2.new(1,0,0,44),
    BackgroundColor3=Color3.fromRGB(103,83,210), BorderSizePixel=0,
    Text="GENERATE  •  PREVIEW IN WORLD", Font=Enum.Font.GothamBold,
    TextSize=13, TextColor3=Color3.new(1,1,1), AutoButtonColor=true
}, content)
make("UICorner", {CornerRadius=UDim.new(0,10)}, generate)

local info = make("TextLabel", {
    BackgroundTransparency=1, Position=UDim2.fromOffset(0,278), Size=UDim2.new(1,0,0,42),
    Font=Enum.Font.Gotham, Text="Local geometry preview • GitHub manifest status loading",
    TextColor3=Color3.fromRGB(130,145,170), TextSize=11, TextWrapped=true,
    TextXAlignment=Enum.TextXAlignment.Left, TextYAlignment=Enum.TextYAlignment.Top
}, content)


local function buildModuleSource(kind, promptText)
    local promptLine = string.gsub(string.gsub(promptText or "", "[%c]", " "), "%-", " ")
    promptLine = string.sub(promptLine, 1, 160)
    local body
    if kind == "Beam" then
        body = "local a=part(folder,'Start',Vector3.new(.2,.2,.2),CFrame.new(origin),color,Enum.Material.Neon,Enum.PartType.Block,1)\nlocal b=part(folder,'End',Vector3.new(.2,.2,.2),CFrame.new(target),color,Enum.Material.Neon,Enum.PartType.Block,1)\nlocal x,y=Instance.new('Attachment'),Instance.new('Attachment') x.Parent=a y.Parent=b\nlocal beam=Instance.new('Beam') beam.Attachment0=x beam.Attachment1=y beam.Width0=3*scale beam.Width1=.2*scale beam.LightEmission=1 beam.Color=ColorSequence.new(color) beam.Parent=folder"
    elseif kind == "Crater" then
        body = "for i=1,24 do local a=math.pi*2*i/24 local r=8*scale local rock=part(folder,'CraterRock',Vector3.new(2,2,2)*scale,CFrame.new(origin+Vector3.new(math.cos(a)*r,1,math.sin(a)*r))*CFrame.Angles(a,0,a),Color3.fromRGB(65,58,54),Enum.Material.Slate) TweenService:Create(rock,TweenInfo.new(.4),{Position=rock.Position+Vector3.new(0,3*scale,0)}):Play() end\nlocal ring=part(folder,'CraterRing',Vector3.new(1,.2,1),CFrame.new(origin)*CFrame.Angles(0,0,math.rad(90)),color,Enum.Material.Neon,Enum.PartType.Cylinder,.1) TweenService:Create(ring,TweenInfo.new(.7),{Size=Vector3.new(18, .2,18)*scale,Transparency=1}):Play()"
    elseif kind == "Fireball" then
        body = "local ball=part(folder,'Fireball',Vector3.new(4,4,4)*scale,CFrame.lookAt(origin,target),color,Enum.Material.Neon,Enum.PartType.Ball) local at0,at1=Instance.new('Attachment'),Instance.new('Attachment') at0.Position=Vector3.new(0,0,1.5) at1.Position=Vector3.new(0,0,-1.5) at0.Parent=ball at1.Parent=ball local trail=Instance.new('Trail') trail.Attachment0=at0 trail.Attachment1=at1 trail.Lifetime=.4 trail.Color=ColorSequence.new(color) trail.Parent=ball TweenService:Create(ball,TweenInfo.new(.8),{Position=target,Size=Vector3.new(.5,.5,.5)}):Play()"
    elseif kind == "Shockwave" then
        body = "for i=1,4 do local ring=part(folder,'ShockwaveRing',Vector3.new(1,.2,1),CFrame.new(origin)*CFrame.Angles(0,0,math.rad(90)),color,Enum.Material.Neon,Enum.PartType.Cylinder,.08) TweenService:Create(ring,TweenInfo.new(.9),{Size=Vector3.new((24+i*4)*scale,.2,(24+i*4)*scale),Transparency=1}):Play() end"
    elseif kind == "Flame Rain" then
        body = "for i=1,12 do local offset=Vector3.new(math.random(-12,12),math.random(20,32),math.random(-12,12))*scale local meteor=part(folder,'FlameMeteor',Vector3.new(2,2,2)*scale,CFrame.new(origin+offset),color,Enum.Material.Neon,Enum.PartType.Ball) TweenService:Create(meteor,TweenInfo.new(.8),{Position=origin+Vector3.new(offset.X,-2,offset.Z),Size=Vector3.new(.2,.2,.2)}):Play() end"
    else
        body = "local core=part(folder,'AuraCore',Vector3.new(2,2,2)*scale,CFrame.new(origin),color,Enum.Material.Neon,Enum.PartType.Ball,.2) local ring=part(folder,'AuraRing',Vector3.new(1,.2,1),CFrame.new(origin)*CFrame.Angles(0,0,math.rad(90)),color,Enum.Material.Neon,Enum.PartType.Cylinder,.1) TweenService:Create(core,TweenInfo.new(1.2),{Size=Vector3.new(9,9,9)*scale,Transparency=1}):Play() TweenService:Create(ring,TweenInfo.new(1.2),{Size=Vector3.new(12,.2,12)*scale,Transparency=1}):Play()"
    end
    return "-- AETHERFORGE MODULE | " .. kind .. "\n-- Prompt: " .. promptLine .. "\nlocal TweenService=game:GetService('TweenService')\nlocal Debris=game:GetService('Debris')\nlocal M={}\nlocal function part(parent,name,size,cf,color,material,shape,transparency) local p=Instance.new('Part') p.Name=name p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false p.Size=size p.CFrame=cf p.Color=color p.Material=material or Enum.Material.Neon p.Shape=shape or Enum.PartType.Block p.Transparency=transparency or 0 p.Parent=parent return p end\nlocal function emitParticles(parent,at,color,texture,flipbook) local anchor=part(parent,'ParticleAnchor',Vector3.new(.2,.2,.2),CFrame.new(at),color,Enum.Material.SmoothPlastic,Enum.PartType.Block,1) local attachment=Instance.new('Attachment') attachment.Parent=anchor local emitter=Instance.new('ParticleEmitter') if texture and texture~='' then emitter.Texture=texture end if flipbook then emitter.FlipbookLayout=Enum.ParticleFlipbookLayout.Grid4x4 emitter.FlipbookMode=Enum.ParticleFlipbookMode.OneShot emitter.FlipbookFramerate=NumberRange.new(24) emitter.FlipbookBlendFrames=true end emitter.Color=ColorSequence.new(color) emitter.LightEmission=.9 emitter.LightInfluence=0 emitter.Rate=0 emitter.Lifetime=NumberRange.new(.4,.9) emitter.Speed=NumberRange.new(7,16) emitter.SpreadAngle=Vector2.new(180,180) emitter.Drag=3 emitter.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.55),NumberSequenceKeypoint.new(1,0)}) emitter.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.05),NumberSequenceKeypoint.new(1,1)}) emitter.Parent=attachment emitter:Emit(32) Debris:AddItem(anchor,2) end\nfunction M.Play(parent,origin,direction,config) config=config or {} local color=config.Color or Color3.fromRGB(255,105,35) local scale=math.clamp(tonumber(config.Scale) or 1,.25,5) direction=(direction and direction.Magnitude>0) and direction.Unit or Vector3.new(0,0,-1) local target=origin+direction*28*scale local folder=Instance.new('Folder') folder.Name='AetherForge_" .. kind:gsub("%W","") .. "' folder.Parent=parent Debris:AddItem(folder,tonumber(config.Lifetime) or 6)\n" .. body .. "\nemitParticles(folder,origin,color,config.TextureId,config.Flipbook == true)\nreturn folder end\nreturn M"
end

local outputPanel = make("Frame", {Name="ModuleOutput",Visible=false,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(.94,0,.82,0),BackgroundColor3=Color3.fromRGB(12,15,23),BorderSizePixel=0,ZIndex=20},gui)
make("UICorner",{CornerRadius=UDim.new(0,14)},outputPanel)
local outputTitle=make("TextLabel",{BackgroundTransparency=1,Position=UDim2.fromOffset(12,8),Size=UDim2.new(1,-58,0,28),Font=Enum.Font.GothamBold,Text="GENERATED MODULESCRIPT  •  TAP CODE TO COPY",TextColor3=Color3.fromRGB(240,245,255),TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=21},outputPanel)
local closeOutput=make("TextButton",{Position=UDim2.new(1,-42,0,7),Size=UDim2.fromOffset(32,30),Text="X",BackgroundColor3=Color3.fromRGB(45,52,70),TextColor3=Color3.new(1,1,1),Font=Enum.Font.GothamBold,TextSize=13,BorderSizePixel=0,ZIndex=21},outputPanel)
make("UICorner",{CornerRadius=UDim.new(0,8)},closeOutput)
local codeBox=make("TextBox",{Name="GeneratedSource",Position=UDim2.fromOffset(10,44),Size=UDim2.new(1,-20,1,-54),BackgroundColor3=Color3.fromRGB(20,25,37),BorderSizePixel=0,ClearTextOnFocus=false,MultiLine=true,TextWrapped=false,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,Font=Enum.Font.Code,TextSize=10,TextColor3=Color3.fromRGB(205,220,245),Text="",TextEditable=true,ZIndex=21},outputPanel)
make("UICorner",{CornerRadius=UDim.new(0,8)},codeBox)
make("UIPadding",{PaddingTop=UDim.new(0,8),PaddingLeft=UDim.new(0,8),PaddingRight=UDim.new(0,8)},codeBox)
closeOutput.Activated:Connect(function() outputPanel.Visible=false end)

local function newPreview()
    if previewFolder then previewFolder:Destroy() end
    previewFolder = make("Folder", {Name="AetherForge_LocalPreview"}, workspace)
    Debris:AddItem(previewFolder, 18)
    return previewFolder
end
local function part(parent, name, size, cf, color, material, transparency, shape)
    local p = make("Part", {
        Name=name, Anchored=true, CanCollide=false, CanTouch=false, CanQuery=false,
        Size=size, CFrame=cf, Color=color, Material=material or Enum.Material.Neon,
        Transparency=transparency or 0, Shape=shape or Enum.PartType.Block,
        CastShadow=false
    }, parent)
    return p
end
local function tween(obj, duration, goals, style)
    local t = TweenService:Create(obj, TweenInfo.new(duration, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goals)
    t:Play()
    return t
end
local function makeBurst(parent, at, color, amount, textureId, flipbook)
    local anchor = part(parent, "ParticleAnchor", Vector3.new(1,1,1), CFrame.new(at), color, Enum.Material.SmoothPlastic, 1)
    local att = make("Attachment", {}, anchor)
    local emitter = make("ParticleEmitter", {
        Color=ColorSequence.new(color, Color3.fromRGB(255,225,150)),
        LightEmission=0.9, Rate=0, Lifetime=NumberRange.new(0.45,1.1),
        Speed=NumberRange.new(9,22), SpreadAngle=Vector2.new(180,180),
        Drag=3, Acceleration=Vector3.new(0,5,0),
        Size=NumberSequence.new({NumberSequenceKeypoint.new(0,0.7),NumberSequenceKeypoint.new(1,0)}),
        Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.05),NumberSequenceKeypoint.new(1,1)}),
        Rotation=NumberRange.new(0,360), RotSpeed=NumberRange.new(-180,180),
        LightInfluence=0, Enabled=false
    }, att)
    if textureId and textureId ~= "" then
        emitter.Texture = "rbxassetid://" .. tostring(textureId)
        if flipbook == true then
            emitter.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
            emitter.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
            emitter.FlipbookFramerate = NumberRange.new(24)
            emitter.FlipbookBlendFrames = true
        end
    end
    emitter:Emit(amount or 30)
    Debris:AddItem(anchor, 3)
end

local function preview(kind, textPrompt, aiSpec)
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then info.Text="Character not ready. Spawn first."; return end
    local folder = newPreview()
    local color = COLORS[kind] or COLORS.Fireball
    if aiSpec and type(aiSpec.colorRGB) == "table" and #aiSpec.colorRGB == 3 then
        color = Color3.fromRGB(
            math.clamp(tonumber(aiSpec.colorRGB[1]) or 255, 0, 255),
            math.clamp(tonumber(aiSpec.colorRGB[2]) or 105, 0, 255),
            math.clamp(tonumber(aiSpec.colorRGB[3]) or 35, 0, 255)
        )
    end
    local category = ({Beam="beam",Crater="impact",Fireball="flame",Shockwave="impact",["Flame Rain"]="flame",Aura="aura"})[kind]
    local chosenAsset
    for _, asset in ipairs(textureAssets) do
        if asset.category == category then chosenAsset = asset break end
    end
    local textureId = chosenAsset and chosenAsset.id
    local isFlipbook = chosenAsset and chosenAsset.flipbookGrid == "Grid4x4"
    local origin = root.Position + root.CFrame.LookVector*15 + Vector3.new(0,2,0)
    local forward = root.CFrame.LookVector
    info.Text = kind .. " preview created in front of your character."

    if kind == "Beam" then
        local p0 = part(folder,"BeamStart",Vector3.new(.2,.2,.2),CFrame.new(origin),color,Enum.Material.Neon,1)
        local p1 = part(folder,"BeamEnd",Vector3.new(.2,.2,.2),CFrame.new(origin+forward*34),color,Enum.Material.Neon,1)
        local a0,a1=make("Attachment",{},p0),make("Attachment",{},p1)
        local beam=make("Beam",{Attachment0=a0,Attachment1=a1,FaceCamera=true,LightEmission=1,
            Width0=3.5,Width1=.25,CurveSize0=2,CurveSize1=-2,
            Color=ColorSequence.new(color,Color3.new(1,1,1)),
            Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.05),NumberSequenceKeypoint.new(1,.25)}),
            Segments=24},folder)
        local glow=part(folder,"BeamCore",Vector3.new(.7,.7,34),CFrame.lookAt(origin+forward*17,origin+forward*34),Color3.new(1,1,1),Enum.Material.Neon,.12)
        tween(glow,1.2,{Transparency=1,Size=Vector3.new(.05,.05,34)})
        Debris:AddItem(folder,5)
    elseif kind == "Crater" then
        local ground=Vector3.new(origin.X,root.Position.Y-2.6,origin.Z)
        for i=1,18 do
            local angle=(math.pi*2)*(i/18)
            local radius=8+math.random()*2
            local rock=part(folder,"CraterRimRock",Vector3.new(math.random(2,4),math.random(2,4),math.random(2,4)),
                CFrame.new(ground+Vector3.new(math.cos(angle)*radius,1,math.sin(angle)*radius))*CFrame.Angles(math.rad(math.random(-25,25)),angle,math.rad(math.random(-25,25))),
                Color3.fromRGB(65,57,53),Enum.Material.Slate,0)
            tween(rock,.55,{Position=rock.Position+Vector3.new(0,math.random(2,5),0),Transparency=.15})
        end
        local ring=part(folder,"CraterGlowRing",Vector3.new(1,.25,1),CFrame.new(ground+Vector3.new(0,.2,0)),color,Enum.Material.Neon,.12,Enum.PartType.Cylinder)
        ring.CFrame=ring.CFrame*CFrame.Angles(0,0,math.rad(90))
        tween(ring,.7,{Size=Vector3.new(18,.25,18),Transparency=1})
        makeBurst(folder,ground,color,45,textureId,isFlipbook)
    elseif kind == "Fireball" then
        local ball=part(folder,"Fireball",Vector3.new(4,4,4),CFrame.new(origin),color,Enum.Material.Neon,0,Enum.PartType.Ball)
        local light=make("PointLight",{Color=color,Brightness=3,Range=18},ball)
        local att0=make("Attachment",{Position=Vector3.new(0,0,1.5)},ball)
        local att1=make("Attachment",{Position=Vector3.new(0,0,-1.5)},ball)
        make("Trail",{Attachment0=att0,Attachment1=att1,Color=ColorSequence.new(color,Color3.fromRGB(255,220,130)),
            Lifetime=.35,LightEmission=1,MinLength=.1},ball)
        makeBurst(folder,origin,color,22,textureId,isFlipbook)
        tween(ball,1.1,{Position=origin+forward*32,Size=Vector3.new(1,1,1),Transparency=.2})
        task.delay(1.05,function() if ball.Parent then makeBurst(folder,ball.Position,color,55,textureId,isFlipbook); ball:Destroy() end end)
    elseif kind == "Shockwave" then
        local ground=Vector3.new(origin.X,root.Position.Y-2.3,origin.Z)
        for i=1,3 do
            local ring=part(folder,"ShockwaveRing",Vector3.new(1,.22,1),CFrame.new(ground+Vector3.new(0,(i-1)*.12,0))*CFrame.Angles(0,0,math.rad(90)),color,Enum.Material.Neon,.08,Enum.PartType.Cylinder)
            tween(ring,.9,{Size=Vector3.new(30+i*5,.22,30+i*5),Transparency=1})
        end
        makeBurst(folder,ground,color,35,textureId,isFlipbook)
    elseif kind == "Flame Rain" then
        for i=1,9 do
            local offset=Vector3.new(math.random(-12,12),math.random(22,34),math.random(-12,12))
            local meteor=part(folder,"FlameMeteor",Vector3.new(1.8,1.8,1.8),CFrame.new(origin+offset),color,Enum.Material.Neon,0,Enum.PartType.Ball)
            make("PointLight",{Color=color,Brightness=2,Range=10},meteor)
            tween(meteor,.8,{Position=origin+Vector3.new(offset.X,-2,offset.Z),Size=Vector3.new(.3,.3,.3)})
            task.delay(.78,function() if meteor.Parent then makeBurst(folder,meteor.Position,color,24,textureId,isFlipbook); meteor:Destroy() end end)
        end
    elseif kind == "Aura" then
        local base=part(folder,"AuraCore",Vector3.new(2,2,2),CFrame.new(origin),color,Enum.Material.Neon,.35,Enum.PartType.Ball)
        local ring=part(folder,"AuraRing",Vector3.new(1,.18,1),CFrame.new(origin-Vector3.new(0,1.8,0))*CFrame.Angles(0,0,math.rad(90)),color,Enum.Material.Neon,.12,Enum.PartType.Cylinder)
        tween(base,1.4,{Size=Vector3.new(9,9,9),Transparency=1})
        tween(ring,1.4,{Size=Vector3.new(11,.18,11),Transparency=1})
        makeBurst(folder,origin,color,48,textureId,isFlipbook)
    end
end

generate.Activated:Connect(function()
    if busy then return end
    local description=prompt.Text
    if #description:gsub("%s","") < 3 then info.Text="Write a short effect prompt first."; return end
    busy=true
    generate.Text="ASKING GEMINI..."
    info.Text="Sending prompt to the secure AI gateway..."
    local inferred=selectedType
    local aiSpec=nil
    local aiOK, aiResult=pcall(function()
        return generateAI:InvokeServer(description, selectedType)
    end)
    if aiOK and type(aiResult)=="table" and aiResult.ok==true and type(aiResult.spec)=="table" then
        aiSpec=aiResult.spec
        inferred=aiSpec.effectType or selectedType
        info.Text="Gemini AI design received • "..inferred.." • "..tostring(aiResult.model or "Gemini")
    else
        local reason = (type(aiResult)=="table" and aiResult.error) or tostring(aiResult)
        info.Text="AI unavailable: "..tostring(reason).." | Local template fallback."
        warn("[AetherForge] Gemini generation unavailable:", reason)
    end
    preview(inferred,description,aiSpec)
    codeBox.Text=buildModuleSource(inferred,description)
    if aiSpec then
        local rgb=aiSpec.colorRGB or {255,105,35}
        local layers=type(aiSpec.visualLayers)=="table" and table.concat(aiSpec.visualLayers,", ") or "Core, particles"
        codeBox.Text=codeBox.Text.."\n-- Gemini palette RGB: "..table.concat(rgb,", ").."\n-- Gemini scale: "..tostring(aiSpec.scale).." | particles: "..tostring(aiSpec.particleCount).."\n-- Gemini layers: "..layers.."\n-- Design: "..tostring(aiSpec.designNotes or "")
    end
    outputPanel.Visible=true
    generate.Text="GENERATE  •  AI + WORLD PREVIEW"
    busy=false
end)

local ok, result = pcall(function() return fetch:InvokeServer() end)
if ok and type(result)=="table" and result.schema=="aetherforge.roblox.v1" then
    status.Text="GITHUB ONLINE  •  v"..tostring(result.version or "?")
    status.TextColor3=Color3.fromRGB(100,225,165)
    textureAssets = type(result.assets) == "table" and result.assets or {}
    print("[AetherForge] Manifest loaded:",result.version,"texture entries:",#textureAssets)
else
    status.Text="GITHUB OFFLINE"
    status.TextColor3=Color3.fromRGB(255,145,120)
    warn("[AetherForge] Manifest request failed:",result)
end
print("[AetherForge] In-experience generator UI loaded.")
