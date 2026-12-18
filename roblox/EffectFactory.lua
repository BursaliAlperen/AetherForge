-- ReplicatedStorage.AetherForge.Modules.EffectFactory
-- Pure procedural "Anime Stylized" VFX executor. No audio or animation dependencies.
-- Supports procedural RotSpeed, Neon ring counts (1..3), core counts (1..2),
-- ContentProvider:PreloadAsync caching, cyclic 1.2s EMIT VIEW ON mode, and live stats.
-- Zero Emit(0). Pure ASCII Luau.

local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")


local EffectFactory = {}
local activeHandles = {}
local preloadedTextures = {}

local stats = {
	activeEffects = 0,
	activeEmitters = 0,
	lastEmitCount = 0,
}

function EffectFactory.GetStats()
	local liveEffects = 0
	local liveEmitters = 0
	for _, h in ipairs(activeHandles) do
		if h and not h._destroyed then
			liveEffects += 1
			liveEmitters += h._emitterCount or 0
		end
	end
	stats.activeEffects = liveEffects
	stats.activeEmitters = liveEmitters
	return {
		activeEffects = liveEffects,
		activeEmitters = liveEmitters,
		lastEmitCount = stats.lastEmitCount,
	}
end

function EffectFactory.Preload(recipe)
	if type(recipe) ~= "table" or type(recipe.layers) ~= "table" then return end
	local toLoad = {}
	for _, layer in ipairs(recipe.layers) do
		local id = layer.texture
		if type(id) == "string" and id ~= "" and id ~= "rbxassetid://0" and not preloadedTextures[id] then
			preloadedTextures[id] = true
			local img = Instance.new("ImageLabel")
			img.Image = id
			table.insert(toLoad, img)
		end
	end
	if #toLoad > 0 then
		task.spawn(function()
			pcall(function() ContentProvider:PreloadAsync(toLoad) end)
			for _, img in ipairs(toLoad) do
				img:Destroy()
			end
		end)
	end
end

local function resolveColorSequence(recipe, colorMode)
	local p = recipe.primaryColor or Color3.fromRGB(255, 110, 30)
	local s = recipe.secondaryColor or Color3.fromRGB(160, 40, 20)
	local a = recipe.accentColor or Color3.fromRGB(255, 225, 120)
	if colorMode == "DarkSmoke" then
		return ColorSequence.new({
			ColorSequenceKeypoint.new(0, p:Lerp(Color3.fromRGB(78, 72, 86), 0.62)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(52, 48, 60)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(30, 28, 36)),
		})
	elseif colorMode == "AccentToSecondary" then
		return ColorSequence.new({
			ColorSequenceKeypoint.new(0, a),
			ColorSequenceKeypoint.new(0.5, p),
			ColorSequenceKeypoint.new(1, s),
		})
	elseif colorMode == "SecondaryToPrimary" then
		return ColorSequence.new({
			ColorSequenceKeypoint.new(0, s),
			ColorSequenceKeypoint.new(0.5, p),
			ColorSequenceKeypoint.new(1, a),
		})
	end
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, p),
		ColorSequenceKeypoint.new(0.5, a),
		ColorSequenceKeypoint.new(1, s),
	})
end

local function makeAnchor(name, cf, parent)
	local p = Instance.new("Part")
	p.Name = name or "AF_Anchor"
	p.Size = Vector3.new(0.5, 0.5, 0.5)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.CFrame = cf
	p.Parent = parent
	return p
end

local function makeNeonPart(name, shape, color, size, cf, transparency, parent)
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Transparency = transparency
	part.Size = size
	part.CFrame = cf
	part.Parent = parent
	return part
end

function EffectFactory.ClearAll()
	for _, h in ipairs(activeHandles) do
		pcall(function() h:Destroy() end)
	end
	table.clear(activeHandles)
	stats.activeEffects = 0
	stats.activeEmitters = 0
	stats.lastEmitCount = 0
end

