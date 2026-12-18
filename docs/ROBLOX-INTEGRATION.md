# Roblox Integration

## Copy/paste workflow
AetherForge produces Luau source text. Create a ModuleScript in Roblox Studio, paste the generated code, and require it locally.

```lua
local AbilityModule = require(script.Parent:WaitForChild("AbilityModule"))
-- Use the exact API documented at the top of the generated ModuleScript.
```

## Runtime limitation
Do not execute downloaded GitHub source text using HttpService and `loadstring`. Standard Roblox experiences do not support unrestricted dynamic Luau execution. HttpService can fetch text, but fetching source does not make it executable.

Use GitHub for AetherForge source control and hosting. Copy generated code into the Roblox place and use local `require()`.

## Responsibility split
- **Server Script:** damage, cooldown validation, range checks, hit detection, and anti-exploit rules.
- **LocalScript:** camera shake, local particles, screen effects, and cosmetic presentation.
- **ModuleScript:** reusable ability implementation and configuration, with server/client requirements documented.

Never trust client-reported damage, target validity, or cooldown completion.
