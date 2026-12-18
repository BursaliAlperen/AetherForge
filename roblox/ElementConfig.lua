-- ReplicatedStorage.AetherForge.Modules.ElementConfig
-- 32 DISTINCT Anime Stylized elements with unique palettes, keywords, and 6 skills each.
-- Pure ASCII Luau.

local ElementConfig = {}

ElementConfig.SlotOrder = { "Z", "X", "C", "V", "B", "M2" }

ElementConfig.ElementOrder = {
	"FIRE", "ICE", "LIGHTNING", "WATER", "WIND", "EARTH", "VOID",
	"SOLAR", "LUNAR", "PLASMA", "SHADOW", "LIGHT", "CRYSTAL", "MAGMA",
	"NATURE", "BLOOD", "GRAVITY", "TIME", "SPACE", "SOUND", "POISON",
	"METAL", "SAND", "STORM", "SPIRIT", "ARCANE", "ASTRAL", "DRAGON",
	"PHOENIX", "FROST", "CURSE", "COSMIC",
}

ElementConfig.Qualities = { "High", "Ultra", "Extreme" }
ElementConfig.QualityMult = { High = 1.0, Ultra = 1.45, Extreme = 1.9 }

local function makeEl(name, p, s, a, kws, names)
	return {
		DisplayName = name,
		Primary = p,
		Secondary = s,
		Accent = a,
		Keywords = kws,
		Style = "Anime Stylized",
		Skills = {
			{ Slot = "Z", Name = names[1], Type = "PROJECTILE", Damage = 20, Cooldown = 1.2 },
			{ Slot = "X", Name = names[2], Type = "BEAM_SLASH", Damage = 26, Cooldown = 2.0 },
			{ Slot = "C", Name = names[3], Type = "GROUND_FIELD", Damage = 30, Cooldown = 3.4 },
			{ Slot = "V", Name = names[4], Type = "DOME_BARRIER", Damage = 15, Cooldown = 4.0 },
			{ Slot = "B", Name = names[5], Type = "SUMMON_WALL", Damage = 32, Cooldown = 4.2 },
			{ Slot = "M2", Name = names[6], Type = "FLAME_RAIN", Damage = 42, Cooldown = 5.8 },
		},
	}
end

