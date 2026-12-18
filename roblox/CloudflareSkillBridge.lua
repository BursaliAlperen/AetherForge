-- AetherForge Cloudflare Skill Bridge
-- Place this ModuleScript in ServerScriptService as CloudflareSkillBridge.
-- Pure ASCII Luau. Never require this module from a LocalScript.

local HttpService = game:GetService("HttpService")

local Bridge = {}
Bridge.__index = Bridge

local ENDPOINT = "https://aetherforge-ai.oraa.workers.dev/generate-skill"
local REQUEST_TIMEOUT = 25
local PLAYER_COOLDOWN = 5
local MAX_PROMPT_LENGTH = 100

local ELEMENTS = {
    FIRE = true, ICE = true, LIGHTNING = true, WATER = true, WIND = true, EARTH = true, VOID = true,
    SOLAR = true, LUNAR = true, PLASMA = true, SHADOW = true, LIGHT = true, CRYSTAL = true, MAGMA = true,
    NATURE = true, BLOOD = true, GRAVITY = true, TIME = true, SPACE = true, SOUND = true, POISON = true,
    METAL = true, SAND = true, STORM = true, SPIRIT = true, ARCANE = true, ASTRAL = true, DRAGON = true,
    PHOENIX = true, FROST = true, CURSE = true, COSMIC = true, AUTO = true,
}

local QUALITIES = {
    High = true,
    Ultra = true,
    Extreme = true,
}

local SLOTS = { "Z", "X", "C", "V", "B", "M2" }
local SLOT_SET = { Z = true, X = true, C = true, V = true, B = true, M2 = true }

local KINDS = {
    ParticleEmitter = true,
    Beam = true,
    Trail = true,
    NeonRing = true,
    CoreFlash = true,
}

local VERIFIED_IDS = {
    Smoke = "7435090396",
    Impact = "104640407878363",
    Spark = "7483882144",
    Beam = "7382246703",
    BeamAlt = "7382243964",
    Inferno = "10418703650",
    BaseplateStud = "6372755229",
}

local function normalizeAssetId(value)
    if type(value) == "number" then
        value = tostring(math.floor(value))
    end
    if type(value) ~= "string" then
        return nil
    end
    local digits = value:match("^rbxassetid://(%d+)$") or value:match("^(%d+)$")
    if not digits then
        return nil
    end
    return digits
end

local function finiteNumber(value, minimum, maximum)
    return type(value) == "number"
        and value == value
        and value > -math.huge
        and value < math.huge
        and value >= minimum
        and value <= maximum
end

local function isHexColor(value)
    return type(value) == "string" and value:match("^#%x%x%x%x%x%x$") ~= nil
end

local function safeFallback(self, payload, reason)
    if type(self.Fallback) ~= "function" then
        return nil, reason
    end
    local ok, result = pcall(self.Fallback, payload, reason)
    if not ok then
        return nil, "Local SkillGenerator fallback failed: " .. tostring(result)
    end
    return result, "local"
end

local function requestWithTimeout(httpService, requestOptions, timeoutSeconds)
    requestOptions.Timeout = timeoutSeconds
    local signal = Instance.new("BindableEvent")
    local finished = false
    local resultOk = false
    local resultValue = nil

    task.spawn(function()
        local ok, response = pcall(function()
            return httpService:RequestAsync(requestOptions)
        end)
        if not finished then
            finished = true
            resultOk = ok
            resultValue = response
            signal:Fire()
        end
    end)

    task.delay(timeoutSeconds, function()
        if not finished then
            finished = true
            resultOk = false
            resultValue = "Request timed out"
            signal:Fire()
        end
    end)

    signal.Event:Wait()
    signal:Destroy()
    return resultOk, resultValue
end

