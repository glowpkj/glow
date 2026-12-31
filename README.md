# Glow

Modular client-side Lua project for **Roblox Volleyball 4.2**.

## Structure

- `loader.lua` — entry point; downloads and starts the modules.
- `library/ui.lua` — reusable frontend (window, tabs, buttons and toggles).
- `games/volleyball42.lua` — game-specific actions.

## Load

Run the contents of `loader.lua` in a compatible Roblox Lua environment that supports `game:HttpGet` and `loadstring`.

The loader fetches the other files from the repository's `main` branch, so updates to the library and game module are picked up on the next execution.

## Current functionality

- Opens the Glow UI.
- Locates `PlayerScripts.CharacterScript.CharacterActions`.
- Calls the game's `CharacterActions:Jump()` action from the **Testar pulo** button.
- Includes a module diagnostic button.

## Development notes

Keep reusable UI code inside `library/` and game-specific logic inside `games/`. Add new game features to the game module rather than growing the loader.

Auto Shiftlock is intentionally not implemented yet; its exact game-side behavior needs to be mapped before adding it.
