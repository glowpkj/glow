# Glow

Reusable Roblox Lua frontend and modular project base.

## Structure

- `loader.lua` — loads the reusable frontend only.
- `library/ui.lua` — Glow UI V5: rounded window, drag handle, minimize, maximize, close and animations.
- `games/` — reserved for future game-specific modules.

## Load

Run `loader.lua` in a compatible Roblox Lua environment that supports `game:HttpGet` and `loadstring`.

The loader fetches the latest frontend from the repository's `main` branch.

## Current state

The Volleyball 4.2-specific features have been removed. The repository currently contains only the generic Glow frontend, ready for a new game module.