local function resolveTexture(textureLibrary, textureKey)
    if type(textureKey) ~= "string" or not VERIFIED_IDS[textureKey] then
        return nil
    end
    local verified = textureLibrary and textureLibrary.Verified
    if type(verified) ~= "table" then
        return nil
    end
    local actualId = normalizeAssetId(verified[textureKey])
    if actualId ~= VERIFIED_IDS[textureKey] then
        return nil
    end
    return "rbxassetid://" .. actualId
end

local function validateLayer(layer, textureLibrary)
    if type(layer) ~= "table" then
        return nil, "Layer is not a table"
    end
    if type(layer.name) ~= "string" or #layer.name < 1 or #layer.name > 64 then
        return nil, "Layer name is invalid"
    end
    if not KINDS[layer.kind] then
        return nil, "Layer kind is not allowed"
    end

    local textureId = resolveTexture(textureLibrary, layer.textureKey)
    if not textureId then
        return nil, "Texture key is not present in TextureLibrary.Verified"
    end

    local numericRanges = {
        lightEmission = { 0, 1 },
        lightInfluence = { 0, 1 },
        brightness = { 0.1, 8 },
        zOffset = { -10, 10 },
        emitCount = { 1, 100 },
        lifetime = { 0.05, 10 },
        speed = { 0, 100 },
        sizeStart = { 0, 50 },
        sizeEnd = { 0, 50 },
        rate = { 0, 1000 },
    }

    for field, range in pairs(numericRanges) do
        if not finiteNumber(layer[field], range[1], range[2]) then
            return nil, "Invalid numeric field: " .. field
        end
    end

    if layer.emitCount < 1 then
        return nil, "emitCount must never be zero"
    end

    local clean = {}
    for key, value in pairs(layer) do
        clean[key] = value
    end
    clean.textureId = textureId
    return clean
end

local function validateResponse(data, requestedElement, requestedQuality, textureLibrary)
    if type(data) ~= "table" then
        return nil, "Response is not a table"
    end
    if data.element ~= requestedElement or data.quality ~= requestedQuality then
        return nil, "Element or quality does not match request"
    end
    if data.style ~= "Anime Stylized" then
        return nil, "Unexpected style"
    end
    if type(data.skills) ~= "table" or #data.skills ~= 6 then
        return nil, "Expected exactly six skills"
    end

    local bySlot = {}
    for _, skill in ipairs(data.skills) do
        if type(skill) ~= "table" or not SLOT_SET[skill.slot] or bySlot[skill.slot] then
            return nil, "Invalid or duplicate skill slot"
        end
        bySlot[skill.slot] = skill
    end

    local cleanSkills = {}
    for _, slot in ipairs(SLOTS) do
        local skill = bySlot[slot]
        if not skill then
            return nil, "Missing skill slot " .. slot
        end
        if type(skill.name) ~= "string" or #skill.name < 1 or #skill.name > 48 then
            return nil, "Invalid skill name"
        end
        if type(skill.effectType) ~= "string" or #skill.effectType < 1 or #skill.effectType > 40 then
            return nil, "Invalid effectType"
        end
        if not finiteNumber(skill.damage, 0, 500) or not finiteNumber(skill.cooldown, 0.25, 120) then
            return nil, "Invalid skill damage or cooldown"
        end
        if not isHexColor(skill.primaryColor) or not isHexColor(skill.secondaryColor) then
            return nil, "Invalid skill colors"
        end
        if type(skill.layers) ~= "table" or #skill.layers ~= 10 then
            return nil, "Each skill must contain exactly ten layers"
        end

        local cleanLayers = {}
        for index = 1, 10 do
            local cleanLayer, layerError = validateLayer(skill.layers[index], textureLibrary)
            if not cleanLayer then
                return nil, layerError
            end
            cleanLayers[index] = cleanLayer
        end

        table.insert(cleanSkills, {
            slot = slot,
            name = skill.name,
            effectType = skill.effectType,
            damage = skill.damage,
            cooldown = skill.cooldown,
            primaryColor = skill.primaryColor,
            secondaryColor = skill.secondaryColor,
            layers = cleanLayers,
        })
    end

    return {
        element = requestedElement,
        category = type(data.category) == "string" and string.sub(data.category, 1, 48) or "Original VFX",
        style = "Anime Stylized",
        quality = requestedQuality,
        skills = cleanSkills,
    }
