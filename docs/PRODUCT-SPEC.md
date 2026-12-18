# Product Specification

## Core experience
A user describes an anime-style Roblox ability (for example, "Flame Rain"). AetherForge returns one complete, copy-ready Luau ModuleScript containing a cohesive skill set.

## Output contract
- Exactly one ModuleScript source output per generated set.
- Clear public API, configuration, and usage comments.
- No required model imports or downloadable project files.
- No fabricated Roblox asset IDs.
- Native effects by default; user-provided asset IDs are optional.
- Clean up temporary instances, tweens, and connections.

## Inputs
- Ability concept / theme.
- Element: Flame, Ice, Water, Electric, Wind, Shadow, or Light.
- Skill count (default 5).
- Optional user-provided texture and sound IDs.
- Optional cooldown and visual intensity.

## Quality bar
- Every skill has a distinct silhouette and timing, not just a recolor.
- Layer effects with intentional scale, transparency, color, and motion.
- Include defensive character/root checks.
- Keep damage and hit validation server-authoritative.
- Document client-only visual setup.
- Output readable, editable Luau.

## Milestones
1. Mobile-first generator interface.
2. Luau template and code-generation layer.
3. AI-backed generation endpoint with server-side credentials.
4. Luau validation and safe API checks.
5. Expanded element-specific effects and examples.
