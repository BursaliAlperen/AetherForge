-- ServerScriptService.AetherForgeServer
-- Server-authoritative RemoteEvent validation, cooldowns, spam protection,
-- race-condition-safe respawnable Workspace["Dummy R15"] (EnemyRigTemplate, 2.5s auto-respawn + manual RespawnNPC),
-- safe ExportModule handler (ReplicatedStorage.AetherForge_Exports with pcall guard),
-- and configurable Cloudflare Worker HttpService:RequestAsync hook (NO fake URLs/secrets).
-- Pure ASCII Luau.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local afRoot = ReplicatedStorage:WaitForChild("AetherForge")
local remotes = afRoot:WaitForChild("Remotes")
local modules = afRoot:WaitForChild("Modules")

local ElementConfig = require(modules:WaitForChild("ElementConfig"))
local LayerRecipes = require(modules:WaitForChild("LayerRecipes"))
local EffectFactory = require(modules:WaitForChild("EffectFactory"))
local TextureLibrary = require(modules:WaitForChild("TextureLibrary"))
local SkillGenerator = require(modules:WaitForChild("SkillGenerator"))
local CloudflareSkillBridge = require(script.Parent:WaitForChild("CloudflareSkillBridge"))

local evGenerate = remotes:WaitForChild("GenerateSkill")
local evCast = remotes:WaitForChild("CastSkill")
local evTest = remotes:WaitForChild("TestSkill")
local evRespawn = remotes:WaitForChild("RespawnNPC")
local evExport = remotes:WaitForChild("ExportModule")
local evWorkerStatus = remotes:WaitForChild("WorkerStatus")

local RESPAWN_DELAY = 2.5
local GEN_COOLDOWN = 5.0
local CAST_COOLDOWN = 0.25
local EXPORT_COOLDOWN = 1.0

local cooldowns = {}
local workerPacks = {}
local latestGenerationIds = {}
local respawnToken = 0
local lastSpawnCF = CFrame.new(0, 4.09, -14)
local diedConn = nil
local workerMode = "AI CONNECTING"

local verifiedTexSet = {}
for _, id in pairs(TextureLibrary.Verified) do
	verifiedTexSet[id] = true
end

local WORKER_BASE_URL = "https://aetherforge-ai.oraa.workers.dev"

local workerBridge = CloudflareSkillBridge.new({
	Endpoint = WORKER_BASE_URL .. "/generate-skill",
	TextureLibrary = TextureLibrary,
	Fallback = function(_payload, reason)
		return nil, reason
	end,
	Cooldown = GEN_COOLDOWN,
	Timeout = 25,
})

local function checkWorkerHealth()
	if not workerBridge then
		workerMode = "AI OFFLINE"
		for _, player in ipairs(Players:GetPlayers()) do
			evWorkerStatus:FireClient(player, { kind = "worker", mode = workerMode })
		end
		return false
	end
	local ok, response = pcall(function()
		return HttpService:RequestAsync({
			Url = WORKER_BASE_URL .. "/health",
			Method = "GET",
			Headers = { ["Accept"] = "application/json" },
			Timeout = 8,
		})
	end)
	if ok and response and response.Success then
		local decodedOk, health = pcall(function() return HttpService:JSONDecode(response.Body) end)
		if decodedOk and type(health) == "table" and health.cloudflareReady == true then
			workerMode = "CF LINKED"
		elseif decodedOk and type(health) == "table" and health.deepseekReady == true then
			workerMode = "DEEPSEEK READY"
		else
			workerMode = "API KEY NEEDED"
		end
	else
		workerMode = "AI OFFLINE"
	end
	for _, player in ipairs(Players:GetPlayers()) do
		evWorkerStatus:FireClient(player, { kind = "worker", mode = workerMode })
	end
	return workerMode == "CF LINKED" or workerMode == "DEEPSEEK READY"
end

local function colorFromHex(value, fallback)
	if type(value) ~= "string" then return fallback end
	local r, g, b = value:match("^#(%x%x)(%x%x)(%x%x)$")
	if not r then return fallback end
	return Color3.fromRGB(tonumber(r, 16), tonumber(g, 16), tonumber(b, 16))