end

function Bridge.new(config)
    assert(type(config) == "table", "Bridge.new requires a config table")
    assert(type(config.TextureLibrary) == "table", "Pass the existing TextureLibrary module")
    assert(type(config.TextureLibrary.Verified) == "table", "TextureLibrary.Verified must be a table")

    local self = setmetatable({}, Bridge)
    self.HttpService = config.HttpService or HttpService
    self.Endpoint = config.Endpoint or ENDPOINT
    self.TextureLibrary = config.TextureLibrary
    self.Fallback = config.Fallback
    self.Cooldown = config.Cooldown or PLAYER_COOLDOWN
    self.Timeout = config.Timeout or REQUEST_TIMEOUT
    self.LastRequest = {}
    self.InFlight = {}
    return self
end

function Bridge:Generate(player, payload)
    if not player or type(player.UserId) ~= "number" then
        return safeFallback(self, payload, "Invalid player")
    end
    if type(payload) ~= "table" or (payload.element ~= nil and not ELEMENTS[payload.element]) or not QUALITIES[payload.quality] then
        return safeFallback(self, payload, "Invalid element or quality")
    end

    local prompt = type(payload.prompt) == "string" and payload.prompt or ""
    prompt = string.sub(prompt, 1, MAX_PROMPT_LENGTH)
    local userId = player.UserId
    local now = os.clock()

    if self.InFlight[userId] then
        return safeFallback(self, payload, "A generation request is already running")
    end
    if now - (self.LastRequest[userId] or 0) < self.Cooldown then
        return safeFallback(self, payload, "Please wait before generating again")
    end

    self.LastRequest[userId] = now
    self.InFlight[userId] = true

    local body = self.HttpService:JSONEncode({
        element = payload.element or "AUTO",
        quality = payload.quality,
        prompt = prompt,
        provider = payload.provider == "DEEPSEEK" and "DEEPSEEK" or "AUTO",
    })

    local ok, response = requestWithTimeout(self.HttpService, {
        Url = self.Endpoint,
        Method = "POST",
        Headers = {
            ["Content-Type"] = "application/json",
        },
        Body = body,
    }, self.Timeout)

    self.InFlight[userId] = nil

    if not ok then
        return safeFallback(self, payload, tostring(response))
    end
    if type(response) ~= "table" or response.Success ~= true or response.StatusCode ~= 200 then
        local status = type(response) == "table" and tostring(response.StatusCode) or "unknown"
        local reason = "Worker HTTP error: " .. status
        if type(response) == "table" and type(response.Body) == "string" then
            local bodyOk, bodyData = pcall(function() return self.HttpService:JSONDecode(response.Body) end)
            if bodyOk and type(bodyData) == "table" then
                if type(bodyData.error) == "string" then reason = bodyData.error end
                if type(bodyData.detail) == "string" then reason = reason .. ": " .. bodyData.detail end
            end
        end
        return safeFallback(self, payload, reason)
    end

    local decodedOk, decoded = pcall(function()
        return self.HttpService:JSONDecode(response.Body)
    end)
    if not decodedOk then
        return safeFallback(self, payload, "Worker returned invalid JSON")
    end

    local clean, validationError = validateResponse(decoded, payload.element or "AUTO", payload.quality, self.TextureLibrary)
    if not clean then
        return safeFallback(self, payload, validationError)
    end
    local providerUsed = decoded.providerUsed == "deepseek" and "deepseek" or "cloudflare"
    return clean, providerUsed
end

function Bridge:ForgetPlayer(player)
    if player then
        self.LastRequest[player.UserId] = nil
        self.InFlight[player.UserId] = nil
    end
end

return Bridge