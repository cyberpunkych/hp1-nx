# Flipendo documentation

Flipendo covers both of KnowWonder's Harry Potter games: HP1 (Philosopher's Stone) runs today, HP2 (Chamber of
Secrets) is being ported onto the same engine. The documents below say when something applies to only one of them.

## Playing

| Document | What's in it |
|---|---|
| [troubleshooting.md](troubleshooting.md) | where the game files are expected, what the error messages mean |

## Modding

| Document | What's in it |
|---|---|
| [modding.md](modding.md) | the built-in mods, writing your own, where modding is going |
| [debug-tools.md](debug-tools.md) | environment variables to script input, dump and trace actors, call script functions; starting a level with `--level`; crash reports, the script debugger |

## Developing

| Document | What's in it |
|---|---|
| [development.md](development.md) | code layout, ground rules, reference material, debug tools, tests and CI |
| [one-engine.md](one-engine.md) | how code is split between `src/knowwonder/` (both games), `src/hp1/` and `src/hp2/` so that no behaviour exists twice |
| [engine-hooks.md](engine-hooks.md) | how Flipendo patches SurrealEngine, the patch set, every hook by file, updating SurrealEngine |
| [SOURCE_AUDIT.md](SOURCE_AUDIT.md) | Switch 2 port: source audit of Flipendo + SurrealEngine |
| [DEPENDENCIES.md](DEPENDENCIES.md) | Switch 2 port: dependency matrix vs ounce-devkit |
| [VULKAN_COMPATIBILITY.md](VULKAN_COMPATIBILITY.md) | Switch 2 port: SurrealGPU Vulkan vs OunceVK headers |
| [PLATFORM_ADAPTATION.md](PLATFORM_ADAPTATION.md) | Switch 2 port: window, FS, audio, CMake adaptation |
| [PORTING_ROADMAP.md](PORTING_ROADMAP.md) | Switch 2 port: milestones and acceptance |
| [PK3_PACKAGING.md](PK3_PACKAGING.md) | Switch 2 port: host zipdir and SurrealEngine.pk3 |
| [NRO_PACKAGING.md](NRO_PACKAGING.md) | Switch 2 port: elf2nro deploy package |

## How the games work

[re/](re/README.md): what was learned from the games' binaries and scripts.

- [re/engine/](re/README.md#knowwonders-engine-engine): KnowWonder's engine, shared by both games (animation,
  particles, lighting, collision, physics, the script VM, save games, ...), each note with what differs in HP2.
- [re/hp1/](re/README.md#harry-potter-1-hp1) and [re/hp2/](re/README.md#harry-potter-2-hp2): what only one game has.

## Elsewhere in the repository

- [`README.md`](../README.md): for players. What Flipendo is, screenshots, how to play, extras, community.
- [`CONTRIBUTING.md`](../CONTRIBUTING.md): for contributors. Ways to help, building, developer flags, ground rules.
- [`CLAUDE.md`](../CLAUDE.md): the project rules, written for AI assistants but binding for everyone.
- [`images/`](../images/): [`branding/`](../images/branding/) (logo and icon). Gameplay screenshots are not shipped in this Switch 2 tree.
