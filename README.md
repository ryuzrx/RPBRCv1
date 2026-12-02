# RPBRCv1

Executor loadstring menu for Roblox. Rayfield interface, monochrome theme.

## Usage

Run the loader in your executor:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/ryuzrx/RPBRCv1/main/loader.lua"))()
```

The loader pins the current commit, downloads `RPBRCv1.lua`, verifies it
compiles, caches it to `rpbrc/RPBRCv1.lua`, and falls back to the cache when
GitHub is unreachable.

## Files

| file | role |
|---|---|
| `loader.lua` | entry point — download, verify, cache, run |
| `RPBRCv1.lua` | the menu itself |

## Features

- **Visuals** — ESP (box / name / health / distance / tracer / chams), bed ESP,
  bed alarm, target HUD, FOV ring, watermark, fullbright, FPS boost, monochrome grade
- **Combat** — aim assist (FOV, smoothing, part select, visible-only), triggerbot,
  auto clicker, killaura
- **Movement** — speed, jump power, fly, infinite jump, no fall, noclip, anti-knockback
- **Utility** — anti-AFK, auto tool, freecam, hitbox expander, nuker, bed nuker,
  HWID view/spoof, local GUI detector, clean unload
- **Players** — live list, select, spectate

## Notes

- Needs an executor with `Drawing`, `loadstring`, and `writefile`. Rayfield is
  fetched at runtime from `sirius.menu`, so first load needs network.
- The interface toggle key is Rayfield's; rebind it in the settings panel.
- `Unload RPBRC` in the Settings tab restores movement, lighting, and removes
  every drawing object.
