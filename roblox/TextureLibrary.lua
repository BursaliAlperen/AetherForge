-- ReplicatedStorage.AetherForge.Modules.TextureLibrary
-- Verified texture IDs extracted ONLY from real instances/scripts in Untitled Experience.rbxl.
-- Pure ASCII Luau. NEVER fabricates Roblox asset IDs.

local TextureLibrary = {}

TextureLibrary.Verified = {
	Smoke = "rbxassetid://7435090396",
	Impact = "rbxassetid://104640407878363",
	Spark = "rbxassetid://7483882144",
	Beam = "rbxassetid://7382246703",
	BeamAlt = "rbxassetid://7382243964",
	Inferno = "rbxassetid://10418703650",
	BaseplateStud = "rbxassetid://6372755229",
}

TextureLibrary.SourceMap = {
	Smoke = "ReplicatedStorage.MagicCombat.Modules.ElementConfig",
	Impact = "ReplicatedStorage.MagicCombat.Modules.ElementConfig",
	Spark = "ReplicatedStorage.MagicCombat.Modules.ElementConfig",
	Beam = "ReplicatedStorage.MagicCombat.Modules.ElementConfig",
	BeamAlt = "ServerScriptService.MagicCombat.MagicCombatServer",
	Inferno = "ReplicatedStorage.MagicCombat.Modules.ElementConfig",
	BaseplateStud = "Workspace.Baseplate.Texture",
}

-- Dynamic place-wide texture scanner for newly added VFX packs/assets
TextureLibrary.DynamicCache = {}

function TextureLibrary.ScanPlace()
	local seen = {}
	local list = {}
	for k, id in pairs(TextureLibrary.Verified) do
		if not seen[id] then
			seen[id] = true
			table.insert(list, { role = k, id = id, source = TextureLibrary.SourceMap[k] or "Verified" })
		end
	end
	local services = {
		workspace,
		game:GetService("ReplicatedStorage"),
		game:GetService("ServerStorage"),
		game:GetService("StarterGui"),
		game:GetService("Lighting"),
	}
	for _, svc in ipairs(services) do
		local ok, desc = pcall(function() return svc:GetDescendants() end)
		if ok and desc then
			for _, d in ipairs(desc) do
				local id = nil
				local role = d.ClassName
				if (d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail")) and d.Texture ~= "" then
					id = d.Texture
				elseif d:IsA("Decal") and d.Texture ~= "" then
					id = d.Texture
				elseif (d:IsA("ImageLabel") or d:IsA("ImageButton")) and d.Image ~= "" then
					id = d.Image
				end
				if id and id ~= "" and id ~= "rbxassetid://0" and not seen[id] then
					seen[id] = true
					table.insert(list, { role = role, id = id, source = d:GetFullName() })
				end
			end
		end
	end
	TextureLibrary.DynamicCache = list
	return list
end

function TextureLibrary.Get(role)
	return TextureLibrary.Verified[role] or TextureLibrary.Verified.Spark
end

function TextureLibrary.GetAll()
	return table.clone(TextureLibrary.Verified)
end

function TextureLibrary.GetMissingRoles(roles)
	local missing = {}
	for _, r in ipairs(roles or {}) do
		local id = TextureLibrary.Verified[r]
		if not id or id == "" or id == "rbxassetid://0" then
			table.insert(missing, r)
		end
	end
	return missing
end

function TextureLibrary.CountVerified()
	local n = 0
	for _, id in pairs(TextureLibrary.Verified) do
		if type(id) == "string" and id ~= "" and id ~= "rbxassetid://0" then
			n += 1
		end
	end
	return n
end

return TextureLibrary