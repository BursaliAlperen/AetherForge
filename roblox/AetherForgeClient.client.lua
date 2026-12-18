-- StarterPlayer.StarterPlayerScripts.AetherForgeClient
-- Ultra-clean, OPEN-CENTER edge dock UI for AETHERFORGE (Anime Stylized, 32 Elements).
-- Features:
--   * Mobile+PC friendly COPY MODULE (1-frame Heartbeat defer + scrollable Selectable/TextEditable
--     ModuleCodeBox with read-only revert guard + CaptureFocus + SelectionStart=1 + CursorPosition=#Text+1).
--   * Compact scrollable 32-element selector inside LeftDock (zero overflow/clutter).
--   * UI-ONLY "CREATING..." animation (progress bar, shimmer, live Turkish steps; ZERO fake 3D burst).
--   * Cloudflare AI-only status pill; local template generation is disabled.
--   * ~1.2s cyclic EMIT VIEW ON mode + compact live PE/Emit counter badge.
-- Pure ASCII Luau. Zero overlap.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local lp = Players.LocalPlayer
local gui = lp:WaitForChild("PlayerGui"):WaitForChild("AetherForgeUI")

local afRoot = ReplicatedStorage:WaitForChild("AetherForge")
local modules = afRoot:WaitForChild("Modules")
local remotes = afRoot:WaitForChild("Remotes")

local ElementConfig = require(modules:WaitForChild("ElementConfig"))
local EffectFactory = require(modules:WaitForChild("EffectFactory"))
local HistoryManager = require(modules:WaitForChild("HistoryManager"))
local TextureLibrary = require(modules:WaitForChild("TextureLibrary"))

local evGenerate = remotes:WaitForChild("GenerateSkill")
local evTest = remotes:WaitForChild("TestSkill")
local evRespawn = remotes:WaitForChild("RespawnNPC")
local evExport = remotes:WaitForChild("ExportModule")
local evWorkerStatus = remotes:WaitForChild("WorkerStatus")

local C_NAVY = Color3.fromRGB(18, 25, 38)
local C_NAVY_MID = Color3.fromRGB(30, 42, 64)
local C_NAVY_SOFT = Color3.fromRGB(46, 60, 88)
local C_BG = Color3.fromRGB(232, 237, 244)
local C_CARD = Color3.fromRGB(248, 250, 253)
local C_TEXT = Color3.fromRGB(20, 28, 42)
local C_MUTED = Color3.fromRGB(88, 102, 124)
local C_LIGHT = Color3.fromRGB(246, 249, 253)
local C_GREEN = Color3.fromRGB(34, 168, 94)
local C_BLUE = Color3.fromRGB(34, 116, 208)
local C_WARN = Color3.fromRGB(218, 134, 30)
local C_RED = Color3.fromRGB(204, 62, 62)
local C_STUD = TextureLibrary.Get("BaseplateStud")

local state = {
	element = "AUTO",
	quality = "Ultra",
	provider = "AUTO",
	emitView = false,
	drawer = nil, -- nil | "CODE" | "HISTORY"
	currentPack = nil,
	selectedSkill = nil,
	activeLoopHandle = nil,
	lastEmit = 0,
	lastPe = 0,
	creating = false,
	workerMode = "AI CONNECTING",
	generationId = 0,
	localReadyRequestId = 0,
	pendingWorkerPacks = {},
	lockedModuleCode = "",
	settingCode = false,
}

local shakeMag = 0
RunService.RenderStepped:Connect(function(dt)
	if shakeMag > 0.01 then
		local cam = workspace.CurrentCamera
		if cam then
			cam.CFrame = cam.CFrame * CFrame.new((math.random() - 0.5) * shakeMag, (math.random() - 0.5) * shakeMag, 0)
		end
		shakeMag = math.max(0, shakeMag - dt * 2.5)
	end
end)

local function make(cls, props, parent)
	local inst = Instance.new(cls)
	for k, v in pairs(props or {}) do inst[k] = v end
	if parent then inst.Parent = parent end
	return inst
end
local function corner(p, r) return make("UICorner", { CornerRadius = UDim.new(0, r or 8) }, p) end
local function stroke(p, col, t)
	return make("UIStroke", { Color = col or C_NAVY, Thickness = t or 1.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, p)
end
local function studBg(p, tr)
	local img = make("ImageLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Image = C_STUD,
		ImageTransparency = tr or 0.92,
		ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(28, 28),
		ZIndex = 0,
	}, p)
	corner(img, 8)
	return img
end
local function btn(text, bg, fg, parent, size, pos)
	local baseBg = bg or C_NAVY_MID
	local b = make("TextButton", {
		Text = text,
		Font = Enum.Font.GothamBlack,
		TextSize = 10,
		TextColor3 = fg or C_LIGHT,
		BackgroundColor3 = baseBg,
		Size = size or UDim2.fromOffset(80, 28),
		Position = pos or UDim2.new(),
		BorderSizePixel = 0,
		AutoButtonColor = false,
	}, parent)
	corner(b, 6)
	stroke(b, C_NAVY, 1.4)
	local bs = make("UIScale", { Scale = 1 }, b)
	b.MouseEnter:Connect(function()
		pcall(function()
			TweenService:Create(bs, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.04 }):Play()
			TweenService:Create(b, TweenInfo.new(0.1), { BackgroundTransparency = 0.14 }):Play()
		end)
	end)
	b.MouseLeave:Connect(function()
		pcall(function()
			TweenService:Create(bs, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.0 }):Play()
			TweenService:Create(b, TweenInfo.new(0.12), { BackgroundTransparency = 0 }):Play()
		end)
	end)
	b.MouseButton1Down:Connect(function()
		pcall(function()
			TweenService:Create(bs, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 0.95 }):Play()
		end)
	end)
	b.MouseButton1Up:Connect(function()
		pcall(function()
			TweenService:Create(bs, TweenInfo.new(0.08, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.02 }):Play()
		end)
	end)
	return b