end

local WORKER_KIND_MAP = {
	ParticleEmitter = "Emitter",
	Beam = "Beam",
	Trail = "Trail",
	NeonRing = "NeonRing",
	CoreFlash = "CoreFlash",
}

local function workerSpecToPack(data, promptText)
	if type(data) ~= "table" or type(data.skills) ~= "table" or #data.skills ~= 6 then
		return nil
	end
	local elData, resolvedEl = ElementConfig.GetElement(data.element)
	local qualityName = tostring(data.quality or "Ultra")
	local pack = {
		prompt = tostring(promptText or ""),
		element = data.element or resolvedEl,
		category = tostring(data.category or "Original VFX"),
		style = "Anime Stylized",
		quality = qualityName,
		skills = {},
		textureCount = TextureLibrary.CountVerified(),
		primaryColor = elData.Primary,
		accentColor = elData.Accent,
	}

	for skillIndex, workerSkill in ipairs(data.skills) do
		local recipeLayers = {}
		for layerIndex, layer in ipairs(workerSkill.layers or {}) do
			local textureId = TextureLibrary.Verified[layer.textureKey]
			if not textureId or textureId ~= layer.textureId then
				return nil
			end
			local life = math.clamp(tonumber(layer.lifetime) or 0.5, 0.05, 10)
			local startSize = math.clamp(tonumber(layer.sizeStart) or 1, 0, 50)
			local endSize = math.clamp(tonumber(layer.sizeEnd) or 0.1, 0, 50)
			local speed = math.clamp(tonumber(layer.speed) or 0, 0, 100)
			local phase = (layerIndex * 2.399) + (skillIndex * 1.137)
			local radius = (layerIndex % 4) * 0.62 + (skillIndex % 3) * 0.28
			table.insert(recipeLayers, {
				name = tostring(layer.name or ("Layer" .. layerIndex)),
				kind = WORKER_KIND_MAP[layer.kind] or "Emitter",
				textureRole = layer.textureKey,
				texture = textureId,
				offset = Vector3.new(math.clamp(tonumber(layer.offsetX) or math.cos(phase) * radius, -30, 30), math.clamp(tonumber(layer.offsetY) or ((layerIndex % 5) - 2) * 0.72, -30, 30), math.clamp(tonumber(layer.offsetZ) or (tonumber(layer.zOffset) or 0) * 0.12, -30, 30)),
				colorMode = "PrimaryToAccent",
				emitCount = math.clamp(math.floor((tonumber(layer.emitCount) or 1) + 0.5), 1, 60),
				rate = math.clamp(math.floor(tonumber(layer.rate) or 0), 0, 1000),
				lightInfluence = math.clamp(tonumber(layer.lightInfluence) or 0, 0, 1),
				lifetimeMin = math.max(0.05, life * 0.82),
				lifetimeMax = math.max(0.05, life * 1.18),
				speedMin = math.max(0, speed * 0.78),
				speedMax = math.max(0, speed * 1.22),
				sizeStart = math.max(0.05, startSize),
				sizeMid = math.max(0.05, (startSize + endSize) * 0.5),
				sizeEnd = math.max(0.1, endSize),
				spread = Vector2.new(math.clamp(tonumber(layer.spreadX) or 42, 0, 180), math.clamp(tonumber(layer.spreadY) or 42, 0, 180)),
				rotSpeedMin = math.clamp((tonumber(layer.rotation) or -90) - 90, -360, 360),
				rotSpeedMax = math.clamp((tonumber(layer.rotation) or 90) + 90, -360, 360),
				acceleration = Vector3.new(math.cos(phase) * 3.2, math.sin(phase) * 4.5, 0),
				orientation = (layerIndex % 3 == 0) and "VelocityParallel" or "FacingCamera",
				drag = math.clamp(tonumber(layer.drag) or 1.4, 0, 20),
				brightness = math.clamp(tonumber(layer.brightness) or 5, 0.1, 8),
				lightEmission = math.clamp(tonumber(layer.lightEmission) or 0.8, 0, 1),
				lightInfluence = math.clamp(tonumber(layer.lightInfluence) or 0.2, 0, 1),
				zOffset = math.clamp(tonumber(layer.zOffset) or 0, -10, 10),
				delay = math.clamp(tonumber(layer.delay) or ((layerIndex - 1) * 0.024), 0, 8),
				duration = life,
				width0 = math.clamp(tonumber(layer.width0) or startSize * 0.6, 0.05, 30),
				width1 = math.clamp(tonumber(layer.width1) or endSize * 0.28, 0.01, 20),
				beamLength = math.clamp(tonumber(layer.beamLength) or math.max(4, speed * 1.1), 0, 80),
				arcHeight = math.clamp(tonumber(layer.arcHeight) or 2, -30, 30),
			})
		end

		local primary = colorFromHex(workerSkill.primaryColor, elData.Primary)
		local secondary = colorFromHex(workerSkill.secondaryColor, elData.Accent)
		local skillType = string.upper(tostring(workerSkill.effectType or "PROJECTILE"))
		local recipe = {
			element = data.element or resolvedEl,
			category = tostring(data.category or "Original VFX"),
			style = "Anime Stylized",
			quality = qualityName,
			skillType = skillType,
			primaryColor = primary,
			secondaryColor = secondary,
			accentColor = secondary,
			layers = recipeLayers,
			layerCount = #recipeLayers,
		}
		table.insert(pack.skills, {
			Slot = tostring(workerSkill.slot),
			Name = tostring(workerSkill.name),
			Type = skillType,
			Damage = math.clamp(tonumber(workerSkill.damage) or 20, 1, 80),
			Cooldown = math.clamp(tonumber(workerSkill.cooldown) or 5, 0.25, 120),
			Element = data.element or resolvedEl,
			Category = tostring(data.category or "Original VFX"),
			Style = "Anime Stylized",
			Quality = qualityName,
			Recipe = recipe,
			LayerCount = #recipeLayers,
		})
	end

	if #pack.skills ~= 6 then return nil end
	pack.moduleCode = SkillGenerator.BuildModuleCode(pack)
	return pack
