# AzurLua-Jenga

**搭建必定成功** · `puzzle.jenga` **0.1.0** · Author **horizon8964** · [MIT](LICENSE)

## 安装与使用

1. Install the separate [AzurLua loader](https://github.com/horizon8964/AzurLua/releases/latest), version 0.2.12+; 0.2.14 is recommended.
2. Download `puzzle.jenga-0.1.0.zip` from this repository's [Releases](https://github.com/horizon8964/AzurLua-Jenga/releases/latest), import it in the EXE manager, and enable it. Imports start disabled.
3. Enter the totem building minigame and click the mouse normally.

**没有 F9 快捷键，也不会自动搭建或自动点击。** The current piece is aligned to the native placement origin and the active game's placement threshold is adjusted. The game still performs placement, scoring and settlement; the mod does not directly set a total score or call reward interfaces. Leaving the minigame or disabling the module restores owned movement and scoring parameters while preserving external changes.

Manual placement without MISS was confirmed in game. The module is scoped to the current minigame page and waits for the world before accessing game Lua. Only the current Chinese client has been verified.

## Tests and packaging

```powershell
powershell -ExecutionPolicy Bypass -File .\test.ps1 -LoaderRoot ..\AzurLua
python tools/package.py --output release
```

The loader source supplies the test VM. This repository contains only this module, tests and documentation; no game assets or personal data.
