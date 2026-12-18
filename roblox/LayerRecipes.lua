-- ReplicatedStorage.AetherForge.Modules.LayerRecipes
-- PURE PROCEDURAL prompt-driven "Anime Stylized" VFX synthesizer.
-- Parses natural-language prompt modifiers (scale, tempo, archetype, multi-hit)
-- to dynamically compute layer counts, physics, RotSpeed, SpreadAngle, Drag,
-- Acceleration, Brightness, Size/Transparency curves, Neon geometry, Beam/Trail
-- counts, and timing delays. Zero static template presets. Pure ASCII Luau.

local ElementConfig = require(script.Parent.ElementConfig)
local TextureLibrary = require(script.Parent.TextureLibrary)

local LayerRecipes = {}

LayerRecipes.STYLE = "Anime Stylized"

local function promptHash(str)
	local h = 0
	for i = 1, #str do
		h = (h * 31 + string.byte(str, i)) % 997
	end
	return h
end

local function hasAny(lowP, words)
	for _, w in ipairs(words) do
		if lowP:find(w, 1, true) then return true end
	end
	return false
end

local function parseModifiers(lowP)
	local scaleMult = 1.0
	if hasAny(lowP, { "massive", "huge", "giant", "mega", "colossal", "dev" }) then
		scaleMult = 1.38
	elseif hasAny(lowP, { "big", "large", "buyuk" }) then
		scaleMult = 1.18
	elseif hasAny(lowP, { "tiny", "small", "mini", "kucuk" }) then
		scaleMult = 0.68
	end

	local isFast = hasAny(lowP, { "fast", "quick", "instant", "swift", "blitz", "hizli" })
	local isSlow = hasAny(lowP, { "slow", "heavy", "linger", "yavas" })
	local tempoMult = isFast and 0.62 or (isSlow and 1.55 or 1.0)
	local speedMult = isFast and 1.48 or (isSlow and 0.68 or 1.0)

	local hits = 1
	if hasAny(lowP, { "triple", "three", "multi", "barrage", "uclu" }) then
		hits = 3
	elseif hasAny(lowP, { "double", "twin", "dual", "cift" }) then
		hits = 2
	end

	return {
		scaleMult = scaleMult,
		tempoMult = tempoMult,
		speedMult = speedMult,
		hits = hits,
		isRain = hasAny(lowP, { "rain", "meteor", "sky", "fall", "yagmur" }),
		isSlash = hasAny(lowP, { "slash", "beam", "wave", "cut", "cleave", "kilic" }),
		isVortex = hasAny(lowP, { "vortex", "spiral", "tornado", "pull", "swirl", "girdap" }),
		isAura = hasAny(lowP, { "aura", "orbit", "halo", "cloak", "ring" }),
		isField = hasAny(lowP, { "field", "domain", "circle", "zone", "alan" }),
		isBurst = hasAny(lowP, { "explosion", "burst", "shatter", "nova", "blast", "patlama" }),
		isChain = hasAny(lowP, { "chain", "lightning", "arc", "bolt", "spark", "yildirim" }),
		wantSmoke = hasAny(lowP, { "smoke", "ash", "duman", "ember", "fog", "heavy", "explosion", "massive" }),
	}
end