end

local function callWorkerGenerate(player, payload)
	local elementName = tostring(payload.element or "AUTO")
	local qualityName = tostring(payload.quality or "Ultra")
	local promptText = tostring(payload.prompt or ""):sub(1, 100)
	if not workerBridge then
		workerMode = "AI OFFLINE"
		return nil, "AI OFFLINE"
	end

	local ok, result, source = pcall(function()
		return workerBridge:Generate(player, {
			element = elementName,
			quality = qualityName,
			prompt = promptText,
			provider = payload.provider == "DEEPSEEK" and "DEEPSEEK" or "AUTO",
			mode = payload.mode,
		})
	end)
	if ok and result then
		if source == "cloudflare" or source == "deepseek" then
			local converted = workerSpecToPack(result, promptText)
			if converted then
				workerMode = source == "cloudflare" and "CF LIVE" or "DEEPSEEK LIVE"
				return converted, workerMode
			end
		elseif source == "local" then
			workerMode = "AI OFFLINE"
			return nil, "AI OFFLINE"
		end
	end

	local reason = string.lower(tostring(source or ""))
	if string.find(reason, "bansos_api_key secret is not configured", 1, true) or string.find(reason, "fallback key is not configured", 1, true) then
		workerMode = "API KEY NEEDED"
		return nil, workerMode
	end
	if string.find(reason, "quota", 1, true) or string.find(reason, "rate limit", 1, true) then
		workerMode = "AI QUOTA"
		return nil, workerMode
	end
	workerMode = "AI OFFLINE"
	return nil, "AI OFFLINE"
end

local function getTemplate()
	local backups = ServerStorage:FindFirstChild("AetherForge_Backups")
	if backups then
		return backups:FindFirstChild("EnemyRigTemplate")
	end
	return nil
end

local function getDummy()
	local d = workspace:FindFirstChild("Dummy R15")
	if d and d:IsA("Model") then
		local hum = d:FindFirstChildOfClass("Humanoid")
		local hrp = d:FindFirstChild("HumanoidRootPart")
		if hum and hrp then
			if not hum:FindFirstChildOfClass("Animator") then
				Instance.new("Animator", hum)
			end
			return d, hum, hrp
		end
	end
	return nil, nil, nil
