-- AetherForge GitHub + Gemini Bridge (ServerScriptService)
-- GitHub provides data only. Gemini returns validated JSON design data, never executable Luau.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MANIFEST_URL = "https://raw.githubusercontent.com/BursaliAlperen/AetherForge/main/roblox/manifest.json"
-- Deploy cloudflare/worker.js, then replace these two values.
local AI_ENDPOINT = "https://YOUR-WORKER.workers.dev/v1/generate"
local BRIDGE_TOKEN = "REPLACE_WITH_THE_SAME_RANDOM_SECRET_AS_AETHERFORGE_BRIDGE_TOKEN"
local CACHE_SECONDS = 60
local cached, cachedAt = nil, 0
local requestTimes = {}

local folder = ReplicatedStorage:FindFirstChild("AetherForge")
if not folder then
    folder = Instance.new("Folder")
    folder.Name = "AetherForge"
    folder.Parent = ReplicatedStorage
end

local function getRemote(name)
    local remote = folder:FindFirstChild(name)
    if not remote then
        remote = Instance.new("RemoteFunction")
        remote.Name = name
        remote.Parent = folder
    end
    return remote
end

local fetch = getRemote("FetchManifest")
local generate = getRemote("GenerateVFX")

local function getManifest()
    if cached and os.clock() - cachedAt < CACHE_SECONDS then return cached end
    local ok, body = pcall(function() return HttpService:GetAsync(MANIFEST_URL, true) end)
    if not ok then
        warn("[AetherForge] GitHub fetch failed:", body)
        return cached or { ok = false, error = "GitHub manifest unavailable" }
    end
    local decodedOk, data = pcall(function() return HttpService:JSONDecode(body) end)
    if not decodedOk or type(data) ~= "table" or data.schema ~= "aetherforge.roblox.v1" then
        warn("[AetherForge] Invalid manifest schema")
        return cached or { ok = false, error = "Invalid manifest" }
    end
    cached, cachedAt = data, os.clock()
    return cached
end

fetch.OnServerInvoke = function()
    return getManifest()
end

local ALLOWED_TYPES = {
    Beam = true, Crater = true, Fireball = true,
    Shockwave = true, ["Flame Rain"] = true, Aura = true
}

generate.OnServerInvoke = function(player, prompt, selectedType)
    if type(prompt) ~= "string" or #prompt < 3 or #prompt > 500 then
        return { ok = false, error = "Prompt must be 3–500 characters." }
    end
    local now = os.clock()
    local previous = requestTimes[player.UserId] or 0
    if now - previous < 8 then
        return { ok = false, error = "Please wait before generating again." }
    end
    requestTimes[player.UserId] = now
    if AI_ENDPOINT:find("YOUR%-WORKER") or BRIDGE_TOKEN:find("REPLACE_WITH") then
        return { ok = false, error = "Gemini gateway is not configured yet. Deploy the Cloudflare Worker and set its URL/token." }
    end

    local requestOk, response = pcall(function()
        return HttpService:RequestAsync({
            Url = AI_ENDPOINT,
            Method = "POST",
            Headers = {
                ["Content-Type"] = "application/json",
                ["x-aetherforge-token"] = BRIDGE_TOKEN
            },
            Body = HttpService:JSONEncode({
                prompt = prompt,
                selectedType = ALLOWED_TYPES[selectedType] and selectedType or "Fireball"
            })
        })
    end)
    if not requestOk or not response.Success then
        warn("[AetherForge] Gemini gateway request failed:", requestOk and response.StatusCode or response)
        return { ok = false, error = "Gemini gateway request failed. Check Worker deployment and secrets." }
    end

    local decodeOk, data = pcall(function() return HttpService:JSONDecode(response.Body) end)
    if not decodeOk or type(data) ~= "table" or data.ok ~= true or type(data.spec) ~= "table" then
        return { ok = false, error = (type(data) == "table" and data.error) or "Invalid AI response." }
    end

    local spec = data.spec
    if not ALLOWED_TYPES[spec.effectType] then spec.effectType = selectedType end
    if type(spec.colorRGB) ~= "table" or #spec.colorRGB ~= 3 then spec.colorRGB = {255, 105, 35} end
    for i = 1, 3 do spec.colorRGB[i] = math.clamp(tonumber(spec.colorRGB[i]) or 0, 0, 255) end
    spec.scale = math.clamp(tonumber(spec.scale) or 1, 0.25, 4)
    spec.particleCount = math.clamp(math.floor(tonumber(spec.particleCount) or 30), 8, 80)
    return { ok = true, provider = "Google Gemini", model = data.model, spec = spec }
end

game:GetService("Players").PlayerRemoving:Connect(function(player)
    requestTimes[player.UserId] = nil
end)

print("[AetherForge] GitHub manifest + Gemini bridge ready. Enable HTTP Requests in Experience Settings.")
