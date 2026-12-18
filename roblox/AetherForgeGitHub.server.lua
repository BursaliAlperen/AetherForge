-- AetherForge GitHub Bridge (ServerScriptService)
-- Fetches DATA from GitHub. It never downloads or executes remote Luau.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MANIFEST_URL = "https://raw.githubusercontent.com/BursaliAlperen/AetherForge/main/roblox/manifest.json"
local CACHE_SECONDS = 60
local cached, cachedAt = nil, 0

local folder = ReplicatedStorage:FindFirstChild("AetherForge")
if not folder then
    folder = Instance.new("Folder")
    folder.Name = "AetherForge"
    folder.Parent = ReplicatedStorage
end

local fetch = folder:FindFirstChild("FetchManifest")
if not fetch then
    fetch = Instance.new("RemoteFunction")
    fetch.Name = "FetchManifest"
    fetch.Parent = folder
end

local function getManifest()
    if cached and os.clock() - cachedAt < CACHE_SECONDS then
        return cached
    end

    local ok, body = pcall(function()
        return HttpService:GetAsync(MANIFEST_URL, true)
    end)
    if not ok then
        warn("[AetherForge] GitHub fetch failed:", body)
        return cached or { ok = false, error = "GitHub manifest unavailable" }
    end

    local decodedOk, data = pcall(function()
        return HttpService:JSONDecode(body)
    end)
    if not decodedOk or type(data) ~= "table" or data.schema ~= "aetherforge.roblox.v1" then
        warn("[AetherForge] Invalid manifest schema")
        return cached or { ok = false, error = "Invalid manifest" }
    end

    cached = data
    cachedAt = os.clock()
    return cached
end

fetch.OnServerInvoke = function(player)
    -- Keep the payload small and data-only; never return secrets or executable source.
    return getManifest()
end

print("[AetherForge] GitHub bridge ready. Enable HTTP Requests in Experience Settings.")
