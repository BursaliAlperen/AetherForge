-- ReplicatedStorage.AetherForge.Modules.LayerRecipes
-- Seeded procedural fallback synthesizer. No fixed VFX presets or copied layer stacks.
-- The Cloudflare Workers AI result is the primary generator; this module is the offline fallback.
-- Pure ASCII Luau.

local ElementConfig = require(script.Parent.ElementConfig)
local TextureLibrary = require(script.Parent.TextureLibrary)

local LayerRecipes = {}
LayerRecipes.STYLE = "Anime Stylized"

local KIND_POOL = { "Emitter", "Beam", "Trail", "NeonRing", "CoreFlash" }
local COLOR_MODES = { "PrimaryToAccent", "AccentToSecondary", "SecondaryToPrimary" }
local PARTICLE_TEXTURES = { "Impact", "Spark", "Inferno", "Smoke" }

local function hashString(text)
	local h = 2166136261
	for i = 1, #text do
		h = bit32.bxor(h, string.byte(text, i))
		h = (h * 16777619) % 4294967296
	end
	return h
end

local function random01(seed, salt)
	local x = (seed + salt * 2654435761) % 4294967296
	x = bit32.bxor(x, bit32.rshift(x, 16))
	x = (x * 2246822519) % 4294967296
	x = bit32.bxor(x, bit32.rshift(x, 13))
	x = (x * 3266489917) % 4294967296
	x = bit32.bxor(x, bit32.rshift(x, 16))
	return (x % 100000) / 100000
end

local function range(seed, salt, minimum, maximum)
	return minimum + random01(seed, salt) * (maximum - minimum)
end

local function hasAny(text, words)
	for _, word in ipairs(words) do
		if string.find(text, word, 1, true) then return true end
	end
	return false
end

local function parsePrompt(text)
	local low = string.lower(text)
	local scale = hasAny(low, { "massive", "huge", "giant", "colossal", "devasa" }) and 1.42
		or hasAny(low, { "large", "big", "buyuk" }) and 1.18
		or hasAny(low, { "small", "tiny", "mini", "kucuk" }) and 0.72 or 1
	local fast = hasAny(low, { "fast", "quick", "instant", "swift", "hizli" })
	local slow = hasAny(low, { "slow", "heavy", "linger", "yavas" })
	return {
		scale = scale,
		tempo = fast and 0.68 or (slow and 1.42 or 1),
		speed = fast and 1.38 or (slow and 0.72 or 1),
		rain = hasAny(low, { "rain", "meteor", "skyfall", "falling", "yagmur" }),
		slash = hasAny(low, { "slash", "beam", "wave", "cut", "cleave", "kesik" }),
		vortex = hasAny(low, { "vortex", "spiral", "tornado", "pull", "swirl", "girdap" }),
		aura = hasAny(low, { "aura", "orbit", "halo", "cloak", "ring" }),
		field = hasAny(low, { "field", "domain", "circle", "zone", "alan" }),
		burst = hasAny(low, { "explosion", "burst", "shatter", "nova", "blast", "patlama" }),
		smoke = hasAny(low, { "smoke", "ash", "fog", "duman", "mist" }),
		chain = hasAny(low, { "chain", "lightning", "arc", "bolt", "spark", "zincir" }),
	}
end

local function elementMotion(element)
	if element == "FIRE" or element == "MAGMA" or element == "PHOENIX" or element == "DRAGON" then
		return Vector3.new(0, 9, 0), 1.18, 1.0
	elseif element == "ICE" or element == "FROST" or element == "CRYSTAL" then
		return Vector3.new(0, -1.5, 0), 0.82, 0.88
	elseif element == "LIGHTNING" or element == "STORM" or element == "PLASMA" then
		return Vector3.new(0, 3, 0), 1.42, 1.12
	elseif element == "WATER" or element == "SOUND" or element == "WIND" then
		return Vector3.new(0, 1.5, 0), 1.05, 1.22
	elseif element == "EARTH" or element == "METAL" or element == "SAND" then
		return Vector3.new(0, -9, 0), 0.92, 1.12
	elseif element == "VOID" or element == "GRAVITY" or element == "SPACE" or element == "COSMIC" then
		return Vector3.new(0, -4, 0), 1.16, 1.34
	elseif element == "NATURE" or element == "POISON" or element == "BLOOD" then
		return Vector3.new(0, 5, 0), 0.96, 1.06
	end
	return Vector3.new(0, 2, 0), 1, 1
end

