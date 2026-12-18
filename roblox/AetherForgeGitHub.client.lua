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
if not fetch then warn("[AetherForge] FetchManifest missing."); return end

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
local function makeBurst(parent, at, color, amount)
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
    emitter:Emit(amount or 30)
    Debris:AddItem(anchor, 3)
end

local function preview(kind, textPrompt)
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then info.Text="Character not ready. Spawn first."; return end
    local folder = newPreview()
    local color = COLORS[kind] or COLORS.Fireball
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
        makeBurst(folder,ground,color,45)
    elseif kind == "Fireball" then
        local ball=part(folder,"Fireball",Vector3.new(4,4,4),CFrame.new(origin),color,Enum.Material.Neon,0,Enum.PartType.Ball)
        local light=make("PointLight",{Color=color,Brightness=3,Range=18},ball)
        local att0=make("Attachment",{Position=Vector3.new(0,0,1.5)},ball)
        local att1=make("Attachment",{Position=Vector3.new(0,0,-1.5)},ball)
        make("Trail",{Attachment0=att0,Attachment1=att1,Color=ColorSequence.new(color,Color3.fromRGB(255,220,130)),
            Lifetime=.35,LightEmission=1,MinLength=.1},ball)
        makeBurst(folder,origin,color,22)
        tween(ball,1.1,{Position=origin+forward*32,Size=Vector3.new(1,1,1),Transparency=.2})
        task.delay(1.05,function() if ball.Parent then makeBurst(folder,ball.Position,color,55); ball:Destroy() end end)
    elseif kind == "Shockwave" then
        local ground=Vector3.new(origin.X,root.Position.Y-2.3,origin.Z)
        for i=1,3 do
            local ring=part(folder,"ShockwaveRing",Vector3.new(1,.22,1),CFrame.new(ground+Vector3.new(0,(i-1)*.12,0))*CFrame.Angles(0,0,math.rad(90)),color,Enum.Material.Neon,.08,Enum.PartType.Cylinder)
            tween(ring,.9,{Size=Vector3.new(30+i*5,.22,30+i*5),Transparency=1})
        end
        makeBurst(folder,ground,color,35)
    elseif kind == "Flame Rain" then
        for i=1,9 do
            local offset=Vector3.new(math.random(-12,12),math.random(22,34),math.random(-12,12))
            local meteor=part(folder,"FlameMeteor",Vector3.new(1.8,1.8,1.8),CFrame.new(origin+offset),color,Enum.Material.Neon,0,Enum.PartType.Ball)
            make("PointLight",{Color=color,Brightness=2,Range=10},meteor)
            tween(meteor,.8,{Position=origin+Vector3.new(offset.X,-2,offset.Z),Size=Vector3.new(.3,.3,.3)})
            task.delay(.78,function() if meteor.Parent then makeBurst(folder,meteor.Position,color,24); meteor:Destroy() end end)
        end
    elseif kind == "Aura" then
        local base=part(folder,"AuraCore",Vector3.new(2,2,2),CFrame.new(origin),color,Enum.Material.Neon,.35,Enum.PartType.Ball)
        local ring=part(folder,"AuraRing",Vector3.new(1,.18,1),CFrame.new(origin-Vector3.new(0,1.8,0))*CFrame.Angles(0,0,math.rad(90)),color,Enum.Material.Neon,.12,Enum.PartType.Cylinder)
        tween(base,1.4,{Size=Vector3.new(9,9,9),Transparency=1})
        tween(ring,1.4,{Size=Vector3.new(11,.18,11),Transparency=1})
        makeBurst(folder,origin,color,48)
    end
end

generate.Activated:Connect(function()
    if busy then return end
    local description=prompt.Text
    if #description:gsub("%s","") < 3 then info.Text="Write a short effect prompt first."; return end
    busy=true
    generate.Text="BUILDING PREVIEW..."
    local lower=string.lower(description)
    local inferred=selectedType
    if string.find(lower,"shockwave") then inferred="Shockwave"
    elseif string.find(lower,"crater") then inferred="Crater"
    elseif string.find(lower,"beam") or string.find(lower,"laser") then inferred="Beam"
    elseif string.find(lower,"rain") or string.find(lower,"meteor") then inferred="Flame Rain"
    elseif string.find(lower,"aura") then inferred="Aura"
    elseif string.find(lower,"fireball") or string.find(lower,"projectile") then inferred="Fireball" end
    preview(inferred,description)
    generate.Text="GENERATE  •  PREVIEW IN WORLD"
    busy=false
end)

local ok, result = pcall(function() return fetch:InvokeServer() end)
if ok and type(result)=="table" and result.schema=="aetherforge.roblox.v1" then
    status.Text="GITHUB ONLINE  •  v"..tostring(result.version or "?")
    status.TextColor3=Color3.fromRGB(100,225,165)
    print("[AetherForge] Manifest loaded:",result.version)
else
    status.Text="GITHUB OFFLINE"
    status.TextColor3=Color3.fromRGB(255,145,120)
    warn("[AetherForge] Manifest request failed:",result)
end
print("[AetherForge] In-experience generator UI loaded.")