end

local function computeFacingCF(player)
	if player and player.Character then
		local pHrp = player.Character:FindFirstChild("HumanoidRootPart")
		if pHrp then
			local pPos = pHrp.Position
			local fwd = Vector3.new(pHrp.CFrame.LookVector.X, 0, pHrp.CFrame.LookVector.Z)
			if fwd.Magnitude < 0.01 then fwd = Vector3.new(0, 0, -1) else fwd = fwd.Unit end
			local tPos = Vector3.new(pPos.X + fwd.X * 14, math.max(3, pPos.Y), pPos.Z + fwd.Z * 14)
			return CFrame.lookAt(tPos, Vector3.new(pPos.X, tPos.Y, pPos.Z))
		end
	end
	return lastSpawnCF
end

local respawnDummyNow

local function hookDummyDied(hum)
	if diedConn then
		diedConn:Disconnect()
		diedConn = nil
	end
	diedConn = hum.Died:Connect(function()
		respawnToken += 1
		local myToken = respawnToken
		task.delay(RESPAWN_DELAY, function()
			if myToken ~= respawnToken then return end
			local firstPlayer = Players:GetPlayers()[1]
			respawnDummyNow(firstPlayer)
		end)
	end)
end

respawnDummyNow = function(player)
	respawnToken += 1
	local tmpl = getTemplate()
	local targetCF = computeFacingCF(player)
	lastSpawnCF = targetCF

	local oldDummy = workspace:FindFirstChild("Dummy R15")
	if tmpl then
		if oldDummy then oldDummy:Destroy() end
		local fresh = tmpl:Clone()
		fresh.Name = "Dummy R15"
		local hum = fresh:FindFirstChildOfClass("Humanoid")
		local hrp = fresh:FindFirstChild("HumanoidRootPart")
		if hum then
			hum.MaxHealth = math.max(hum.MaxHealth, 100)
			hum.Health = hum.MaxHealth
			if not hum:FindFirstChildOfClass("Animator") then
				Instance.new("Animator", hum)
			end
			hookDummyDied(hum)
		end
		if hrp then hrp.Anchored = true end
		fresh:PivotTo(targetCF)
		fresh.Parent = workspace
		print("[AetherForgeServer] Enemy NPC respawned from EnemyRigTemplate.")
	elseif oldDummy then
		local hum = oldDummy:FindFirstChildOfClass("Humanoid")
		local hrp = oldDummy:FindFirstChild("HumanoidRootPart")
		if hum then
			hum.Health = hum.MaxHealth
			hookDummyDied(hum)
		end
		if hrp then hrp.Anchored = true end
		oldDummy:PivotTo(targetCF)
	end
end

local function positionDummyOpposite(player)
	local dummy, hum, dHrp = getDummy()
	if not dummy or not dHrp or not hum then
		respawnDummyNow(player)
		return
	end
	local targetCF = computeFacingCF(player)
	lastSpawnCF = targetCF
	dHrp.Anchored = true
	dummy:PivotTo(targetCF)
	hum.MaxHealth = math.max(hum.MaxHealth, 100)
	if hum.Health <= 0 then hum.Health = hum.MaxHealth end
	hookDummyDied(hum)
end

local function spawnDamageBillboard(targetPart, amount, elementColor)
	if not targetPart or not targetPart.Parent then return end
	local bb = Instance.new("BillboardGui")
	bb.Name = "AF_DamageTag"
	bb.Size = UDim2.fromOffset(110, 44)
	bb.StudsOffset = Vector3.new((math.random() - 0.5) * 1.6, 3.2, 0)
	bb.AlwaysOnTop = true
	bb.Adornee = targetPart
	bb.Parent = targetPart

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Text = "-" .. tostring(math.floor(amount))
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextScaled = true
	lbl.TextColor3 = elementColor or Color3.fromRGB(255, 220, 90)
	lbl.TextStrokeColor3 = Color3.fromRGB(16, 22, 34)
	lbl.TextStrokeTransparency = 0.1
	lbl.Parent = bb

	pcall(function()
		TweenService:Create(bb, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			StudsOffset = bb.StudsOffset + Vector3.new(0, 2.4, 0),
		}):Play()
		TweenService:Create(lbl, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			TextTransparency = 1,
			TextStrokeTransparency = 1,
		}):Play()
	end)
	Debris:AddItem(bb, 0.85)
