const $=id=>document.getElementById(id);
let element="Flame", output="";
$("elements").addEventListener("click",e=>{const b=e.target.closest("[data-el]");if(!b)return;element=b.dataset.el;document.querySelectorAll("[data-el]").forEach(x=>x.classList.toggle("active",x===b));});
const names={Flame:["Flame Rain","Inferno Burst","Blazing Spear","Solar Detonation","Phoenix Break"],Ice:["Glacier Lance","Frost Nova","Crystal Prison","Avalanche","Absolute Zero"],Water:["Tidal Crash","Aqua Lance","Riptide","Ocean Breaker","Leviathan Surge"],Electric:["Thunderclap","Volt Rush","Lightning Cage","Storm Spear","Raijin Burst"],Wind:["Cyclone","Gale Cutter","Sky Break","Tempest","Wind Breaker"],Shadow:["Umbral Fang","Nightfall","Abyssal Grasp","Dark Horizon","Eclipse"],Light:["Radiant Spear","Dawn Pulse","Halo Break","Heaven's Fall","Divine Burst"]};
const colors={Flame:["255,105,45","255,205,85"],Ice:["95,195,255","225,250,255"],Water:["30,135,255","115,235,255"],Electric:["255,225,65","180,240,255"],Wind:["95,225,180","220,255,240"],Shadow:["105,75,160","200,90,220"],Light:["255,225,130","255,255,240"]};
function build(){const concept=$("concept").value.trim().replace(/[\r\n"]/g," ").slice(0,160);if(!concept){$("status").textContent="Enter an ability concept";return "";}const texture=$("texture").value.trim();if(texture&&!/^rbxassetid:\/\/\d+$/.test(texture)){$("status").textContent="Use rbxassetid:// followed by digits";return "";}const count=Number($("count").value),palette=colors[element],skillRows=names[element].slice(0,count).map((n,i)=>'\t\t["Skill'+(i+1)+'"] = {Name="'+n+'", Cooldown='+(5+i*2)+', Radius='+(10+i*3)+', Scale='+(1+i*.15).toFixed(2)+'},').join("\n");
return `-- AETHERFORGE | ${element.toUpperCase()} MODULE
-- Concept: ${concept}
-- Profile: ${$("intensity").value}
-- Paste this complete source into ONE ModuleScript.
-- Server-side only: validate all gameplay decisions on the server.

local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Module = {}

local CONFIG = {
  Element = "${element}",
  Primary = Color3.fromRGB(${palette[0]}),
  Secondary = Color3.fromRGB(${palette[1]}),
  TextureId = "${texture}",
  Skills = {
${skillRows}
  },
}

local cooldowns = {}

local function getRoot(character)
  if not character or not character:IsA("Model") then return nil end
  return character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Torso")
end

local function burst(position, radius, scale)
  local part = Instance.new("Part")
  part.Name = "AetherForge_${element}_Burst"
  part.Shape = Enum.PartType.Ball
  part.Material = Enum.Material.Neon
  part.Color = CONFIG.Primary
  part.Transparency = 0.15
  part.Size = Vector3.one * math.max(0.5, scale)
  part.CFrame = CFrame.new(position)
  part.Anchored = true
  part.CanCollide = false
  part.CanTouch = false
  part.CanQuery = false
  part.CastShadow = false
  part.Parent = workspace
  TweenService:Create(part, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
    Size = Vector3.one * radius,
    Transparency = 1,
  }):Play()
  Debris:AddItem(part, 2)
end

function Module.Cast(player, character, skillKey, targetPosition)
  if typeof(player) ~= "Instance" or not player:IsA("Player") then return false, "Invalid player" end
  if typeof(targetPosition) ~= "Vector3" then return false, "Invalid target position" end
  local skill = CONFIG.Skills[skillKey]
  if not skill then return false, "Unknown skill key" end
  local root = getRoot(character)
  if not root then return false, "Character root missing" end
  if (targetPosition - root.Position).Magnitude > 150 then return false, "Out of range" end
  local now = os.clock()
  cooldowns[player.UserId] = cooldowns[player.UserId] or {}
  local last = cooldowns[player.UserId][skillKey] or 0
  if now - last < skill.Cooldown then return false, "Cooldown" end
  cooldowns[player.UserId][skillKey] = now
  burst(targetPosition, skill.Radius, skill.Scale)
  return true
end

function Module.GetConfig()
  return table.clone(CONFIG)
end

function Module.CleanupPlayer(player)
  if player then cooldowns[player.UserId] = nil end
end

return Module
`;}
$("generate").addEventListener("click",()=>{output=build();if(!output)return;$("code").textContent=output;$("empty").hidden=true;$("codebox").hidden=false;$("copy").disabled=false;$("status").textContent="● ModuleScript generated · "+element;});
$("copy").addEventListener("click",async()=>{if(!output)return;try{await navigator.clipboard.writeText(output);$("copy").textContent="Copied ✓";$("status").textContent="● Copied to clipboard";setTimeout(()=>$("copy").textContent="Copy code",1500);}catch{$("status").textContent="Select the code and copy manually";}});