end

for _, c in ipairs(gui:GetChildren()) do c:Destroy() end

local openChip = btn("AETHERFORGE", C_NAVY, C_LIGHT, gui, UDim2.fromOffset(122, 32), UDim2.new(0, 12, 0, 62))
openChip.Visible = false
openChip.ZIndex = 50

-- Slim LEFT EDGE DOCK (x=10, w=248, h=554) -- center 3D scene stays WIDE OPEN!
local leftDock = make("Frame", {
	Name = "LeftDock",
	Position = UDim2.fromOffset(10, 62),
	Size = UDim2.fromOffset(248, 554),
	BackgroundColor3 = C_CARD,
	BackgroundTransparency = 0.05,
	BorderSizePixel = 0,
}, gui)
corner(leftDock, 10)
stroke(leftDock, C_NAVY, 2)
studBg(leftDock, 0.94)

local leftScale = make("UIScale", { Scale = 1 }, leftDock)

local dockHeader = make("Frame", {
	Size = UDim2.new(1, 0, 0, 42),
	BackgroundColor3 = C_NAVY,
	BorderSizePixel = 0,
}, leftDock)
corner(dockHeader, 8)
studBg(dockHeader, 0.88)

make("TextLabel", {
	Text = "AETHERFORGE",
	Font = Enum.Font.GothamBlack,
	TextSize = 14,
	TextColor3 = C_LIGHT,
	TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.fromOffset(10, 4),
	Size = UDim2.fromOffset(130, 18),
	BackgroundTransparency = 1,
}, dockHeader)

local categoryLabel = make("TextLabel", {
	Text = "AUTO CATEGORY | 32 ELEMENTS",
	Font = Enum.Font.GothamBold,
	TextSize = 9,
	TextColor3 = Color3.fromRGB(168, 188, 220),
	TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.fromOffset(10, 22),
	Size = UDim2.fromOffset(130, 14),
	BackgroundTransparency = 1,
}, dockHeader)

local workerPill = make("TextLabel", {
	Name = "WorkerPill",
	Text = "CONNECT",
	Font = Enum.Font.GothamBlack,
	TextSize = 8,
	TextColor3 = Color3.fromRGB(186, 206, 232),
	BackgroundColor3 = C_NAVY_SOFT,
	Position = UDim2.new(1, -56, 0, 6),
	Size = UDim2.fromOffset(48, 15),
	BorderSizePixel = 0,
}, dockHeader)
corner(workerPill, 4)

local statusLbl = make("TextLabel", {
	Name = "StatusLabel",
	Text = "Ready",
	Font = Enum.Font.GothamBold,
	TextSize = 9,
	TextColor3 = C_GREEN,
	TextXAlignment = Enum.TextXAlignment.Right,
	Position = UDim2.new(1, -112, 0, 22),
	Size = UDim2.fromOffset(104, 15),
	BackgroundTransparency = 1,
}, dockHeader)

local headerAccent = make("Frame", {
	Size = UDim2.new(1, -16, 0, 3),
	Position = UDim2.new(0, 8, 1, -3),
	BackgroundColor3 = ElementConfig.GetElement(state.element).Primary,
	BorderSizePixel = 0,
}, dockHeader)

-- UI-ONLY Animated Forge Progress Bar (hidden until GENERATE/IMPROVE)
local forgeTrack = make("Frame", {
	Name = "ForgeProgressTrack",
	Position = UDim2.fromOffset(10, 46),
	Size = UDim2.new(1, -20, 0, 6),
	BackgroundColor3 = C_BG,
	BorderSizePixel = 0,
	Visible = false,
	ClipsDescendants = true,
}, leftDock)
corner(forgeTrack, 3)

local forgeFill = make("Frame", {
	Name = "ForgeProgressFill",
	Size = UDim2.new(0, 0, 1, 0),
	BackgroundColor3 = C_GREEN,
	BorderSizePixel = 0,
}, forgeTrack)
corner(forgeFill, 3)

local forgeShimmer = make("Frame", {
	Size = UDim2.new(0.28, 0, 1, 0),
	Position = UDim2.new(-0.3, 0, 0, 0),
	BackgroundColor3 = Color3.fromRGB(255, 255, 255),
	BackgroundTransparency = 0.45,
	BorderSizePixel = 0,
}, forgeTrack)