end

local function hitReactDummy(damage, elementColor)
	local dummy, hum, dHrp = getDummy()
	if not dummy or not hum or not dHrp or hum.Health <= 0 then return end

	local dmg = math.clamp(tonumber(damage) or 20, 1, 80)
	hum:TakeDamage(dmg)
	spawnDamageBillboard(dHrp, dmg, elementColor)

	local oldHl = dummy:FindFirstChild("AF_HitHighlight")
	if oldHl then oldHl:Destroy() end
	local hl = Instance.new("Highlight")
	hl.Name = "AF_HitHighlight"
	hl.FillColor = elementColor or Color3.fromRGB(255, 160, 60)
	hl.FillTransparency = 0.45
	hl.OutlineColor = Color3.fromRGB(255, 255, 255)
	hl.OutlineTransparency = 0.15
	hl.Adornee = dummy
	hl.Parent = dummy
	Debris:AddItem(hl, 0.24)

	local baseCF = dHrp.CFrame
	dHrp.CFrame = baseCF * CFrame.Angles(math.rad(-12), 0, 0)
	task.delay(0.14, function()
		if dHrp and dHrp.Parent then dHrp.CFrame = baseCF end
	end)
end

local function checkRate(userId, field, cd)
	cooldowns[userId] = cooldowns[userId] or { lastGen = 0, lastCast = 0, lastRespawn = 0, lastExport = 0 }
	local now = os.clock()
	if now - cooldowns[userId][field] < cd then return false end
	cooldowns[userId][field] = now
	return true
end

local function executeServerSkill(player, payload)
	if type(payload) ~= "table" then return end
	if not checkRate(player.UserId, "lastCast", CAST_COOLDOWN) then return end

	local char = player.Character
	local pHrp = char and char:FindFirstChild("HumanoidRootPart")
	if not pHrp then return end

	local elData, resolvedEl = ElementConfig.GetElement(payload.element)
	local skillType = tostring(payload.skillType or "PROJECTILE")
	local styleName = "Anime Stylized"
	local qualityName = tostring(payload.quality or "High")
	local promptText = tostring(payload.prompt or "")
	local damage = math.clamp(tonumber(payload.damage) or 20, 1, 80)

	local dummy, _, dHrp = getDummy()
	local origin = pHrp.Position + pHrp.CFrame.LookVector * 3.5
	local dir = pHrp.CFrame.LookVector
	if dHrp then
		local toDummy = dHrp.Position - pHrp.Position
		if toDummy.Magnitude > 0.5 then dir = toDummy.Unit end
		local stUp = string.upper(skillType)
		if stUp == "FLAME_RAIN" or stUp == "GROUND_FIELD" or stUp == "VORTEX_PULL" then
			origin = dHrp.Position
		elseif stUp == "DOME_BARRIER" then
			origin = pHrp.Position
		else
			origin = pHrp.Position + dir * 2.5
		end
	end

	local recipe = nil
	local cachedSkill = nil
	local cachedPack = workerPacks[player.UserId]
	if cachedPack and (cachedPack.element == resolvedEl or cachedPack.element == payload.element) and type(payload.slot) == "string" then
		for _, candidate in ipairs(cachedPack.skills or {}) do
			if candidate.Slot == payload.slot then
				cachedSkill = candidate
				break
			end
		end
	end
	if cachedSkill and cachedSkill.Recipe then
		recipe = cachedSkill.Recipe
		skillType = cachedSkill.Type
		damage = math.clamp(tonumber(cachedSkill.Damage) or damage, 1, 80)
	else
		recipe = LayerRecipes.Build(skillType, resolvedEl, styleName, qualityName, promptText)
	end
	EffectFactory.Play(recipe, {
		Parent = workspace,
		Origin = origin,
		Direction = dir,
		Scale = 1.0,
		Loop = false,
		Lifetime = 3.2,
	})

	if dummy and dHrp then
		task.delay(0.18, function()
			hitReactDummy(damage, elData.Primary)
		end)
	end