local function makeLayer(name, kind, texRole, opts)
	opts = opts or {}
	return {
		name = name,
		kind = kind, -- "Emitter", "Beam", "Trail"
		textureRole = texRole,
		texture = TextureLibrary.Get(texRole),
		offset = opts.offset or Vector3.new(0, 0, 0),
		colorMode = opts.colorMode or "PrimaryToAccent",
		emitCount = math.clamp(math.floor((opts.emitCount or 12) + 0.5), 1, 64),
		rate = math.clamp(math.floor((opts.rate or 16) + 0.5), 1, 44),
		lifetimeMin = math.max(0.15, opts.lifetimeMin or 0.35),
		lifetimeMax = math.max(0.22, opts.lifetimeMax or 0.8),
		speedMin = math.max(0.2, opts.speedMin or 6),
		speedMax = math.max(0.5, opts.speedMax or 20),
		sizeStart = math.max(0.15, opts.sizeStart or 3.2),
		sizeMid = math.max(0.2, opts.sizeMid or 7.0),
		sizeEnd = math.max(0.05, opts.sizeEnd or 0.3),
		spread = opts.spread or Vector2.new(42, 42),
		drag = opts.drag or 1.4,
		rotSpeedMin = opts.rotSpeedMin or -90,
		rotSpeedMax = opts.rotSpeedMax or 90,
		brightness = opts.brightness or 8.4,
		lightEmission = opts.lightEmission ~= nil and opts.lightEmission or 1.0,
		zOffset = opts.zOffset or 0,
		delay = math.max(0, opts.delay or 0),
		duration = math.max(0.25, opts.duration or 1.5),
		orientation = opts.orientation or "FacingCamera",
		width0 = opts.width0 or 3.2,
		width1 = opts.width1 or 0.9,
		beamLength = opts.beamLength or 16,
		acceleration = opts.acceleration or Vector3.new(0, 0, 0),
		arcHeight = opts.arcHeight or 0,
		alphaStart = opts.alphaStart or 0.0,
		alphaMid = opts.alphaMid or 0.14,
	}
end