local promptBox = make("TextBox", {
	Name = "PromptBox",
	Text = "Black hole with orbiting energy rings",
	PlaceholderText = "Any VFX idea (100 chars max)...",
	ClearTextOnFocus = false,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
	Font = Enum.Font.GothamBold,
	TextSize = 11,
	TextColor3 = C_TEXT,
	BackgroundColor3 = C_BG,
	Position = UDim2.fromOffset(10, 56),
	Size = UDim2.new(1, -20, 0, 30),
}, leftDock)
corner(promptBox, 6)
stroke(promptBox, C_NAVY_SOFT, 1.4)
make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, promptBox)
promptBox:GetPropertyChangedSignal("Text"):Connect(function()
	if #promptBox.Text > 100 then
		local cursor = promptBox.CursorPosition
		promptBox.Text = promptBox.Text:sub(1, 100)
		promptBox.CursorPosition = math.clamp(cursor, 1, 101)
	end
end)

local modelBtn = btn("MODEL: CLOUDFLARE - AUTO", C_NAVY_MID, C_LIGHT, leftDock, UDim2.new(1, -20, 0, 22), UDim2.fromOffset(10, 92))
modelBtn.TextSize = 9
modelBtn.Name = "ProviderSelector"

local genBtn = btn("GENERATE", C_GREEN, C_LIGHT, leftDock, UDim2.fromOffset(111, 30), UDim2.fromOffset(10, 120))
local impBtn = btn("IMPROVE", C_BLUE, C_LIGHT, leftDock, UDim2.fromOffset(111, 30), UDim2.fromOffset(127, 120))

-- Scrollable compact 32-element selector grid
local elScroll = make("ScrollingFrame", {
	Name = "ElementScroll",
	Position = UDim2.fromOffset(10, 128),
	Size = UDim2.new(1, -20, 0, 92),
	BackgroundColor3 = C_BG,
	BackgroundTransparency = 0.35,
	BorderSizePixel = 0,
	ScrollBarThickness = 5,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, leftDock)
corner(elScroll, 6)
stroke(elScroll, C_NAVY_SOFT, 1.2)
make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 6) }, elScroll)
make("UIGridLayout", {
	CellSize = UDim2.fromOffset(50, 22),
	CellPadding = UDim2.fromOffset(4, 4),
	FillDirectionMaxCells = 4,
	SortOrder = Enum.SortOrder.LayoutOrder,
}, elScroll)

local elButtons = {}
local autoButton = btn("AUTO", C_GREEN, C_LIGHT, elScroll)
autoButton.Name = "El_AUTO"
autoButton.TextSize = 8
autoButton.LayoutOrder = 0
elButtons.AUTO = autoButton
local SHORT_EL = {
	LIGHTNING = "LTNG",
	PHOENIX = "PHNX",
	CRYSTAL = "CRYS",
	GRAVITY = "GRAV",
	SHADOW = "SHDW",
	SPIRIT = "SPRT",
	ARCANE = "ARCN",
	ASTRAL = "ASTR",
	DRAGON = "DRGN",
	NATURE = "NATR",
	POISON = "POIS",
	PLASMA = "PLSM",
	COSMIC = "CSMC",
}
for idx, elName in ipairs(ElementConfig.ElementOrder) do
	local label = SHORT_EL[elName] or elName
	local eb = btn(label, C_NAVY_SOFT, C_LIGHT, elScroll)
	eb.Name = "El_" .. elName
	eb.TextSize = 8
	eb.LayoutOrder = idx
	elButtons[elName] = eb
end

-- Compact Skill List (Z / X / C / V / B / M2)
local skillList = make("Frame", {
	Name = "SkillList",
	Position = UDim2.fromOffset(10, 226),
	Size = UDim2.new(1, -20, 0, 320),
	BackgroundTransparency = 1,
}, leftDock)
make("UIListLayout", { Padding = UDim.new(0, 5) }, skillList)

-- Slim BOTTOM ACTION BAR with large mobile-friendly COPY MODULE target + PE/E badge
local BOT_BASE_W = 816
local bottomBar = make("Frame", {
	Name = "BottomBar",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 124, 1, -12),
	Size = UDim2.fromOffset(BOT_BASE_W, 48),
	BackgroundColor3 = C_NAVY,
	BackgroundTransparency = 0.06,
	BorderSizePixel = 0,
}, gui)
corner(bottomBar, 10)
stroke(bottomBar, C_NAVY, 2)
local botScale = make("UIScale", { Scale = 1 }, bottomBar)

make("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	Padding = UDim.new(0, 6),
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	VerticalAlignment = Enum.VerticalAlignment.Center,
}, bottomBar)

local emitBtn = btn("EMIT: OFF", C_NAVY_SOFT, C_LIGHT, bottomBar, UDim2.fromOffset(82, 34))
local fxBadge = make("TextLabel", {
	Name = "FxStatsBadge",
	Text = "PE:0 | E:0",
	Font = Enum.Font.GothamBlack,
	TextSize = 9,
	TextColor3 = Color3.fromRGB(168, 224, 255),
	BackgroundColor3 = Color3.fromRGB(12, 18, 28),
	Size = UDim2.fromOffset(92, 32),
	BorderSizePixel = 0,
}, bottomBar)
corner(fxBadge, 6)
stroke(fxBadge, C_NAVY_SOFT, 1.2)