ElementConfig.Elements = {
	FIRE = makeEl("FIRE", Color3.fromRGB(255, 102, 24), Color3.fromRGB(190, 38, 18), Color3.fromRGB(255, 224, 118),
		{ "fire", "flame", "inferno", "blaze", "pyro", "ates", "alev", "burn" },
		{ "Inferno Shot", "Flame Crescent", "Blazing Field", "Ember Guard", "Pillar of Ruin", "Flame Rain" }),
	ICE = makeEl("ICE", Color3.fromRGB(92, 208, 255), Color3.fromRGB(36, 108, 198), Color3.fromRGB(230, 250, 255),
		{ "ice", "cryo", "snow", "glacier", "buz", "kar", "winter" },
		{ "Glacier Spear", "Ice Edge", "Absolute Zero", "Ice Aegis", "Ice Spires", "Winterfall" }),
	LIGHTNING = makeEl("LIGHTNING", Color3.fromRGB(250, 224, 68), Color3.fromRGB(108, 152, 255), Color3.fromRGB(255, 255, 232),
		{ "lightning", "thunder", "volt", "shock", "raijin", "yildirim", "elektrik" },
		{ "Volt Spear", "Thunder Arc", "Static Zone", "Raijin Cage", "Thunder Pillar", "Chain Judgment" }),
	WATER = makeEl("WATER", Color3.fromRGB(24, 152, 232), Color3.fromRGB(14, 72, 148), Color3.fromRGB(178, 238, 255),
		{ "water", "aqua", "tide", "tidal", "ocean", "su", "dalga", "tsunami", "hydro" },
		{ "Tidal Orb", "Aqua Sever", "Maelstrom Pool", "Leviathan Veil", "Rising Tide", "Skyfall Torrent" }),
	WIND = makeEl("WIND", Color3.fromRGB(112, 224, 192), Color3.fromRGB(48, 128, 138), Color3.fromRGB(238, 255, 250),
		{ "wind", "gale", "cyclone", "air", "tempest", "ruzgar", "aero" },
		{ "Gale Dart", "Cyclone Slash", "Wind Prison", "Tempest Dome", "Razor Cyclone", "Skybreaker" }),
	EARTH = makeEl("EARTH", Color3.fromRGB(168, 126, 82), Color3.fromRGB(98, 72, 48), Color3.fromRGB(235, 198, 132),
		{ "earth", "stone", "rock", "terra", "quake", "toprak", "kaya", "tas" },
		{ "Stone Lance", "Faultline Slash", "Quake Field", "Bastion Dome", "Terra Wall", "Seismic Break" }),
	VOID = makeEl("VOID", Color3.fromRGB(142, 68, 255), Color3.fromRGB(48, 16, 108), Color3.fromRGB(255, 92, 198),
		{ "void", "abyss", "bosluk", "singularity", "gojo" },
		{ "Abyss Orb", "Rift Sever", "Singularity Pull", "Event Horizon", "Void Gate", "Blackout" }),
	SOLAR = makeEl("SOLAR", Color3.fromRGB(255, 196, 52), Color3.fromRGB(214, 96, 18), Color3.fromRGB(255, 250, 198),
		{ "solar", "sun", "gunes", "flare", "helios", "daybreak" },
		{ "Sunbolt", "Corona Slash", "Solar Flare", "Daybreak Ward", "Helios Pillar", "Supernova Rain" }),
	LUNAR = makeEl("LUNAR", Color3.fromRGB(172, 192, 255), Color3.fromRGB(64, 72, 148), Color3.fromRGB(240, 245, 255),
		{ "lunar", "moon", "ay", "crescent", "eclipse", "selene" },
		{ "Moon Shard", "Crescent Arc", "Eclipse Pool", "Silver Veil", "Moon Gate", "Lunar Fall" }),
	PLASMA = makeEl("PLASMA", Color3.fromRGB(255, 68, 186), Color3.fromRGB(92, 28, 188), Color3.fromRGB(168, 246, 255),
		{ "plasma", "ion", "laser", "cyber", "neon" },
		{ "Ion Bolt", "Plasma Beam", "Overcharge Grid", "Pulse Dome", "Arc Barrier", "Plasma Storm" }),
	SHADOW = makeEl("SHADOW", Color3.fromRGB(78, 52, 128), Color3.fromRGB(22, 14, 42), Color3.fromRGB(172, 128, 255),
		{ "shadow", "golge", "dark", "karanlik", "umbral", "night" },
		{ "Shade Fang", "Night Slash", "Umbral Snare", "Shadow Cloak", "Phantom Wall", "Eclipse Barrage" }),
	LIGHT = makeEl("LIGHT", Color3.fromRGB(255, 244, 152), Color3.fromRGB(228, 188, 62), Color3.fromRGB(255, 255, 255),
		{ "light", "holy", "isik", "radiant", "angel", "divine" },
		{ "Radiant Lance", "Holy Cut", "Sanctum Ring", "Divine Halo", "Light Pillar", "Heaven Fall" }),
	CRYSTAL = makeEl("CRYSTAL", Color3.fromRGB(118, 244, 232), Color3.fromRGB(182, 78, 224), Color3.fromRGB(240, 255, 255),
		{ "crystal", "kristal", "gem", "prism", "diamond", "quartz" },
		{ "Prism Shard", "Crystal Cleave", "Facet Zone", "Prism Aegis", "Geode Wall", "Diamond Rain" }),
	MAGMA = makeEl("MAGMA", Color3.fromRGB(255, 82, 22), Color3.fromRGB(96, 22, 12), Color3.fromRGB(255, 198, 58),
		{ "magma", "lava", "lav", "volcano", "volkan", "molten" },
		{ "Molten Slug", "Lava Wave", "Caldera Pool", "Obsidian Shell", "Basalt Spire", "Eruption" }),
	NATURE = makeEl("NATURE", Color3.fromRGB(72, 214, 96), Color3.fromRGB(28, 108, 48), Color3.fromRGB(208, 255, 152),
		{ "nature", "doga", "leaf", "vine", "forest", "bloom", "thorn" },
		{ "Thorn Dart", "Vine Whip", "Overgrowth", "Bark Shield", "Root Wall", "Petal Tempest" }),
	BLOOD = makeEl("BLOOD", Color3.fromRGB(218, 26, 48), Color3.fromRGB(96, 8, 22), Color3.fromRGB(255, 118, 138),
		{ "blood", "kan", "crimson", "vampire", "scarlet" },
		{ "Crimson Lance", "Blood Edge", "Sanguine Pool", "Clot Ward", "Bone Gate", "Scarlet Rain" }),
	GRAVITY = makeEl("GRAVITY", Color3.fromRGB(116, 84, 255), Color3.fromRGB(36, 24, 92), Color3.fromRGB(208, 178, 255),
		{ "gravity", "yercekimi", "orbit", "crush", "heavy", "mass" },
		{ "Mass Orb", "Gravity Well", "Crush Field", "Zero-G Dome", "Attractor Wall", "Meteor Pull" }),
	TIME = makeEl("TIME", Color3.fromRGB(238, 206, 98), Color3.fromRGB(68, 96, 152), Color3.fromRGB(255, 252, 220),
		{ "time", "zaman", "chrono", "clock", "tempo", "rewind" },
		{ "Chrono Bolt", "Tick Slash", "Stasis Field", "Time Ward", "Hourglass Wall", "Temporal Break" }),
	SPACE = makeEl("SPACE", Color3.fromRGB(68, 132, 255), Color3.fromRGB(24, 18, 88), Color3.fromRGB(168, 228, 255),
		{ "space", "uzay", "warp", "portal", "dimension", "rift" },
		{ "Warp Shard", "Rift Cut", "Dimension Field", "Portal Shell", "Space Gate", "Spatial Collapse" }),
	SOUND = makeEl("SOUND", Color3.fromRGB(62, 238, 202), Color3.fromRGB(28, 98, 148), Color3.fromRGB(224, 255, 248),
		{ "sound", "ses", "sonic", "echo", "bass", "wave", "resonance" },
		{ "Echo Pulse", "Sonic Slash", "Resonance Zone", "Mute Dome", "Amp Wall", "Bass Drop" }),
	POISON = makeEl("POISON", Color3.fromRGB(142, 242, 48), Color3.fromRGB(58, 118, 22), Color3.fromRGB(218, 255, 138),
		{ "poison", "zehir", "toxic", "acid", "venom", "plague" },
		{ "Venom Spit", "Acid Cleave", "Miasma Cloud", "Toxin Veil", "Plague Wall", "Acid Rain" }),
	METAL = makeEl("METAL", Color3.fromRGB(198, 212, 228), Color3.fromRGB(82, 96, 118), Color3.fromRGB(255, 255, 255),
		{ "metal", "steel", "celik", "iron", "demir", "blade", "chrome" },
		{ "Steel Spike", "Alloy Slash", "Shrapnel Field", "Iron Bulwark", "Blade Wall", "Sword Rain" }),
	SAND = makeEl("SAND", Color3.fromRGB(238, 198, 116), Color3.fromRGB(152, 108, 48), Color3.fromRGB(255, 238, 188),
		{ "sand", "kum", "desert", "col", "dune", "dust" },
		{ "Dune Spear", "Sand Scythe", "Quicksand", "Mirage Shell", "Canyon Wall", "Sandstorm" }),
	STORM = makeEl("STORM", Color3.fromRGB(82, 168, 242), Color3.fromRGB(32, 48, 86), Color3.fromRGB(242, 248, 128),
		{ "storm", "firtina", "tempest", "hurricane", "typhoon", "squall" },
		{ "Squall Bolt", "Gale Thunder", "Eye of Storm", "Storm Wall", "Typhoon Spire", "Maelstrom Sky" }),
	SPIRIT = makeEl("SPIRIT", Color3.fromRGB(108, 248, 218), Color3.fromRGB(38, 112, 138), Color3.fromRGB(238, 255, 252),
		{ "spirit", "ruh", "soul", "ghost", "hayalet", "spectral" },
		{ "Soul Wisp", "Spectral Cut", "Spirit Ring", "Aether Veil", "Shrine Wall", "Soul Torrent" }),
	ARCANE = makeEl("ARCANE", Color3.fromRGB(198, 92, 255), Color3.fromRGB(78, 32, 168), Color3.fromRGB(255, 198, 255),
		{ "arcane", "buyu", "rune", "mana", "spell", "mystic" },
		{ "Mana Bolt", "Rune Slash", "Glyph Circle", "Spell Shield", "Runic Wall", "Arcane Barrage" }),
	ASTRAL = makeEl("ASTRAL", Color3.fromRGB(132, 168, 255), Color3.fromRGB(58, 38, 148), Color3.fromRGB(255, 224, 152),
		{ "astral", "star", "yildiz", "nova", "zodiac", "celestial" },
		{ "Star Lance", "Comet Arc", "Astral Ring", "Starlight Veil", "Zodiac Pillar", "Starfall" }),
	DRAGON = makeEl("DRAGON", Color3.fromRGB(255, 72, 48), Color3.fromRGB(132, 24, 18), Color3.fromRGB(255, 212, 92),
		{ "dragon", "ejderha", "draco", "wyrm", "breath", "fang" },
		{ "Wyrm Shot", "Dragon Claw", "Scale Field", "Drake Ward", "Fang Wall", "Dragon Breath" }),
	PHOENIX = makeEl("PHOENIX", Color3.fromRGB(255, 148, 42), Color3.fromRGB(218, 48, 32), Color3.fromRGB(255, 248, 172),
		{ "phoenix", "anka", "rebirth", "feather", "ash", "ember" },
		{ "Feather Dart", "Wing Slash", "Rebirth Ring", "Ash Barrier", "Pyre Wing", "Phoenix Dive" }),
	FROST = makeEl("FROST", Color3.fromRGB(142, 232, 255), Color3.fromRGB(68, 142, 208), Color3.fromRGB(246, 252, 255),
		{ "frost", "don", "blizzard", "chill", "rime", "shiver" },
		{ "Rime Needle", "Frost Nova", "Permafrost", "Chill Dome", "Glacial Ridge", "Blizzard" }),
	CURSE = makeEl("CURSE", Color3.fromRGB(168, 42, 142), Color3.fromRGB(52, 12, 48), Color3.fromRGB(255, 92, 178),
		{ "curse", "lanet", "hex", "jinx", "doom", "bane", "sukuna" },
		{ "Hex Bolt", "Curse Slash", "Doom Seal", "Bane Shroud", "Shrine Cleave", "Malevolent Rain" }),
	COSMIC = makeEl("COSMIC", Color3.fromRGB(98, 72, 255), Color3.fromRGB(18, 12, 56), Color3.fromRGB(255, 142, 232),
		{ "cosmic", "kozmos", "galaxy", "nebula", "quasar", "universe" },
		{ "Quasar Shot", "Nebula Slash", "Orbit Field", "Galaxy Dome", "Pulsar Pillar", "Cosmic Ruin" }),
}