function LayerRecipes.Build(skillType, elementName, _styleIgnored, qualityName, promptText)
	local el, resolvedEl = ElementConfig.GetElement(elementName)
	local qMult = ElementConfig.QualityMult[qualityName] or 1.2
	local st = string.upper(tostring(skillType or "PROJECTILE"))
	local rawPrompt = tostring(promptText or "")
	local lowP = string.lower(rawPrompt)
	local mod = parseModifiers(lowP)

	local h = promptHash(lowP .. ":" .. resolvedEl .. ":" .. st)
	local jitter = 0.94 + ((h % 18) / 100)
	local sb = mod.scaleMult * jitter
	local isSky = mod.isRain or (st == "FLAME_RAIN")
	local layers = {}

	local neonRingCount = (mod.isField or mod.isVortex or mod.isBurst or mod.scaleMult >= 1.18) and 3 or 2
	local coreCount = (mod.isBurst or mod.hits >= 2) and 2 or 1

	-- 1. Core Stylized Pre-Flash / Warning Glow
	table.insert(layers, makeLayer("AnimeWarningGlow", "Emitter", "Impact", {
		offset = Vector3.new(0, isSky and 12.5 or 2.0, 0),
		colorMode = "AccentToSecondary",
		emitCount = (6 + mod.hits) * qMult,
		lifetimeMin = 0.42 * mod.tempoMult, lifetimeMax = 0.82 * mod.tempoMult,
		speedMin = 0.5, speedMax = 2.6 * mod.speedMult,
		sizeStart = 4.2 * sb, sizeMid = 9.8 * sb, sizeEnd = 0.5,
		rotSpeedMin = -60, rotSpeedMax = 60,
		brightness = 8.8, lightEmission = 1.0, zOffset = 2,
		delay = 0.0,
	}))

	-- 2. Main Procedural Flipbook Core Burst
	table.insert(layers, makeLayer("AnimeCoreBurst", "Emitter", "Inferno", {
		offset = Vector3.new(0, isSky and 9.5 or 2.3, 0),
		colorMode = "PrimaryToAccent",
		emitCount = (18 + mod.hits * 4) * qMult,
		lifetimeMin = 0.4 * mod.tempoMult, lifetimeMax = 0.78 * mod.tempoMult,
		speedMin = (isSky and 20 or 8) * mod.speedMult,
		speedMax = (isSky and 34 or 24) * mod.speedMult,
		sizeStart = 3.6 * sb, sizeMid = 8.0 * sb, sizeEnd = 0.4,
		spread = Vector2.new(isSky and 26 or (mod.isVortex and 85 or 52), isSky and 26 or 52),
		acceleration = isSky and Vector3.new(0, -48, 0) or (mod.isVortex and Vector3.new(0, 12, 0) or Vector3.new(0, 3.5, 0)),
		rotSpeedMin = mod.isVortex and 180 or -120,
		rotSpeedMax = mod.isVortex and 360 or 120,
		drag = mod.isVortex and 2.6 or 1.4,
		brightness = 9.2, lightEmission = 1.0, zOffset = 3,
		delay = 0.03 * mod.tempoMult,
	}))

	-- 3. Multi-hit staggered Slash / Chain / Vortex echoes
	for hitIdx = 1, mod.hits do
		local hitDelay = (hitIdx - 1) * (0.11 * mod.tempoMult)
		local yawSpread = (mod.hits > 1) and ((hitIdx - 1) - (mod.hits - 1) * 0.5) * 1.4 or 0
		if mod.isSlash or st == "BEAM_SLASH" then
			table.insert(layers, makeLayer("SlashBeam_" .. hitIdx, "Beam", (hitIdx % 2 == 0) and "Beam" or "BeamAlt", {
				offset = Vector3.new(yawSpread, 2.2, 0),
				colorMode = (hitIdx % 2 == 0) and "AccentToSecondary" or "PrimaryToAccent",
				beamLength = 15 * sb,
				width0 = (3.4 + (hitIdx == 1 and 0.8 or 0)) * sb,
				width1 = 0.95 * sb,
				brightness = 9.2, lightEmission = 1.0,
				delay = hitDelay, duration = 0.9 * mod.tempoMult,
			}))
		elseif mod.isChain or st == "CHAIN_LIGHTNING" then
			table.insert(layers, makeLayer("ChainArc_" .. hitIdx, "Beam", "BeamAlt", {
				offset = Vector3.new(yawSpread * 1.5, 2.6 + (hitIdx - 1) * 0.8, 0),
				colorMode = "AccentToSecondary",
				beamLength = 17 * sb,
				width0 = 2.6 * sb,
				width1 = 1.4 * sb,
				brightness = 9.8, lightEmission = 1.0,
				delay = hitDelay, duration = 0.65 * mod.tempoMult,
			}))
		else
			table.insert(layers, makeLayer("CoreBeam_" .. hitIdx, "Beam", (st == "SUMMON_WALL") and "BeamAlt" or "Beam", {
				offset = Vector3.new(yawSpread, isSky and 12.5 or 2.2, 0),
				colorMode = "PrimaryToAccent",
				beamLength = (isSky and 14 or 16) * sb,
				width0 = (st == "SUMMON_WALL" and 4.6 or 3.4) * sb,
				width1 = 1.15 * sb,
				brightness = 9.0, lightEmission = 1.0,
				delay = hitDelay, duration = 1.05 * mod.tempoMult,
			}))
		end
	end

	-- 4. Velocity Streaks & Sparks
	table.insert(layers, makeLayer("AnimeStreaks", "Emitter", "Spark", {
		offset = Vector3.new(0, isSky and 6.5 or 2.1, 0),
		colorMode = "PrimaryToAccent",
		emitCount = (20 + mod.hits * 6) * qMult,
		lifetimeMin = 0.28 * mod.tempoMult, lifetimeMax = 0.68 * mod.tempoMult,
		speedMin = 18 * mod.speedMult, speedMax = 42 * mod.speedMult,
		sizeStart = 2.0 * sb, sizeMid = 1.15 * sb, sizeEnd = 0.1,
		spread = Vector2.new(mod.isBurst and 110 or 72, mod.isBurst and 90 or 50),
		orientation = "VelocityParallel",
		brightness = 9.8, lightEmission = 1.0, zOffset = 4,
		delay = 0.04 * mod.tempoMult,
	}))

	-- 5. Conditional Vortex / Domain Swirl Ring
	if mod.isVortex or mod.isField or mod.isAura then
		table.insert(layers, makeLayer("DomainSwirl", "Emitter", "Impact", {
			offset = Vector3.new(0, 0.85, 0),
			colorMode = "SecondaryToPrimary",
			emitCount = 14 * qMult,
			lifetimeMin = 0.85 * mod.tempoMult, lifetimeMax = 1.55 * mod.tempoMult,
			speedMin = 1.2 * mod.speedMult, speedMax = 4.5 * mod.speedMult,
			sizeStart = 4.8 * sb, sizeMid = 11.8 * sb, sizeEnd = 0.6,
			rotSpeedMin = 140, rotSpeedMax = 290,
			drag = 2.8,
			brightness = 8.4, lightEmission = 1.0, zOffset = 1,
			alphaStart = 0.12, alphaMid = 0.24,
			delay = 0.06 * mod.tempoMult,
		}))
	end

	-- 6. Sweeping Ribbon Trails (scaled by prompt archetype)
	local trailCount = (mod.isSlash or mod.isVortex or mod.isAura or mod.hits >= 2) and 2 or 1
	for tIdx = 1, trailCount do
		table.insert(layers, makeLayer("EnergyTrail_" .. tIdx, "Trail", (tIdx == 1) and "BeamAlt" or "Beam", {
			offset = Vector3.new((tIdx == 2) and 1.2 or 0, (tIdx == 2) and 1.2 or (isSky and 9.5 or 2.2), 0),
			colorMode = (tIdx == 1) and "AccentToSecondary" or "PrimaryToAccent",
			width0 = ((tIdx == 1) and 2.8 or 2.1) * sb,
			width1 = 0.28,
			lifetimeMin = 0.28 * mod.tempoMult, lifetimeMax = 0.56 * mod.tempoMult,
			brightness = 9.0, lightEmission = 1.0,
			delay = 0.02 + (tIdx - 1) * 0.06,
			duration = 0.78 * mod.tempoMult,
			arcHeight = ((tIdx == 1) and 2.4 or 6.4) * sb,
		}))
	end

	-- 7. Conditional Lingering Ember Wisps
	if mod.isBurst or mod.isRain or mod.isAura or mod.isField or mod.hits >= 2 then
		table.insert(layers, makeLayer("AnimeEmberWisps", "Emitter", "Spark", {
			offset = Vector3.new(0, 1.4, 0),
			colorMode = "AccentToSecondary",
			emitCount = 16 * qMult,
			lifetimeMin = 0.9 * mod.tempoMult, lifetimeMax = 1.65 * mod.tempoMult,
			speedMin = 2.4 * mod.speedMult, speedMax = 8.4 * mod.speedMult,
			sizeStart = 1.25 * sb, sizeMid = 0.85 * sb, sizeEnd = 0.12,
			spread = Vector2.new(72, 72),
			acceleration = Vector3.new(0, 6.5, 0),
			rotSpeedMin = -180, rotSpeedMax = 180,
			drag = 1.8,
			brightness = 8.6, lightEmission = 1.0, zOffset = 5,
			delay = 0.08 * mod.tempoMult,
		}))
	end

	-- 8. Ground Shockwave Burst
	table.insert(layers, makeLayer("AnimeShockwave", "Emitter", "Impact", {
		offset = Vector3.new(0, 0.55, 0),
		colorMode = "AccentToSecondary",
		emitCount = (10 + (mod.isBurst and 6 or 0)) * qMult,
		lifetimeMin = 0.3 * mod.tempoMult, lifetimeMax = 0.62 * mod.tempoMult,
		speedMin = 1.2, speedMax = 6.5 * mod.speedMult,
		sizeStart = 3.8 * sb, sizeMid = 11.6 * sb, sizeEnd = 0.35,
		rotSpeedMin = -90, rotSpeedMax = 90,
		brightness = 9.6, lightEmission = 1.0, zOffset = 5,
		delay = (isSky and 0.12 or 0.05) * mod.tempoMult,
	}))

	-- 9. Conditional Soft Tinted Smoke (only when prompt calls for it or big impact)
	if mod.wantSmoke or isSky then
		table.insert(layers, makeLayer("SoftSmokePlume", "Emitter", "Smoke", {
			offset = Vector3.new(0, 1.0, 0),
			colorMode = "DarkSmoke",
			emitCount = 8 * qMult,
			lifetimeMin = 0.68 * mod.tempoMult, lifetimeMax = 1.3 * mod.tempoMult,
			speedMin = 2.4 * mod.speedMult, speedMax = 7.0 * mod.speedMult,
			sizeStart = 3.2 * sb, sizeMid = 6.6 * sb, sizeEnd = 9.0 * sb,
			spread = Vector2.new(58, 58),
			rotSpeedMin = -45, rotSpeedMax = 45,
			drag = 2.4,
			brightness = 2.0, lightEmission = 0.35, zOffset = -1,
			alphaStart = 0.38, alphaMid = 0.65,
			delay = 0.12 * mod.tempoMult,
		}))
	end

	-- Procedural completion: every local fallback skill must have exactly ten layers.
	-- These details are derived from the prompt/element/skill hash, not copied VFX presets.
	local generatedKinds = { "NeonRing", "CoreFlash", "Beam", "Trail", "Emitter" }
	local generatedTextures = { "Impact", "BeamAlt", "Spark", "Inferno", "Smoke", "Beam" }
	while #layers < 10 do
		local layerIndex = #layers + 1
		local seed = (h + layerIndex * 137 + string.byte(st, ((layerIndex - 1) % #st) + 1) * 19) % 997
		local kind = generatedKinds[(seed % #generatedKinds) + 1]
		local textureRole = generatedTextures[((seed * 3 + layerIndex) % #generatedTextures) + 1]
		local spread = 0.75 + ((seed % 43) / 100)
		local startSize = (1.1 + (seed % 57) / 10) * sb
		local endSize = (0.08 + (seed % 13) / 10) * sb
		table.insert(layers, makeLayer(
			"Generated_" .. st .. "_Detail_" .. layerIndex,
			kind,
			textureRole,
			{
				offset = Vector3.new(((seed % 9) - 4) * 0.42, isSky and (8 + layerIndex * 0.55) or (0.6 + layerIndex * 0.24), ((seed % 7) - 3) * 0.32),
				colorMode = (layerIndex % 3 == 0) and "AccentToSecondary" or ((layerIndex % 2 == 0) and "SecondaryToPrimary" or "PrimaryToAccent"),
				emitCount = 4 + (seed % 19) * qMult,
				rate = 0,
				lifetimeMin = (0.22 + (seed % 21) / 100) * mod.tempoMult,
				lifetimeMax = (0.48 + (seed % 39) / 100) * mod.tempoMult,
				speedMin = (kind == "NeonRing" or kind == "CoreFlash") and 0 or (2 + (seed % 15)) * mod.speedMult,
				speedMax = (kind == "NeonRing" or kind == "CoreFlash") and 0 or (8 + (seed % 31)) * mod.speedMult,
				sizeStart = startSize * spread,
				sizeMid = startSize * (0.55 + (seed % 24) / 100),
				sizeEnd = endSize,
				width0 = startSize * 0.48,
				width1 = endSize * 0.22,
				beamLength = (10 + (seed % 24)) * sb,
				arcHeight = ((seed % 8) - 2) * sb,
				brightness = 4.2 + (seed % 45) / 10,
				lightEmission = 0.72 + (seed % 25) / 100,
				zOffset = (layerIndex % 5) - 2,
				delay = (layerIndex - 1) * 0.035 * mod.tempoMult,
				duration = (0.42 + (seed % 45) / 100) * mod.tempoMult,
			}
		))
	end
	while #layers > 10 do
		table.remove(layers)
	end

	return {
		element = resolvedEl,
		style = LayerRecipes.STYLE,
		quality = qualityName or "Ultra",
		skillType = st,
		prompt = rawPrompt,
		primaryColor = el.Primary,
		secondaryColor = el.Secondary,
		accentColor = el.Accent,
		neonRingCount = neonRingCount,
		coreCount = coreCount,
		tempoMult = mod.tempoMult,
		layers = layers,
		layerCount = #layers,
	}
end

return LayerRecipes