function EffectFactory.Play(recipe, opts)
	opts = opts or {}
	if type(recipe) ~= "table" or type(recipe.layers) ~= "table" then return nil end

	EffectFactory.Preload(recipe)

	local parent = opts.Parent or workspace
	local origin = opts.Origin or Vector3.new(0, 3, 0)
	local direction = opts.Direction or Vector3.new(0, 0, -1)
	if direction.Magnitude < 0.001 then direction = Vector3.new(0, 0, -1) else direction = direction.Unit end
	local scale = math.clamp(tonumber(opts.Scale) or 1, 0.35, 4)
	local loopMode = opts.Loop == true
	local cycleInterval = math.clamp(tonumber(opts.CycleInterval) or 1.2, 0.6, 3.5)
	local tempo = math.clamp(tonumber(recipe.tempoMult) or 1.0, 0.5, 2.0)

	local folder = Instance.new("Folder")
	folder.Name = "AF_Effect_" .. tostring(recipe.element or "MAGIC") .. "_" .. tostring(recipe.skillType or "FX")
	folder.Parent = parent

	local lookCF = CFrame.lookAt(origin, origin + direction)
	local rootAnchor = makeAnchor("AF_Root", lookCF, folder)


	local light = Instance.new("PointLight")
	light.Color = recipe.primaryColor or Color3.fromRGB(255, 120, 40)
	light.Brightness = 8.0
	light.Range = 34 * scale
	light.Shadows = false
	light.Parent = rootAnchor

	local coreCF = lookCF * CFrame.new(0, 1.9 * scale, 0)
	local groundY = math.max(0.32, origin.Y - 2.35)
	local ringCF = CFrame.new(origin.X, groundY, origin.Z) * CFrame.Angles(0, 0, math.rad(90))

	local neonEntries = {}
	local stopped = false
	local function pulseAccents()
		if not folder.Parent then return end
		light.Brightness = 8.5
		pcall(function()
			TweenService:Create(light, TweenInfo.new(0.85 * tempo, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Brightness = loopMode and 1.2 or 0,
			}):Play()
		end)
		for _, entry in ipairs(neonEntries) do
			local function fireNeon()
				if stopped or not entry.part or not entry.part.Parent then return end
				entry.part.Size = entry.startSize
				entry.part.Transparency = entry.startTransparency
				pcall(function()
					TweenService:Create(entry.part, TweenInfo.new(entry.duration * tempo, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
						Size = entry.endSize,
						Transparency = 1,
					}):Play()
				end)
			end
			if entry.delay > 0 then task.delay(entry.delay, fireNeon) else fireNeon() end
		end
	end

	local emitterEntries = {}
	local trailEntries = {}
	local beamEntries = {}


	for _, layer in ipairs(recipe.layers) do
		local att = Instance.new("Attachment")
		att.Name = "Att_" .. tostring(layer.name)
		att.Position = (layer.offset or Vector3.new(0, 0, 0)) * scale
		att.Parent = rootAnchor

		if layer.kind == "NeonRing" or layer.kind == "CoreFlash" then
			local isRing = layer.kind == "NeonRing"
			local color = layer.colorMode == "AccentToSecondary" and (recipe.accentColor or recipe.primaryColor)
				or layer.colorMode == "SecondaryToPrimary" and (recipe.secondaryColor or recipe.primaryColor)
				or (recipe.primaryColor or Color3.new(1, 1, 1))
			local startSize = math.max(0.25, (layer.sizeStart or (isRing and 3 or 2.5)) * scale)
			local endSize = math.max(0.25, (layer.sizeEnd or (isRing and 18 or 8)) * scale)
			local partSize = isRing and Vector3.new(0.22 * scale, startSize, startSize) or Vector3.new(startSize, startSize, startSize)
			local endPartSize = isRing and Vector3.new(0.12 * scale, endSize, endSize) or Vector3.new(endSize, endSize, endSize)
			local cf = isRing and ringCF or coreCF
			local neon = makeNeonPart("AF_" .. layer.kind .. "_" .. tostring(layer.name),
				isRing and Enum.PartType.Cylinder or Enum.PartType.Ball, color, partSize, cf, 0.12, folder)
			table.insert(neonEntries, {
				part = neon, startSize = partSize, endSize = endPartSize,
				startTransparency = 0.12, duration = math.max(0.18, layer.duration or layer.lifetimeMax or 0.65),
				delay = math.max(0, layer.delay or 0),
			})
		elseif layer.kind == "Trail" then
			local baseCF = rootAnchor.CFrame * CFrame.new(att.Position)
			local trPart = makeAnchor("Trail_" .. tostring(layer.name), baseCF, folder)
			local halfW = (layer.width0 or 2.4) * 0.5 * scale
			local tA0 = Instance.new("Attachment", trPart)
			tA0.Position = Vector3.new(0, halfW, 0)
			local tA1 = Instance.new("Attachment", trPart)
			tA1.Position = Vector3.new(0, -halfW, 0)

			local tr = Instance.new("Trail")
			tr.Attachment0 = tA0
			tr.Attachment1 = tA1
			tr.Texture = layer.texture or ""
			tr.Color = resolveColorSequence(recipe, layer.colorMode)
			tr.LightEmission = math.clamp(layer.lightEmission or 1.0, 0, 1)
			tr.LightInfluence = math.clamp(layer.lightInfluence or 0, 0, 1)
			tr.Brightness = math.clamp(layer.brightness or 5.0, 0.1, 8.0)
			tr.Lifetime = math.clamp(layer.lifetimeMax or 0.5, 0.22, 1.1)
			tr.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.04),
				NumberSequenceKeypoint.new(0.65, 0.25),
				NumberSequenceKeypoint.new(1, 1.0),
			})
			tr.Parent = trPart

			table.insert(trailEntries, {
				part = trPart,
				trail = tr,
				baseCF = baseCF,
				dist = (layer.beamLength or 16) * 0.72 * scale,
				arcHeight = (layer.arcHeight or 2.0) * scale,
				dur = math.max(0.28, layer.duration or 0.78),
			})
		elseif layer.kind == "Beam" then
			local attEnd = Instance.new("Attachment")
			local isVert = string.find(string.lower(tostring(recipe.skillType)), "rain", 1, true)
				or string.find(string.lower(tostring(recipe.skillType)), "wall", 1, true)
			if isVert then
				attEnd.Position = Vector3.new(0, 0.2, 0)
			else
				attEnd.Position = att.Position + Vector3.new(0, 0, -(layer.beamLength or 16) * scale)
			end
			attEnd.Parent = rootAnchor

			local w0 = (layer.width0 or 3.6) * scale
			local w1 = (layer.width1 or 1.2) * scale

			local beam = Instance.new("Beam")
			beam.Name = "BM_" .. tostring(layer.name)
			beam.Attachment0 = att
			beam.Attachment1 = attEnd
			beam.Texture = layer.texture or ""
			beam.TextureMode = Enum.TextureMode.Stretch
			beam.TextureSpeed = 3.6
			beam.Color = resolveColorSequence(recipe, layer.colorMode)
			beam.LightEmission = math.clamp(layer.lightEmission or 1.0, 0, 1)
			beam.LightInfluence = math.clamp(layer.lightInfluence or 0, 0, 1)
			beam.Brightness = math.clamp(layer.brightness or 5.0, 0.1, 8.0)
			beam.FaceCamera = true
			beam.Width0 = w0
			beam.Width1 = w1
			beam.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.02),
				NumberSequenceKeypoint.new(0.7, 0.14),
				NumberSequenceKeypoint.new(1, 1.0),
			})
			beam.Parent = rootAnchor

			table.insert(beamEntries, {
				beam = beam,
				w0 = w0,
				w1 = w1,
				dur = math.max(0.32, layer.duration or 1.0),
				delay = math.max(0, layer.delay or 0),
			})
		else
			local isSmoke = (layer.colorMode == "DarkSmoke")
			local pe = Instance.new("ParticleEmitter")
			pe.Name = "PE_" .. tostring(layer.name)
			pe.Texture = layer.texture or ""
			pe.Color = resolveColorSequence(recipe, layer.colorMode)
			pe.LightEmission = math.clamp(layer.lightEmission or (isSmoke and 0.35 or 1.0), 0, 1)
			pe.LightInfluence = math.clamp(layer.lightInfluence or 0, 0, 1)
			pe.Brightness = math.clamp(layer.brightness or 5.0, 0.1, 8.0)
			pe.ZOffset = layer.zOffset or 0
			pe.Drag = layer.drag or 1.4
			pe.SpreadAngle = layer.spread or Vector2.new(42, 42)
			pe.RotSpeed = NumberRange.new(layer.rotSpeedMin or -90, layer.rotSpeedMax or 90)
			pe.Acceleration = (layer.acceleration or Vector3.new(0, 0, 0)) * scale
			pe.Lifetime = NumberRange.new(math.max(0.16, layer.lifetimeMin or 0.35), math.max(0.24, layer.lifetimeMax or 0.8))
			pe.Speed = NumberRange.new((layer.speedMin or 6) * scale, (layer.speedMax or 20) * scale)
			pe.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, math.max(0.2, (layer.sizeStart or 3.2) * scale)),
				NumberSequenceKeypoint.new(0.42, math.max(0.3, (layer.sizeMid or 7.0) * scale)),
				NumberSequenceKeypoint.new(1, math.max(0.08, (layer.sizeEnd or 0.3) * scale)),
			})
			pe.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, layer.alphaStart or (isSmoke and 0.38 or 0.0)),
				NumberSequenceKeypoint.new(0.58, layer.alphaMid or (isSmoke and 0.65 or 0.14)),
				NumberSequenceKeypoint.new(1, 1.0),
			})
			pe.Orientation = (layer.orientation == "VelocityParallel") and Enum.ParticleOrientation.VelocityParallel or Enum.ParticleOrientation.FacingCamera
			pe.Rate = 0
			pe.Enabled = false
			pe.Parent = att

			local emitCount = math.max(1, math.floor((layer.emitCount or 12) + 0.5))
			table.insert(emitterEntries, {
				emitter = pe,
				emitCount = emitCount,
				delay = math.max(0, layer.delay or 0),
			})
		end
	end

	local function fireBurstCycle()
		if stopped or not folder.Parent then return 0 end
		pulseAccents()

		for _, trE in ipairs(trailEntries) do
			if trE.part and trE.part.Parent then
				trE.trail.Enabled = false
				trE.part.CFrame = trE.baseCF
				trE.trail.Enabled = true
				pcall(function()
					TweenService:Create(trE.part, TweenInfo.new(trE.dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
						CFrame = trE.baseCF * CFrame.new(0, trE.arcHeight, -trE.dist),
					}):Play()
				end)
			end
		end

		for _, bE in ipairs(beamEntries) do
			local function fireBeam()
				if stopped or not bE.beam or not bE.beam.Parent then return end
				bE.beam.Width0 = bE.w0
				bE.beam.Width1 = bE.w1
				task.delay(bE.dur * 0.42, function()
					if not stopped and bE.beam and bE.beam.Parent then
						pcall(function()
							TweenService:Create(bE.beam, TweenInfo.new(bE.dur * 0.58, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
								Width0 = 0, Width1 = 0,
							}):Play()
						end)
					end
				end)
			end
			if bE.delay > 0 then
				task.delay(bE.delay, fireBeam)
			else
				fireBeam()
			end
		end

		local totalEmit = 0
		for _, entry in ipairs(emitterEntries) do
			local pe = entry.emitter
			local n = math.max(1, entry.emitCount)
			totalEmit += n
			if entry.delay > 0 then
				task.delay(entry.delay, function()
					if not stopped and pe and pe.Parent then
						pe:Emit(n)
					end
				end)
			else
				if pe and pe.Parent then
					pe:Emit(n)
				end
			end
		end

		stats.lastEmitCount = totalEmit
		if type(opts.OnEmit) == "function" then
			pcall(opts.OnEmit, #emitterEntries, totalEmit)
		end
		return totalEmit
	end

	local handle = {
		_emitterCount = #emitterEntries,
		_beamCount = #beamEntries,
		_trailCount = #trailEntries,
		_neonCount = #neonEntries,
		_destroyed = false,
	}

	function handle:GetEmitterCount() return #emitterEntries end
	function handle:GetLastEmitCount() return stats.lastEmitCount end
	function handle:Stop()
		if stopped then return end
		stopped = true
		for _, entry in ipairs(emitterEntries) do
			local pe = entry.emitter
			if pe and pe.Parent then pe.Enabled = false; pe.Rate = 0 end
		end
		if light and light.Parent then
			pcall(function() TweenService:Create(light, TweenInfo.new(0.25), { Brightness = 0 }):Play() end)
		end
	end
	function handle:Destroy()
		self:Stop()
		self._destroyed = true
		if folder and folder.Parent then folder:Destroy() end
	end

	table.insert(activeHandles, handle)
	fireBurstCycle()

	if loopMode then
		task.spawn(function()
			while not stopped and folder and folder.Parent do
				task.wait(cycleInterval)
				if stopped or not folder.Parent then break end
				fireBurstCycle()
			end
		end)
	else
		local ttl = math.max(2.6, tonumber(opts.Lifetime) or 3.6)
		task.delay(ttl, function()
			handle._destroyed = true
		end)
		Debris:AddItem(folder, ttl)
	end

	return handle
end

return EffectFactory