ElementConfig.Elements.AUTO = makeEl("AUTO", Color3.fromRGB(154, 168, 255), Color3.fromRGB(58, 72, 132), Color3.fromRGB(238, 242, 255),
	{ "any", "original", "custom", "effect", "vfx" },
	{ "Original Form", "Vector Shift", "Rift Field", "Aegis Halo", "Construct Rise", "Final Convergence" })

function ElementConfig.GetElement(name)
	local key = string.upper(tostring(name or "AUTO"))
	if ElementConfig.Elements[key] then
		return ElementConfig.Elements[key], key
	end
	return ElementConfig.Elements.AUTO, "AUTO"
end

function ElementConfig.CountElements()
	return #ElementConfig.ElementOrder
end

function ElementConfig.DetectElement(prompt)
	local low = string.lower(tostring(prompt or ""))
	for _, elName in ipairs(ElementConfig.ElementOrder) do
		local el = ElementConfig.Elements[elName]
		for _, kw in ipairs(el.Keywords) do
			if string.find(low, kw, 1, true) then
				return elName
			end
		end
	end
	return "AUTO"
end

function ElementConfig.DetectStyle(_prompt)
	return "Anime Stylized"
end

function ElementConfig.DetectQuality(prompt)
	local low = string.lower(tostring(prompt or ""))
	if string.find(low, "extreme", 1, true) or string.find(low, "max", 1, true) then return "Extreme" end
	if string.find(low, "ultra", 1, true) or string.find(low, "high quality", 1, true) then return "Ultra" end
	return "High"
end

return ElementConfig