local clearFxBtn = btn("CLEAR FX", C_RED, C_LIGHT, bottomBar, UDim2.fromOffset(74, 34))
local respawnBtn = btn("RESPAWN NPC", C_BLUE, C_LIGHT, bottomBar, UDim2.fromOffset(96, 34))
local copyBtn = btn("COPY MODULE", C_GREEN, C_LIGHT, bottomBar, UDim2.fromOffset(164, 36))
local codeTabBtn = btn("CODE", C_NAVY_MID, C_LIGHT, bottomBar, UDim2.fromOffset(60, 34))
local histTabBtn = btn("HISTORY", C_NAVY_MID, C_LIGHT, bottomBar, UDim2.fromOffset(74, 34))
local hideBtn = btn("HIDE", C_NAVY_SOFT, C_LIGHT, bottomBar, UDim2.fromOffset(54, 34))

local function updateFxBadge(peCount, emitCount)
	if peCount ~= nil then state.lastPe = peCount end
	if emitCount ~= nil then state.lastEmit = emitCount end
	fxBadge.Text = string.format("PE:%d | E:%d", state.lastPe, state.lastEmit)
	fxBadge.TextColor3 = (state.lastEmit > 0) and C_GREEN or Color3.fromRGB(168, 224, 255)
end

-- Right-side animated slide-in Drawer (hidden by default so 3D scene stays WIDE OPEN!)
local DRAWER_OPEN_POS = UDim2.new(1, -10, 0, 62)
local DRAWER_CLOSED_POS = UDim2.new(1, 370, 0, 62)

local drawer = make("Frame", {
	Name = "RightDrawer",
	AnchorPoint = Vector2.new(1, 0),
	Position = DRAWER_CLOSED_POS,
	Size = UDim2.fromOffset(350, 444),
	BackgroundColor3 = C_CARD,
	Visible = false,
	ZIndex = 20,
}, gui)
corner(drawer, 10)
stroke(drawer, C_NAVY, 2)
local drawScale = make("UIScale", { Scale = 1 }, drawer)

local drawerTitle = make("TextLabel", {
	Text = "STANDALONE CODE",
	Font = Enum.Font.GothamBlack,
	TextSize = 12,
	TextColor3 = C_LIGHT,
	BackgroundColor3 = C_NAVY,
	Size = UDim2.new(1, 0, 0, 32),
	ZIndex = 21,
}, drawer)
corner(drawerTitle, 8)
local drawerClose = btn("X", C_RED, C_LIGHT, drawer, UDim2.fromOffset(26, 22), UDim2.new(1, -32, 0, 5))
drawerClose.ZIndex = 22

local copyTip = make("TextLabel", {
	Name = "CopyTipLabel",
	Text = "Basili tut > Kopyala veya Ctrl+C",
	Font = Enum.Font.GothamBold,
	TextSize = 9,
	TextColor3 = C_MUTED,
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(10, 33),
	Size = UDim2.new(1, -20, 0, 14),
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 21,
}, drawer)

local codeScroll = make("ScrollingFrame", {
	Name = "CodeScroll",
	Position = UDim2.fromOffset(8, 49),
	Size = UDim2.new(1, -16, 1, -57),
	BackgroundColor3 = Color3.fromRGB(16, 22, 34),
	ScrollBarThickness = 8,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ZIndex = 21,
}, drawer)
corner(codeScroll, 6)

-- Mobile+PC friendly TextBox: MultiLine, ClearTextOnFocus=false, Selectable=true, TextEditable=true with revert guard
local codeBox = make("TextBox", {
	Name = "ModuleCodeBox",
	Text = "",
	MultiLine = true,
	TextEditable = true,
	Selectable = true,
	ClearTextOnFocus = false,
	TextWrapped = false,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	Font = Enum.Font.Code,
	TextSize = 10,
	TextColor3 = Color3.fromRGB(224, 236, 255),
	BackgroundTransparency = 1,
	Size = UDim2.new(1, -14, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	ZIndex = 22,
}, codeScroll)
make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 10) }, codeBox)

codeBox:GetPropertyChangedSignal("Text"):Connect(function()
	if not state.settingCode and codeBox.Text ~= state.lockedModuleCode then
		state.settingCode = true
		codeBox.Text = state.lockedModuleCode
		state.settingCode = false
	end
end)

local function setModuleCodeText(txt)
	state.lockedModuleCode = tostring(txt or "")
	state.settingCode = true
	codeBox.Text = state.lockedModuleCode
	state.settingCode = false
end

local histScroll = make("ScrollingFrame", {
	Position = UDim2.fromOffset(8, 49),
	Size = UDim2.new(1, -16, 1, -57),
	BackgroundColor3 = C_BG,
	ScrollBarThickness = 6,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Visible = false,
	ZIndex = 21,
}, drawer)
corner(histScroll, 6)
make("UIListLayout", { Padding = UDim.new(0, 6) }, histScroll)
make("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, histScroll)

local function updateResponsive()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	local lScale = math.clamp((vp.Y - 90) / 554, 0.52, 1.0)
	leftScale.Scale = lScale
	local availBotW = math.max(320, vp.X - 248 * lScale - 32)
	botScale.Scale = math.clamp(availBotW / BOT_BASE_W, 0.42, 1.0)
	bottomBar.Position = UDim2.new(0.5, math.floor((248 * lScale) * 0.5), 1, -12)
	drawScale.Scale = math.clamp((vp.Y - 130) / 444, 0.55, 1.0)
end
updateResponsive()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateResponsive)
end

