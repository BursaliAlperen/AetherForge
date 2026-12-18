-- AetherForge Cloudflare Workers AI bridge (ServerScriptService)
-- No Gemini key. Workers AI runs remotely on Cloudflare via the AI binding.
local HttpService=game:GetService("HttpService")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Players=game:GetService("Players")
local MANIFEST_URL="https://raw.githubusercontent.com/BursaliAlperen/AetherForge/main/roblox/manifest.json"
local AI_ENDPOINT="https://aetherforge-ai.oraa.workers.dev/v1/generate"
local CACHE_SECONDS=60
local cached,cachedAt=nil,0
local requestTimes={}
local folder=ReplicatedStorage:FindFirstChild("AetherForge") or Instance.new("Folder")
folder.Name="AetherForge"; folder.Parent=ReplicatedStorage
local function remote(name)
 local r=folder:FindFirstChild(name)
 if not r then r=Instance.new("RemoteFunction"); r.Name=name; r.Parent=folder end
 return r
end
local fetchManifest=remote("FetchManifest")
local generate=remote("GenerateVFX")
local function manifest()
 if cached and os.clock()-cachedAt<CACHE_SECONDS then return cached end
 local ok,body=pcall(function() return HttpService:GetAsync(MANIFEST_URL,true) end)
 if not ok then return cached or {ok=false,error="Manifest fetch failed"} end
 local decoded,data=pcall(function() return HttpService:JSONDecode(body) end)
 if not decoded or type(data)~="table" or data.schema~="aetherforge.roblox.v1" then return cached or {ok=false,error="Manifest schema invalid"} end
 cached,cachedAt=data,os.clock(); return data
end
fetchManifest.OnServerInvoke=function() return manifest() end
local ALLOWED={Auto=true,Beam=true,Crater=true,Fireball=true,Shockwave=true,["Flame Rain"]=true,Aura=true,Slash=true,Explosion=true,Meteor=true,["Magic Circle"]=true}
generate.OnServerInvoke=function(player,prompt,selectedType,mode,options)
 if type(prompt)~="string" or #prompt<3 or #prompt>700 then return {ok=false,error="Prompt must be 3–700 characters"} end
 local now=os.clock()
 if now-(requestTimes[player.UserId] or 0)<5 then return {ok=false,error="Wait 5 seconds between generations"} end
 requestTimes[player.UserId]=now
 local ok,response=pcall(function()
  return HttpService:RequestAsync({Url=AI_ENDPOINT,Method="POST",Headers={["Content-Type"]="application/json"},Body=HttpService:JSONEncode({prompt=prompt,selectedType=ALLOWED[selectedType] and selectedType or "Auto",mode=mode=="improve" and "improve" or "generate",style=type(options)=="table" and tostring(options.style or "Anime Sprite") or "Anime Sprite",quality=type(options)=="table" and tostring(options.quality or "Ultra") or "Ultra",textureMode=type(options)=="table" and tostring(options.textureMode or "Auto Best") or "Auto Best",previousSpec=type(options)=="table" and options.previousSpec or nil,modelPreference=type(options)=="table" and tostring(options.modelPreference or "") or nil,conversation=type(options)=="table" and options.conversation or nil})})
 end)
 if not ok or not response.Success then warn("[AetherForge] Workers AI request failed",ok and response.StatusCode or response); return {ok=false,error="Cloudflare Workers AI HTTP "..tostring(response.StatusCode or "request error")..": "..string.sub(tostring(response.Body or response),1,260)} end
 local parsed,data=pcall(function() return HttpService:JSONDecode(response.Body) end)
 if not parsed or type(data)~="table" or data.ok~=true or type(data.spec)~="table" then return {ok=false,error=type(data)=="table" and data.error or "Invalid AI response"} end
 local spec=data.spec
 if not ALLOWED[spec.effectType] or spec.effectType=="Auto" then spec.effectType=type(data.detectedType)=="string" and data.detectedType or "Fireball" end
 if type(spec.layers)~="table" or #spec.layers<3 then return {ok=false,error="AI did not return enough particle layers. Try Improve."} end
 return {ok=true,provider="Cloudflare Workers AI",model=data.model,spec=spec}
end
Players.PlayerRemoving:Connect(function(p) requestTimes[p.UserId]=nil end)
print("[AetherForge] Cloudflare Workers AI bridge ready.")
