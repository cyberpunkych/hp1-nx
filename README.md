# Flipendo for the original Nintendo Switch

This repository is the original Nintendo Switch port of [Flipendo](https://github.com/kroplabeskidu/flipendo), an open-source engine for KnowWonder's Harry Potter PC games, built on [SurrealEngine](https://github.com/dpjudas/SurrealEngine).

**You need your own copy of the game.** This repository and the release NRO contain no Harry Potter maps, packages, music, textures, movies, or other purchased game files.

Flipendo's own code is GPL-3.0. `src/engine/` is SurrealEngine (zlib). Harry Potter is a trademark of Warner Bros. Entertainment. Game data is copyright EA / KnowWonder and is not included.

The Switch 2 port is a separate repository: https://github.com/cyberpunkych/hp1-nx2

## What the release contains

A GitHub release for this port contains only:

| File | Purpose |
| --- | --- |
| `Flipendo-Switch.nro` | Playable homebrew binary. SHA-256 `50a6915aa93a4289cc4604c1dd71a6cd7963823617bcc441bff0861b65e36237` (31321391 bytes). Romfs inside the NRO holds original SurrealEngine UI resources (`SurrealEngine.pk3` and Noto fonts) and the copyright splash, not game data. |
| `SHA256SUMS` | Checksum of that NRO. |
| `README.md` | These instructions. |

Do not attach maps, packages, music, textures, movies, `HP.exe`, or a dumped game folder.

This NRO keeps the full HP1 dialogue clip through the last MPEG frame. Map load decodes and uploads the level's ambient sounds, so the first camera entry into an ambient radius does not stall the game thread. Logs stay off unless `Settings.json` sets `"SwitchLog": true`. The FPS counter and FPS graph stay hidden unless `Settings.json` sets `"ShowFpsCounter": true`. On launch it shows an English copyright splash that names cyberpunkych and https://github.com/cyberpunkych/hp1-nx. The splash stays until A is pressed and shows the prompt `Press A to continue`. That A starts the selected game. The homebrew icon is an original drawing of glasses, a lightning mark, a red stone, and an open book. Neither image uses purchased game art.

The copyright splash source is `tools/switch/release-art/copyright-splash.bmp`. The NRO icon source is `tools/switch2/release-art/nro-icon.jpg`.

Start this homebrew by holding R and launching a title. Album / applet mode cannot run the game.

## Supply your own game files

Copy the install folder from a PC copy of **Harry Potter and the Philosopher's / Sorcerer's Stone** (2001). The folder must contain at least:

```
HP/
  System/     HP.exe, *.u, *.ini, *.int
  Maps/       *.unr
  Textures/   *.utx
  Sounds/     *.uax
  Music/      *.umx
```

On the original Switch SD card, place that folder at:

```
sdmc:/switch/flipendo-nx/games/HP/
```

The engine looks up the folder from `Games.SearchList` in:

```
sdmc:/switch/flipendo-nx/SurrealEngine/Settings.json
```

If that file is missing, or `SearchList` is empty, the original Switch NRO uses exactly:

```json
"SearchList": ["sdmc:/switch/flipendo-nx/games/HP"]
```

A working example is in [`tools/switch/Settings.json.example`](tools/switch/Settings.json.example):

```json
{
  "Games": {
    "LastSelected": 0,
    "SearchList": ["sdmc:/switch/flipendo-nx/games/HP"]
  },
  "RenderDevice": {
    "Antialias": "MSAA4x",
    "Bloom": false,
    "BloomAmount": 128,
    "Gamma": "D3D9",
    "GammaCorrectScreenshots": false,
    "Hdr": false,
    "HdrScale": 128,
    "Light": "Normal",
    "Type": "Vulkan",
    "UseDebugLayer": false,
    "UseVSync": true
  },
  "ShowFpsCounter": false
}
```

If `Settings.json` is missing, the NRO creates it with `"ShowFpsCounter": false` and the default `SearchList`. The FPS counter and FPS graph stay hidden unless that field is `true`. A missing field is treated as `false`. A UTF-8 BOM on `Settings.json` is accepted, and `"ShowFpsCounter": true` is kept across launches.

Saves are written under `sdmc:/switch/flipendo-nx/games/HP/Save/`.

Log files stay off unless `Settings.json` has `"SwitchLog": true`. A missing `SwitchLog` field is treated as off. With the default, the NRO writes no `startup.log` and no `SE-Log-LastRun.txt`.

The FPS counter and FPS graph stay hidden by default. Set `"ShowFpsCounter": true` in `Settings.json` to show both. That value stays true after the next launch.

## Run the NRO on the original Switch

1. Copy `Flipendo-Switch.nro` to the SD card, for example `sdmc:/switch/Flipendo-Switch.nro`.
2. Copy your game files to `sdmc:/switch/flipendo-nx/games/HP/` as above.
3. Leave `sdmc:/switch/flipendo-nx/SurrealEngine/Settings.json` absent, or with an empty `SearchList`. The NRO then uses `"SearchList": ["sdmc:/switch/flipendo-nx/games/HP"]`.
4. Keep `sdmc:/switch/flipendo-nx/` writable for settings and saves.
5. Hold R, launch a title, and open Flipendo from that title's homebrew path if your loader uses one. The copyright splash stays up until you press A. That A starts the game.
6. Confirm the file hash before copying:

```sh
sha256sum Flipendo-Switch.nro
# 50a6915aa93a4289cc4604c1dd71a6cd7963823617bcc441bff0861b65e36237
```

Controls used on this port:

| Input | Action |
| --- | --- |
| Left stick | Move in game; move the menu cursor |
| Right stick | Look |
| ZR | Click / fire (same as left mouse) |
| A | Enter |
| B or Plus | Escape |
| L | Hold to run the game 2.5 times as fast |
| Touch screen | Move the cursor and hold click |

The FPS counter and FPS graph stay hidden by default. Set `"ShowFpsCounter": true` in `Settings.json` to show both. That value stays true after the next launch.

## Build

You need:

- Git
- Docker
- The public `devkitpro/devkita64` image. This repository uses `devkitpro/devkita64:20260219`.
- `third_party/turbo-switch-vulkan/lib/libvulkan.a`. That archive is about 118 MB, above GitHub's file limit, so it is not in this repository. Place the matching Turbo Switch Vulkan library at that path before building. The published NRO already contains the linked result.

Clone with the SurrealEngine submodule, then build:

```sh
git clone --recursive https://github.com/cyberpunkych/hp1-nx.git
cd hp1-nx
bash tools/switch/build-switch.sh
```

`tools/switch/build-switch.sh`:

1. Resets the pinned SurrealEngine submodule and applies `src/surreal-patches/`.
2. Applies the original Switch overlay in `tools/switch/apply-switch1-overlay.sh`.
3. Cross-compiles inside `devkitpro/devkita64`.
4. Packs original SurrealEngine UI resources into `SurrealEngine.pk3`.
5. Writes `dist/switch/Flipendo-Switch.nro`.

Do not commit game files. `.gitignore` already rejects `*.u`, `*.unr`, `*.utx`, `*.uax`, `*.umx`, and `*.usa`.

## Source layout

| Path | Role |
| --- | --- |
| `src/knowwonder/`, `src/hp1/`, `src/hp2/` | Flipendo game code |
| `src/engine/` | SurrealEngine submodule |
| `src/surreal-patches/` | Flipendo engine patches |
| `tools/switch/` | Original Switch NRO build scripts and copyright splash |
| `tools/switch2/release-art/nro-icon.jpg` | Original NRO icon |
| `docs/` | Desktop docs plus port notes |