local drawerTween = nil
local function setDrawerOpen(kind)
	if drawerTween then drawerTween:Cancel(); drawerTween = nil end
	if kind == nil then
		state.drawer = nil
		drawerTween = TweenService:Create(drawer, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = DRAWER_CLOSED_POS,
		})
		drawerTween.Completed:Connect(function()
			if state.drawer == nil then drawer.Visible = false end
		end)
		drawerTween:Play()
		return
	end
	state.drawer = kind
	drawer.Visible = true
	if kind == "CODE" then
		drawerTitle.Text = "STANDALONE CODE"
		copyTip.Text = "Basili tut > Kopyala veya Ctrl+C"
		codeScroll.Visible = true
		histScroll.Visible = false
	else
		drawerTitle.Text = "GENERATION HISTORY"
		copyTip.Text = "Kayitli skill paketlerini yukle"
		codeScroll.Visible = false
		histScroll.Visible = true
	end
	drawerTween = TweenService:Create(drawer, TweenInfo.new(0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Position = DRAWER_OPEN_POS,
	})
	drawerTween:Play()
end

local function toggleDrawer(kind)
	if state.drawer == kind then setDrawerOpen(nil) else setDrawerOpen(kind) end
end

modelBtn.MouseButton1Click:Connect(function()
	state.provider = state.provider == "AUTO" and "DEEPSEEK" or "AUTO"
	if state.provider == "AUTO" then
		modelBtn.Text = "MODEL: CLOUDFLARE - AUTO"
		modelBtn.BackgroundColor3 = C_NAVY_MID
		statusLbl.Text = "Cloudflare first; DeepSeek fallback if quota is exhausted"
	else
		modelBtn.Text = "MODEL: DEEPSEEK"
		modelBtn.BackgroundColor3 = C_BLUE
		statusLbl.Text = "DeepSeek selected manually"
	end
	statusLbl.TextColor3 = C_MUTED
end)

drawerClose.MouseButton1Click:Connect(function() setDrawerOpen(nil) end)
codeTabBtn.MouseButton1Click:Connect(function() toggleDrawer("CODE") end)
histTabBtn.MouseButton1Click:Connect(function() toggleDrawer("HISTORY") end)

local function updateWorkerPill(mode)
	state.workerMode = mode or "AI OFFLINE"
	if state.workerMode == "CF LIVE" or state.workerMode == "CF LINKED" then
		workerPill.Text = state.workerMode
		workerPill.BackgroundColor3 = C_GREEN
		workerPill.TextColor3 = C_LIGHT
	elseif state.workerMode == "DEEPSEEK LIVE" or state.workerMode == "DEEPSEEK READY" then
		workerPill.Text = state.workerMode == "DEEPSEEK LIVE" and "DS LIVE" or "DS READY"
		workerPill.BackgroundColor3 = C_BLUE
		workerPill.TextColor3 = C_LIGHT
	elseif state.workerMode == "AI CONNECTING" then
		workerPill.Text = "CONNECT"
		workerPill.BackgroundColor3 = C_WARN
		workerPill.TextColor3 = C_LIGHT
	elseif state.workerMode == "AI QUOTA" then
		workerPill.Text = "AI QUOTA"
		workerPill.BackgroundColor3 = C_WARN
		workerPill.TextColor3 = C_LIGHT
	elseif state.workerMode == "API KEY NEEDED" then
		workerPill.Text = "SET API KEY"
		workerPill.BackgroundColor3 = C_WARN
		workerPill.TextColor3 = C_LIGHT
	else
		workerPill.Text = "AI OFF"
		workerPill.BackgroundColor3 = C_RED
		workerPill.TextColor3 = C_LIGHT
	end
end

local function updateAccent()
	local el = ElementConfig.GetElement(state.element)
	headerAccent.BackgroundColor3 = el.Primary
	forgeFill.BackgroundColor3 = el.Primary
	for name, eb in pairs(elButtons) do
		eb.BackgroundColor3 = (name == state.element) and el.Primary or C_NAVY_SOFT
		eb.TextColor3 = (name == state.element) and C_NAVY or C_LIGHT
	end
end

local function computeStageOrigin()
	local char = lp.Character
	local pHrp = char and char:FindFirstChild("HumanoidRootPart")
	local dummy = workspace:FindFirstChild("Dummy R15")
	local dHrp = dummy and dummy:FindFirstChild("HumanoidRootPart")
	if pHrp and dHrp then
		local mid = (pHrp.Position + dHrp.Position) * 0.5
		local dir = (dHrp.Position - pHrp.Position)
		dir = Vector3.new(dir.X, 0, dir.Z)
		if dir.Magnitude < 0.01 then dir = pHrp.CFrame.LookVector end
		return Vector3.new(mid.X, math.max(pHrp.Position.Y, dHrp.Position.Y), mid.Z), dir.Unit
	elseif pHrp then
		return pHrp.Position + pHrp.CFrame.LookVector * 8, pHrp.CFrame.LookVector
	elseif dHrp then
		return dHrp.Position, Vector3.new(0, 0, -1)
	end
	return Vector3.new(0, 3, 0), Vector3.new(0, 0, -1)
