-- ReplicatedStorage.AetherForge.Modules.SkillGenerator
-- VFX-ONLY "Anime Stylized" generator + standalone ModuleScript exporter.
-- Pure ASCII Luau. Zero Sound/Animation dependencies. Zero fabricated IDs.

local ElementConfig = require(script.Parent.ElementConfig)
local LayerRecipes = require(script.Parent.LayerRecipes)
local TextureLibrary = require(script.Parent.TextureLibrary)

local SkillGenerator = {}

local function formatColor3(c)
	return string.format("Color3.fromRGB(%d, %d, %d)", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

local function formatVec3(v)
	return string.format("Vector3.new(%.2f, %.2f, %.2f)", v.X, v.Y, v.Z)
end

function SkillGenerator.BuildModuleCode(pack)
	local lines = {}
	local function add(s) table.insert(lines, s) end

	add("-- AetherForge Exported Standalone VFX Module (Anime Stylized)")
	add("-- Prompt: " .. tostring(pack.prompt or ""))
	add("-- Element: " .. tostring(pack.element) .. " | Style: Anime Stylized | Quality: " .. tostring(pack.quality))
	add("-- VFX-ONLY. Pure ASCII Luau. Zero fabricated IDs.")
	add("")
	add("local Debris = game:GetService(\"Debris\")")
	add("local TweenService = game:GetService(\"TweenService\")")
	add("local Effect = {}")
	add("")
	add("Effect.Meta = { Element = \"" .. tostring(pack.element) .. "\", Style = \"Anime Stylized\", Quality = \"" .. tostring(pack.quality) .. "\" }")
	add("Effect.Textures = {")
	for k, v in pairs(TextureLibrary.Verified) do
		add("\t" .. k .. " = \"" .. v .. "\",")
	end
	add("}")
	add("")
	add("Effect.Recipes = {")
	for _, sk in ipairs(pack.skills) do
		add("\t[\"" .. sk.Slot .. "\"] = {")
		add("\t\tName = \"" .. sk.Name .. "\", Type = \"" .. sk.Type .. "\", Damage = " .. tostring(sk.Damage) .. ",")
		add("\t\tPrimaryColor = " .. formatColor3(sk.Recipe.primaryColor) .. ",")
		add("\t\tAccentColor = " .. formatColor3(sk.Recipe.accentColor) .. ",")
		add("\t\tLayers = {")
		for _, l in ipairs(sk.Recipe.layers) do
			add(string.format(
				"\t\t\t{ name = %q, kind = %q, texture = %q, offset = %s, emitCount = %d, rate = %d, sizeStart = %.2f, sizeMid = %.2f, sizeEnd = %.2f, speedMin = %.2f, speedMax = %.2f, lifetimeMin = %.2f, lifetimeMax = %.2f, brightness = %.2f, lightEmission = %.2f, delay = %.2f, duration = %.2f },",
				l.name, l.kind, l.texture, formatVec3(l.offset), l.emitCount, l.rate,
				l.sizeStart, l.sizeMid, l.sizeEnd, l.speedMin, l.speedMax,
				l.lifetimeMin, l.lifetimeMax, l.brightness, l.lightEmission, l.delay, l.duration
			))
		end
		add("\t\t},")
		add("\t},")
	end
	add("}")
	add("")
	add("function Effect.Play(opts)")
	add("\topts = opts or {}")
	add("\tlocal slot = opts.Slot or \"Z\"")
	add("\tlocal recipe = Effect.Recipes[slot] or Effect.Recipes[\"Z\"]")
	add("\tlocal parent = opts.Parent or workspace")
	add("\tlocal origin = opts.Origin or Vector3.new(0, 3, 0)")
	add("\tlocal dir = opts.Direction or Vector3.new(0, 0, -1)")
	add("\tif dir.Magnitude < 0.001 then dir = Vector3.new(0, 0, -1) else dir = dir.Unit end")
	add("\tlocal scale = math.clamp(tonumber(opts.Scale) or 1, 0.35, 4)")
	add("\tlocal loopMode = opts.Loop == true")
	add("\tlocal folder = Instance.new(\"Folder\"); folder.Name = \"AF_\" .. Effect.Meta.Element .. \"_\" .. slot; folder.Parent = parent")
	add("\tlocal root = Instance.new(\"Part\"); root.Size = Vector3.new(0.5, 0.5, 0.5); root.Transparency = 1; root.Anchored = true; root.CanCollide = false; root.CFrame = CFrame.lookAt(origin, origin + dir); root.Parent = folder")
	add("\tlocal light = Instance.new(\"PointLight\"); light.Color = recipe.PrimaryColor; light.Brightness = 6.5; light.Range = 28 * scale; light.Parent = root")
	add("\tfor _, layer in ipairs(recipe.Layers) do")
	add("\t\tlocal att = Instance.new(\"Attachment\"); att.Position = layer.offset * scale; att.Parent = root")
	add("\t\tif layer.kind == \"Emitter\" then")
	add("\t\t\tlocal pe = Instance.new(\"ParticleEmitter\")")
	add("\t\t\tpe.Texture = layer.texture; pe.LightEmission = layer.lightEmission; pe.LightInfluence = 0; pe.Brightness = layer.brightness")
	add("\t\t\tpe.Color = ColorSequence.new(recipe.PrimaryColor, recipe.AccentColor)")
	add("\t\t\tpe.Lifetime = NumberRange.new(layer.lifetimeMin, layer.lifetimeMax)")
	add("\t\t\tpe.Speed = NumberRange.new(layer.speedMin * scale, layer.speedMax * scale)")
	add("\t\t\tpe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, layer.sizeStart * scale), NumberSequenceKeypoint.new(0.42, layer.sizeMid * scale), NumberSequenceKeypoint.new(1, layer.sizeEnd * scale) })")
	add("\t\t\tpe.Rate = loopMode and layer.rate or 0; pe.Enabled = loopMode; pe.Parent = att")
	add("\t\t\ttask.delay(layer.delay, function() if pe and pe.Parent then pe:Emit(math.max(1, layer.emitCount)) end end)")
	add("\t\telseif layer.kind == \"Beam\" then")
	add("\t\t\tlocal endAtt = Instance.new(\"Attachment\"); endAtt.Position = att.Position + Vector3.new(0, 0, -(layer.beamLength or 16) * scale); endAtt.Parent = root")
	add("\t\t\tlocal beam = Instance.new(\"Beam\"); beam.Attachment0 = att; beam.Attachment1 = endAtt; beam.Texture = layer.texture; beam.Color = ColorSequence.new(recipe.PrimaryColor, recipe.AccentColor); beam.Width0 = (layer.width0 or 2) * scale; beam.Width1 = (layer.width1 or 0.2) * scale; beam.LightEmission = layer.lightEmission; beam.Brightness = layer.brightness; beam.FaceCamera = true; beam.Parent = root")
	add("\t\t\ttask.delay(layer.duration or 1, function() if beam then beam:Destroy() end; if endAtt then endAtt:Destroy() end end)")
	add("\t\telseif layer.kind == \"Trail\" then")
	add("\t\t\tlocal trailPart = Instance.new(\"Part\"); trailPart.Name = \"AF_TrailAnchor\"; trailPart.Size = Vector3.new(0.2, 0.2, 0.2); trailPart.Transparency = 1; trailPart.Anchored = true; trailPart.CanCollide = false; trailPart.CFrame = root.CFrame * CFrame.new(att.Position); trailPart.Parent = folder")
	add("\t\t\tlocal a0 = Instance.new(\"Attachment\"); a0.Position = Vector3.new(0, (layer.width0 or 2) * 0.5 * scale, 0); a0.Parent = trailPart")
	add("\t\t\tlocal a1 = Instance.new(\"Attachment\"); a1.Position = Vector3.new(0, -(layer.width0 or 2) * 0.5 * scale, 0); a1.Parent = trailPart")
	add("\t\t\tlocal trail = Instance.new(\"Trail\"); trail.Attachment0 = a0; trail.Attachment1 = a1; trail.Texture = layer.texture; trail.Color = ColorSequence.new(recipe.PrimaryColor, recipe.AccentColor); trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, (layer.width0 or 2) * scale), NumberSequenceKeypoint.new(1, (layer.width1 or 0.1) * scale) }); trail.Lifetime = layer.lifetimeMax; trail.LightEmission = layer.lightEmission; trail.FaceCamera = true; trail.Parent = trailPart")
	add("\t\t\tTweenService:Create(trailPart, TweenInfo.new(layer.duration or 0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = trailPart.CFrame * CFrame.new(0, layer.arcHeight or 2, -(layer.beamLength or 16) * scale) }):Play()")
	add("\t\t\ttask.delay((layer.duration or 0.8) + trail.Lifetime, function() if trailPart then trailPart:Destroy() end end)")
	add("\t\tend")
	add("\tend")
	add("\tif not loopMode then")
	add("\t\tTweenService:Create(light, TweenInfo.new(1.5), { Brightness = 0 }):Play()")
	add("\t\tDebris:AddItem(folder, 3.2)")
	add("\tend")
	add("\treturn folder")
	add("end")
	add("return Effect")

	return table.concat(lines, "\n")
end

function SkillGenerator.Generate(prompt, options)
	options = options or {}
	local text = tostring(prompt or "")
	local elName = options.element and string.upper(options.element) or ElementConfig.DetectElement(text)
	local elData, resolvedEl = ElementConfig.GetElement(elName)
	local qualityName = options.quality or ElementConfig.DetectQuality(text)
	local isImprove = options.mode == "improve"
	if isImprove then
		qualityName = (qualityName == "High") and "Ultra" or "Extreme"
	end

	local skills = {}
	for _, baseSkill in ipairs(elData.Skills) do
		local recipe = LayerRecipes.Build(baseSkill.Type, resolvedEl, "Anime Stylized", qualityName, text)
		table.insert(skills, {
			Slot = baseSkill.Slot,
			Name = isImprove and (baseSkill.Name .. " +") or baseSkill.Name,
			Type = baseSkill.Type,
			Damage = math.floor(baseSkill.Damage * (isImprove and 1.2 or 1.0)),
			Cooldown = baseSkill.Cooldown,
			Element = resolvedEl,
			Style = "Anime Stylized",
			Quality = qualityName,
			Recipe = recipe,
			LayerCount = recipe.layerCount,
		})
	end

	local pack = {
		prompt = text,
		element = resolvedEl,
		style = "Anime Stylized",
		quality = qualityName,
		skills = skills,
		textureCount = TextureLibrary.CountVerified(),
		primaryColor = elData.Primary,
		accentColor = elData.Accent,
	}
	pack.moduleCode = SkillGenerator.BuildModuleCode(pack)
	return pack
end

return SkillGenerator