end

local function isPureAscii(str)
	for i = 1, #str do
		local b = string.byte(str, i)
		if b > 126 or (b < 32 and b ~= 9 and b ~= 10 and b ~= 13) then
			return false
		end
	end
	return true
end

evGenerate.OnServerEvent:Connect(function(player, payload)
	if type(payload) ~= "table" then return end
	workerPacks[player.UserId] = nil
	if not checkRate(player.UserId, "lastGen", GEN_COOLDOWN) then return end
	positionDummyOpposite(player)

	local requestId = math.floor(tonumber(payload.requestId) or 0)
	latestGenerationIds[player.UserId] = requestId
	task.spawn(function()
		local pack, mode = callWorkerGenerate(player, payload)
		if latestGenerationIds[player.UserId] ~= requestId then return end
		if pack then
			workerPacks[player.UserId] = pack
		end
		if player and player.Parent then
			evWorkerStatus:FireClient(player, {
				kind = "worker",
				mode = mode or workerMode,
				data = pack,
				requestId = requestId,
			})
		end
	end)
end)

evExport.OnServerEvent:Connect(function(player, payload)
	if type(payload) ~= "table" then return end
	if not checkRate(player.UserId, "lastExport", EXPORT_COOLDOWN) then return end
	local code = payload.code
	if type(code) ~= "string" or #code == 0 or #code > 120000 or not isPureAscii(code) then
		evWorkerStatus:FireClient(player, { kind = "export", ok = false, reason = "invalid_code" })
		return
	end

	local _, elName = ElementConfig.GetElement(payload.element)
	local exportsFolder = ReplicatedStorage:FindFirstChild("AetherForge_Exports")
	if not exportsFolder then
		exportsFolder = Instance.new("Folder")
		exportsFolder.Name = "AetherForge_Exports"
		exportsFolder.Parent = ReplicatedStorage
	end

	local ms = Instance.new("ModuleScript")
	ms.Name = string.format("AF_Export_%s_%d", elName, math.floor(os.time()))
	local wroteOk = pcall(function()
		ms.Source = code
	end)
	if wroteOk then
		ms.Parent = exportsFolder
		evWorkerStatus:FireClient(player, { kind = "export", ok = true, path = ms:GetFullName() })
	else
		ms:Destroy()
		evWorkerStatus:FireClient(player, { kind = "export", ok = false, reason = "source_restricted" })
	end
end)

evCast.OnServerEvent:Connect(executeServerSkill)
evTest.OnServerEvent:Connect(executeServerSkill)

evRespawn.OnServerEvent:Connect(function(player)
	if not checkRate(player.UserId, "lastRespawn", 0.5) then return end
	respawnDummyNow(player)
end)

local function onCharacterAdded(player)
	task.wait(0.35)
	if player and player.Parent then positionDummyOpposite(player) end
end

local function onPlayerAdded(player)
	player.CharacterAdded:Connect(function() onCharacterAdded(player) end)
	if player.Character then task.spawn(onCharacterAdded, player) end
	task.delay(0.6, function()
		if player and player.Parent then
			evWorkerStatus:FireClient(player, { kind = "worker", mode = workerMode })
		end
	end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in ipairs(Players:GetPlayers()) do onPlayerAdded(p) end
Players.PlayerRemoving:Connect(function(p)
	cooldowns[p.UserId] = nil
	workerPacks[p.UserId] = nil
	latestGenerationIds[p.UserId] = nil
	if workerBridge then workerBridge:ForgetPlayer(p) end
end)

local _, initHum = getDummy()
if initHum then hookDummyDied(initHum) end

task.spawn(checkWorkerHealth)
print("[AetherForgeServer] Ready. WorkerMode=" .. workerMode .. " auto-respawn=" .. tostring(RESPAWN_DELAY) .. "s.")