end

local function startEmitLoop(skill)
	if state.activeLoopHandle then
		state.activeLoopHandle:Destroy()
		state.activeLoopHandle = nil
	end
	if not skill then return end
	local origin, dir = computeStageOrigin()
	state.activeLoopHandle = EffectFactory.Play(skill.Recipe, {
		Parent = workspace,
		Origin = origin,
		Direction = dir,
		Loop = true,
		CycleInterval = 1.2,
		Scale = 1.0,
		PlaySound = false,
		OnEmit = function(peCount, emitCount)
			updateFxBadge(peCount, emitCount)
		end,
	})
end

local function testSkill3D(skill)
	if not skill then return end
	state.selectedSkill = skill
	local big = (skill.Type == "FLAME_RAIN") or (skill.Type == "BEAM_SLASH") or (skill.Type == "SUMMON_WALL")
	shakeMag = big and 0.45 or 0.18

	local peCount = 0
	local emitCount = 0
	if skill.Recipe and skill.Recipe.layers then
		for _, l in ipairs(skill.Recipe.layers) do
			if l.kind == "Emitter" then
				peCount += 1
				emitCount += math.max(1, math.floor((l.emitCount or 12) + 0.5))
			end
		end
	end
	updateFxBadge(peCount, emitCount)

	evTest:FireServer({
		element = skill.Element,
		slot = skill.Slot,
		skillType = skill.Type,
		quality = skill.Quality,
		damage = skill.Damage,
		prompt = promptBox.Text,
	})

	if state.emitView then
		startEmitLoop(skill)
	end

	statusLbl.Text = "Cast " .. skill.Slot
	statusLbl.TextColor3 = C_GREEN
end

