# Roblox Studio GitHub integration

## Add exactly two scripts

1. Create a **Script** in `ServerScriptService` named `AetherForgeGitHub.server.lua` and paste the contents of [AetherForgeGitHub.server.lua](../roblox/AetherForgeGitHub.server.lua).
2. Create a **LocalScript** in `StarterPlayer > StarterPlayerScripts` named `AetherForgeGitHub.client.lua` and paste [AetherForgeGitHub.client.lua](../roblox/AetherForgeGitHub.client.lua).

Then open **File > Experience Settings > Security** and enable **Allow HTTP Requests**. Publish/run the experience and inspect Output. The client displays a small GitHub connection indicator.

## What is fetched

The server downloads only `roblox/manifest.json` from this repository's raw GitHub URL, validates its schema, caches it for 60 seconds, and returns the data through a RemoteFunction. The LocalScript never makes HTTP requests.

## Important security / platform boundary

This integration fetches JSON data, not executable Luau. A normal Roblox experience cannot safely download arbitrary Luau from GitHub and execute it. Put trusted runtime code in the place's Scripts/ModuleScripts; use GitHub for versioned data/configuration and source distribution. Keep AI provider credentials on a trusted backend, never in either Roblox script.

## Current status

The bridge is a starter integration and connection indicator. The manifest currently defines texture categories but has **zero verified asset entries**; it does not pretend the 1,000+ texture library is populated. Homestead is marked unconfigured until a documented API endpoint and credentials are supplied to the backend.