local function chooseKind(seed, index, prompt)
	local value = random01(seed, index * 17)
	if prompt.slash and value < 0.42 then return (index % 2 == 0) and "Beam" or "Trail" end
	if prompt.vortex and value < 0.38 then return "NeonRing" end
	if prompt.aura and value < 0.34 then return "CoreFlash" end
	if prompt.rain and value < 0.38 then return (index % 2 == 0) and "Trail" or "Emitter" end
	if value < 0.43 then return "Emitter" end
	return KIND_POOL[math.floor(random01(seed, index * 29) * #KIND_POOL) + 1]
end

local function chooseTexture(element, kind, seed, index)
	if kind == "Beam" then return (index % 2 == 0) and "Beam" or "BeamAlt" end
	if kind == "Trail" then return (index % 2 == 0) and "BeamAlt" or "Spark" end
	if kind == "NeonRing" or kind == "CoreFlash" then return "Impact" end
	if element == "FIRE" or element == "MAGMA" or element == "PHOENIX" or element == "DRAGON" then
		return (index % 3 == 0) and "Inferno" or "Spark"
	elseif element == "ICE" or element == "FROST" or element == "CRYSTAL" then
		return (index % 2 == 0) and "BeamAlt" or "Impact"
	elseif element == "WATER" or element == "NATURE" or element == "POISON" then
		return (index % 2 == 0) and "Smoke" or "Spark"
	elseif element == "VOID" or element == "SHADOW" or element == "CURSE" or element == "COSMIC" then
		return (index % 2 == 0) and "BeamAlt" or "Smoke"
	end
	return PARTICLE_TEXTURES[math.floor(random01(seed, index * 41) * #PARTICLE_TEXTURES) + 1]
end

local function makeLayer(element, skillType, promptText, prompt, quality, skillSeed, index)
	local seed = (skillSeed + index * 104729) % 4294967296
	local kind = chooseKind(seed, index, prompt)
	local textureRole = chooseTexture(element, kind, seed, index)
	local baseMotion, speedFactor, spreadFactor = elementMotion(element)
	local qualityScale = quality == "High" and 0.88 or (quality == "Extreme" and 1.34 or 1)
	local sizeScale = prompt.scale * qualityScale
	local phase = random01(seed, 3) * math.pi * 2
	local radius = range(seed, 4, 0.15, 3.6) * prompt.scale
	local y = prompt.rain and range(seed, 5, 7, 15) or range(seed, 5, -1.2, 5.5)
	local speed = (kind == "NeonRing" or kind == "CoreFlash") and 0 or range(seed, 6, 2, 34) * speedFactor * prompt.speed
	local startSize = range(seed, 7, 0.65, 7.8) * sizeScale
	local endSize = range(seed, 8, 0.05, 2.4) * sizeScale
	local life = range(seed, 9, 0.22, 1.25) * prompt.tempo
	local emitCount = math.max(1, math.floor(range(seed, 10, 5, prompt.burst and 42 or 28) * qualityScale + 0.5))
	local roleNames = { "Silhouette", "EnergyContour", "MotionTrace", "CoreAccent", "ParticleEcho", "SpatialRipple", "FragmentPass", "ResidualGlow", "PressureWave", "FinalDetail" }
	local role = roleNames[((index + (skillSeed % #roleNames) - 1) % #roleNames) + 1]
	local acceleration = baseMotion + Vector3.new(math.cos(phase) * range(seed, 11, -5, 5), math.sin(phase) * range(seed, 12, -4, 7), 0)
	if prompt.vortex then acceleration += Vector3.new(-math.cos(phase) * 8, -math.sin(phase) * 5, 0) end
	if prompt.rain then acceleration += Vector3.new(0, -range(seed, 13, 18, 55), 0) end
	local delay = (index - 1) * range(seed, 14, 0.012, 0.052) * prompt.tempo
	local duration = math.max(0.22, life * range(seed, 15, 1.05, 1.85))
	local lightEmission = range(seed, 16, 0.68, 1)
	local brightness = range(seed, 17, 3.2, 8)

	return {
		name = element .. "_" .. skillType .. "_" .. role .. "_" .. index,
		kind = kind,
		textureRole = textureRole,
		texture = TextureLibrary.Get(textureRole),
		offset = Vector3.new(math.cos(phase) * radius, y + math.sin(phase) * radius * 0.3, range(seed, 18, -1.5, 1.5)),
		colorMode = COLOR_MODES[math.floor(random01(seed, 19) * #COLOR_MODES) + 1],
		emitCount = math.clamp(emitCount, 1, 64),
		rate = 0,
		lifetimeMin = math.max(0.12, life * 0.72),
		lifetimeMax = math.max(0.18, life * 1.28),
		speedMin = math.max(0, speed * 0.55),
		speedMax = math.max(0, speed * 1.45),
		sizeStart = math.max(0.08, startSize),
		sizeMid = math.max(0.1, startSize * range(seed, 20, 0.42, 1.35)),
		sizeEnd = math.max(0.04, endSize),
		spread = Vector2.new(range(seed, 21, 18, 92) * spreadFactor, range(seed, 22, 16, 88) * spreadFactor),
		drag = range(seed, 23, 0.6, prompt.vortex and 3.4 or 2.4),
		rotSpeedMin = range(seed, 24, -260, -24),
		rotSpeedMax = range(seed, 25, 24, 320),
		brightness = brightness,
		lightEmission = lightEmission,
		lightInfluence = range(seed, 26, 0, 0.22),
		zOffset = range(seed, 27, -4, 6),
		delay = delay,
		duration = duration,
		orientation = (random01(seed, 28) > 0.52) and "VelocityParallel" or "FacingCamera",
		width0 = math.max(0.2, startSize * range(seed, 29, 0.28, 0.9)),
		width1 = math.max(0.05, endSize * range(seed, 30, 0.12, 0.55)),
		beamLength = range(seed, 31, 8, 34) * prompt.scale,
		acceleration = acceleration,
		arcHeight = range(seed, 32, -3, 8) * prompt.scale,
		alphaStart = range(seed, 33, 0, 0.18),
		alphaMid = range(seed, 34, 0.08, 0.38),
	}
end

function LayerRecipes.Build(skillType, elementName, _styleIgnored, qualityName, promptText)
	local element, resolvedElement = ElementConfig.GetElement(elementName)
	local quality = qualityName or "Ultra"
	local promptTextSafe = tostring(promptText or "")
	local prompt = parsePrompt(promptTextSafe)
	local skillTypeSafe = string.upper(tostring(skillType or "ORIGINAL_FORM"))
	local seed = hashString(promptTextSafe .. "|" .. resolvedElement .. "|" .. skillTypeSafe .. "|" .. quality)
	local layers = {}
	local usedKinds = {}
	local kindCounts = {}
	local reservedSlots = {}
	for index = 1, 10 do
		layers[index] = makeLayer(resolvedElement, skillTypeSafe, promptTextSafe, prompt, quality, seed, index)
		usedKinds[layers[index].kind] = true
		kindCounts[layers[index].kind] = (kindCounts[layers[index].kind] or 0) + 1
	end
	-- Every fallback skill exposes all five supported visual primitives, but their
	-- positions are hash-selected so the ten-layer stack is not a fixed template.
	for requiredIndex, requiredKind in ipairs(KIND_POOL) do
		if not usedKinds[requiredKind] then
			local slot = ((seed + requiredIndex * 137) % 10) + 1
			local attempts = 0
			while attempts < 10 and (reservedSlots[slot] or (kindCounts[layers[slot].kind] or 0) <= 1) do
				slot = (slot % 10) + 1
				attempts += 1
			end
			if attempts < 10 then
				reservedSlots[slot] = true
				local layer = layers[slot]
				kindCounts[layer.kind] -= 1
				kindCounts[requiredKind] = 1
				usedKinds[requiredKind] = true
				layer.kind = requiredKind
			layer.textureRole = chooseTexture(resolvedElement, requiredKind, seed, slot)
			layer.texture = TextureLibrary.Get(layer.textureRole)
			if requiredKind == "NeonRing" or requiredKind == "CoreFlash" then
				layer.speedMin = 0
				layer.speedMax = 0
			elseif requiredKind == "Beam" or requiredKind == "Trail" then
				layer.speedMin = math.max(layer.speedMin, 4)
				layer.speedMax = math.max(layer.speedMax, 12)
				end
			end
		end
	end
	local neonCount = 0
	local coreCount = 0
	for _, layer in ipairs(layers) do
		if layer.kind == "NeonRing" then neonCount += 1 end
		if layer.kind == "CoreFlash" then coreCount += 1 end
	end
	local baseMotion = elementMotion(resolvedElement)
	return {
		element = resolvedElement,
		style = LayerRecipes.STYLE,
		quality = quality,
		skillType = skillTypeSafe,
		prompt = promptTextSafe,
		primaryColor = element.Primary,
		secondaryColor = element.Secondary,
		accentColor = element.Accent,
		neonRingCount = neonCount,
		coreCount = coreCount,
		tempoMult = prompt.tempo,
		layers = layers,
		layerCount = #layers,
	}
end

return LayerRecipes