local function renderPack(pack)
	state.currentPack = pack
	categoryLabel.Text = "CATEGORY: " .. string.upper(tostring(pack.category or pack.element or "AUTO"))
	state.element = pack.element
	state.quality = pack.quality
	updateAccent()

	for _, c in ipairs(skillList:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end

	local el = ElementConfig.GetElement(pack.element)
	for _, sk in ipairs(pack.skills) do
		local row = make("Frame", {
			Name = "Skill_" .. sk.Slot,
			Size = UDim2.new(1, 0, 0, 47),
			BackgroundColor3 = C_BG,
		}, skillList)
		corner(row, 7)
		stroke(row, C_NAVY, 1.4)

		local bar = make("Frame", {
			Size = UDim2.new(0, 5, 1, -8),
			Position = UDim2.fromOffset(4, 4),
			BackgroundColor3 = el.Primary,
			BorderSizePixel = 0,
		}, row)
		corner(bar, 3)

		make("TextLabel", {
			Text = "[" .. sk.Slot .. "] " .. sk.Name,
			Font = Enum.Font.GothamBlack,
			TextSize = 11,
			TextColor3 = C_TEXT,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Position = UDim2.fromOffset(13, 6),
			Size = UDim2.new(1, -88, 0, 18),
			BackgroundTransparency = 1,
		}, row)

		make("TextLabel", {
			Text = string.format("%d Lyr | DMG %d", sk.LayerCount, sk.Damage),
			Font = Enum.Font.GothamBold,
			TextSize = 9,
			TextColor3 = C_MUTED,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(13, 25),
			Size = UDim2.new(1, -88, 0, 14),
			BackgroundTransparency = 1,
		}, row)

		local tb = btn("TEST 3D", C_GREEN, C_LIGHT, row, UDim2.fromOffset(68, 30), UDim2.new(1, -74, 0.5, -15))
		tb.MouseButton1Click:Connect(function() testSkill3D(sk) end)
	end

	state.selectedSkill = pack.skills[1]
	setModuleCodeText(pack.moduleCode or "")
	if state.emitView and state.selectedSkill then
		startEmitLoop(state.selectedSkill)
	end
end

local function renderHistory()
	for _, c in ipairs(histScroll:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
	for _, rec in ipairs(HistoryManager.List()) do
		local row = make("Frame", { Size = UDim2.new(1, -4, 0, 44), BackgroundColor3 = C_CARD, ZIndex = 22 }, histScroll)
		corner(row, 6)
		stroke(row, C_NAVY_SOFT, 1)
		make("TextLabel", {
			Text = string.format("[%s] %s | %s", rec.timestamp, rec.element, rec.prompt),
			Font = Enum.Font.GothamBold,
			TextSize = 10,
			TextColor3 = C_TEXT,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Position = UDim2.fromOffset(8, 0),
			Size = UDim2.new(1, -72, 1, 0),
			BackgroundTransparency = 1,
			ZIndex = 23,
		}, row)
		local lb = btn("LOAD", C_GREEN, C_LIGHT, row, UDim2.fromOffset(56, 26), UDim2.new(1, -62, 0.5, -13))
		lb.ZIndex = 23
		lb.MouseButton1Click:Connect(function()
			renderPack(rec)
			setDrawerOpen(nil)
		end)
	end
end

local function selectAllModuleCode()
	setDrawerOpen("CODE")
	RunService.Heartbeat:Wait()
	local txt = codeBox.Text
	if #txt > 0 then
		codeBox:CaptureFocus()
		codeBox.SelectionStart = 1
		codeBox.CursorPosition = #txt + 1
	end
end

local function triggerCopyModule()
	local txt = codeBox.Text
	local copied = false
	if typeof(setclipboard) == "function" then
		local ok = pcall(setclipboard, txt)
		if ok then copied = true end
	end
	if not copied then
		local ssOk, ss = pcall(function() return game:GetService("StudioService") end)
		if ssOk and ss and typeof(ss.CopyToClipboard) == "function" then
			local cOk = pcall(function() ss:CopyToClipboard(txt) end)
			if cOk then copied = true end
		end
	end
	if copied then
		copyBtn.Text = "Kopyalandi!"
		copyBtn.BackgroundColor3 = C_GREEN
	else
		evExport:FireServer({ element = state.element, code = txt })
		selectAllModuleCode()
		copyTip.Text = "Secildi: Basili tut > Kopyala veya Ctrl+C"
		copyBtn.Text = "Secildi - Ctrl+C"
		copyBtn.BackgroundColor3 = C_WARN
		statusLbl.Text = "Secildi!"
		statusLbl.TextColor3 = C_WARN
	end
	task.delay(2.6, function()
		if copyBtn and copyBtn.Parent then
			copyBtn.Text = "COPY MODULE"
			copyBtn.BackgroundColor3 = C_GREEN
		end
	end)
end

-- UI-ONLY Animated Forge Sequence (ZERO fake 3D simulation burst!)
local function runAnimatedGenerate(mode)
	if state.creating then return end
	local p = promptBox.Text
	if #p < 2 then return end
	state.creating = true
	state.generationId += 1
	local requestId = state.generationId
	state.localReadyRequestId = 0
	state.pendingWorkerPacks[requestId] = nil

	forgeTrack.Visible = true
	forgeFill.Size = UDim2.new(0, 0, 1, 0)
	forgeShimmer.Position = UDim2.new(-0.3, 0, 0, 0)
	genBtn.Text = "CREATING..."
	genBtn.BackgroundColor3 = C_WARN

	local requestedElement = state.element or "AUTO"
	evGenerate:FireServer({ element = requestedElement, prompt = p:sub(1, 100), quality = state.quality, provider = state.provider, mode = mode, requestId = requestId })

	task.spawn(function()
		local steps = {
			{ pct = 0.28, msg = "Prompt analiz ediliyor...", wait = 0.2 },
			{ pct = 0.62, msg = "Anime katmanlar kuruluyor...", wait = 0.22 },
			{ pct = 0.90, msg = "Emit ve dokular ayarlaniyor...", wait = 0.2 },
		}
		for _, st in ipairs(steps) do
			statusLbl.Text = st.msg
			statusLbl.TextColor3 = C_WARN
			pcall(function()
				TweenService:Create(forgeFill, TweenInfo.new(st.wait, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Size = UDim2.new(st.pct, 0, 1, 0),
				}):Play()
				forgeShimmer.Position = UDim2.new(-0.3, 0, 0, 0)
				TweenService:Create(forgeShimmer, TweenInfo.new(st.wait, Enum.EasingStyle.Linear), {
					Position = UDim2.new(1.1, 0, 0, 0),
				}):Play()
			end)
			task.wait(st.wait)
		end

		state.localReadyRequestId = requestId
		local pack = state.pendingWorkerPacks[requestId]
		if pack == false then
			state.creating = false
			genBtn.Text = "GENERATE"
			genBtn.BackgroundColor3 = C_GREEN
			statusLbl.Text = "AI OFFLINE - check Worker connection"
			statusLbl.TextColor3 = C_RED
		elseif pack then
			HistoryManager.Add(pack)
			renderPack(pack)
			renderHistory()
			statusLbl.Text = info.mode == "DEEPSEEK LIVE" and "DeepSeek VFX generated" or "Cloudflare VFX generated"
			statusLbl.TextColor3 = C_GREEN
			genBtn.Text = "GENERATE"
			genBtn.BackgroundColor3 = C_GREEN
			state.creating = false
			pcall(function()
				TweenService:Create(forgeFill, TweenInfo.new(0.14), { Size = UDim2.new(1, 0, 1, 0) }):Play()
			end)
		else
			statusLbl.Text = "Waiting for external AI..."
			statusLbl.TextColor3 = C_WARN
			genBtn.Text = "WAITING..."
			task.delay(35, function()
				if state.creating and state.generationId == requestId then
					state.creating = false
					genBtn.Text = "GENERATE"
					genBtn.BackgroundColor3 = C_GREEN
					statusLbl.Text = "AI OFFLINE - check Worker connection"
					statusLbl.TextColor3 = C_RED
				end
			end)
		end

		task.delay(0.45, function()
			if not state.creating and forgeTrack and forgeTrack.Parent then
				forgeTrack.Visible = false
			end
		end)
	end)
end

evWorkerStatus.OnClientEvent:Connect(function(info)
	if type(info) ~= "table" then return end
	if info.kind == "worker" and info.mode then
		updateWorkerPill(info.mode)
		local requestId = tonumber(info.requestId)
		if requestId and requestId == state.generationId then
			if (info.mode == "CF LIVE" or info.mode == "DEEPSEEK LIVE") and type(info.data) == "table" then
				state.pendingWorkerPacks[requestId] = info.data
				if state.localReadyRequestId == requestId then
					HistoryManager.Add(info.data)
					renderPack(info.data)
					renderHistory()
					statusLbl.Text = "External AI Ready"
					statusLbl.TextColor3 = C_GREEN
					genBtn.Text = "GENERATE"
					genBtn.BackgroundColor3 = C_GREEN
					state.creating = false
				elseif state.creating then
					statusLbl.Text = "External AI response received..."
				end
			elseif info.mode == "AI OFFLINE" or info.mode == "AI QUOTA" or info.mode == "API KEY NEEDED" then
				state.pendingWorkerPacks[requestId] = false
				state.creating = false
				genBtn.Text = "GENERATE"
				genBtn.BackgroundColor3 = C_GREEN
				if state.workerMode == "AI QUOTA" then
					statusLbl.Text = "Cloudflare quota exhausted; DeepSeek fallback unavailable"
					statusLbl.TextColor3 = C_WARN
				elseif state.workerMode == "API KEY NEEDED" then
					statusLbl.Text = "Add BANSOS_API_KEY to Cloudflare Worker Secrets"
					statusLbl.TextColor3 = C_WARN
				else
					statusLbl.Text = "AI OFFLINE - check Worker connection"
					statusLbl.TextColor3 = C_RED
				end
			end
		end
	elseif info.kind == "export" and info.ok then
		copyBtn.Text = "Exported!"
		copyBtn.BackgroundColor3 = C_GREEN
		statusLbl.Text = "Export OK"
		statusLbl.TextColor3 = C_GREEN
	end
end)

genBtn.MouseButton1Click:Connect(function() runAnimatedGenerate("generate") end)
impBtn.MouseButton1Click:Connect(function() runAnimatedGenerate("improve") end)

for name, eb in pairs(elButtons) do
	eb.MouseButton1Click:Connect(function()
		state.element = name
		updateAccent()
		statusLbl.Text = name == "AUTO" and "AI category auto-detect" or ("Element hint: " .. name)
		statusLbl.TextColor3 = C_MUTED
	end)
end

emitBtn.MouseButton1Click:Connect(function()
	state.emitView = not state.emitView
	emitBtn.Text = state.emitView and "EMIT: ON" or "EMIT: OFF"
	emitBtn.BackgroundColor3 = state.emitView and C_GREEN or C_NAVY_SOFT
	if state.activeLoopHandle then
		state.activeLoopHandle:Destroy()
		state.activeLoopHandle = nil
	end
	if state.emitView and state.selectedSkill then
		startEmitLoop(state.selectedSkill)
		statusLbl.Text = "Loop 1.2s"
		statusLbl.TextColor3 = C_GREEN
	else
		local st = EffectFactory.GetStats()
		updateFxBadge(st.activeEmitters, 0)
		statusLbl.Text = "Loop Off"
		statusLbl.TextColor3 = C_LIGHT
	end
end)

clearFxBtn.MouseButton1Click:Connect(function()
	EffectFactory.ClearAll()
	if state.activeLoopHandle then state.activeLoopHandle:Destroy(); state.activeLoopHandle = nil end
	state.emitView = false
	emitBtn.Text = "EMIT: OFF"
	emitBtn.BackgroundColor3 = C_NAVY_SOFT
	updateFxBadge(0, 0)
	statusLbl.Text = "Cleared"
end)

respawnBtn.MouseButton1Click:Connect(function()
	evRespawn:FireServer()
	statusLbl.Text = "Respawned"
	statusLbl.TextColor3 = C_GREEN
end)

copyBtn.MouseButton1Click:Connect(triggerCopyModule)

hideBtn.MouseButton1Click:Connect(function()
	leftDock.Visible = false
	bottomBar.Visible = false
	setDrawerOpen(nil)
	openChip.Visible = true
end)
openChip.MouseButton1Click:Connect(function()
	leftDock.Visible = true
	bottomBar.Visible = true
	openChip.Visible = false
end)

UserInputService.InputBegan:Connect(function(inp, proc)
	if proc or UserInputService:GetFocusedTextBox() or not state.currentPack then return end
	local map = { [Enum.KeyCode.Z] = "Z", [Enum.KeyCode.X] = "X", [Enum.KeyCode.C] = "C", [Enum.KeyCode.V] = "V", [Enum.KeyCode.B] = "B" }
	local slot = map[inp.KeyCode]
	if slot then
		for _, sk in ipairs(state.currentPack.skills) do
			if sk.Slot == slot then testSkill3D(sk) break end
		end
	end
end)

updateWorkerPill("AI CONNECTING")
statusLbl.Text = "Waiting for external AI..."
statusLbl.TextColor3 = C_WARN
renderHistory()
print("[AetherForgeClient] Cloudflare AI-only VFX Lab ready. Prompt limit=100.")