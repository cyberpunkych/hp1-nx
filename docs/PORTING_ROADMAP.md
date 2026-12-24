# Porting roadmap — Flipendo to Switch 2

**Baseline:** `v1.11` / `3c73840f` + SurrealEngine `e679ce6f`  
**Audit complete:** 2026-12-22 Europe/Moscow  
**Playable NRO:** not claimed

Estimates below are **relative engineering size** (what must change), not calendar time.

---

## Milestones

### M0 — Audit and Linux reference (this work)

- **Acceptance:** pins recorded; docs written; Linux `SurrealEngine` + 50 unit tests + `check_repo`; cross-compile blocker inventory; bundle.
- **Risk:** low (done).
- **Artifacts:** `docs/SOURCE_AUDIT.md`, `DEPENDENCIES.md`, `VULKAN_COMPATIBILITY.md`, `PLATFORM_ADAPTATION.md`, `BUILD_LOG.md`, this file, `PORTING_STATUS.md`.
- **Git:** tag `linux-reference-build` on the audit commit.

### M1 — Switch CMake + compile without desktop libs

- **Work:** `NINTENDO_SWITCH` CMake branch; stop compiling X11; stub/replace fontconfig, gio, Discord `sys/un.h`; host `zipdir` for pk3; keep Vulkan/OpenAL/C++20.
- **Acceptance:** `SurrealEngine` AArch64 objects compile with ounce-devkit; `FlipendoTests` links if feasible; no `-lasound/-lX11` on the link line.
- **Risk:** medium — SurrealWidgets UNIX assumptions; `std::filesystem` on newlib (compiled in feasibility, still needs runtime FS).
- **Size:** CMake + a handful of `#ifdef` / replacement TUs. Submodule changes only via Flipendo patches.
- **Checkpoint:** tag `switch2-compiles`.

### M2 — NWindow + OunceVK present probe

- **Work:** SurrealWidgets Switch backend; `VK_USE_PLATFORM_VI_NN`; `volkInitializeCustom`; link `-lvulkan -lnx`. Optional: tiny probe that clears via Flipendo’s swapchain path **or** proves `VulkanRenderDevice` constructs.
- **Acceptance:** NRO starts, creates VI surface + swapchain, presents a clear or engine clear **without** game packages. Query and log bindless / mirror-clamp / D32 / BC features.
- **Risk:** **high** — device may lack descriptor indexing; volk/static ICD; docked/handheld resize.
- **Size:** one new backend + Vulkan loader change. Depends on M1.
- **Checkpoint:** tag `switch2-vulkan-present`.

### M3 — Input, audio, paths, pk3

- **Work:** pad → `GameWindowHost` keys/mouse; OpenAL init; SD paths for pk3, settings, saves; `--autolaunch sdmc:/…`.
- **Acceptance:** NRO reaches “no known game found” or loads a **user-supplied** HP folder far enough to log Vulkan device + OpenAL; unit tests still pass on Linux.
- **Risk:** medium — menu pointer, `HOME`/`executable_path`, writable saves.
- **Checkpoint:** tag `switch2-engine-boot`.

### M4 — First playable loop (user assets)

- **Work:** HP1 main menu + one level with user files on SD; 60 FPS cap; skip Discord.
- **Acceptance:** hardware: menu navigable, level renders, audio audible, save/load one slot. No assets in git.
- **Risk:** high — RAM, shader compile time, texture formats, KnowWonder rendering paths.
- **Checkpoint:** tag `switch2-hp1-menu` then `switch2-first-level`.

### M5 — HP2 + polish

- **Work:** HP2 audio (Ogg/XA), both games’ detection hashes, docked resolution, suspend.
- **Acceptance:** both games boot from the same NRO with user folders.
- **Risk:** medium after M4.
- **Checkpoint:** tag `switch2-rc`.

---

## Out of scope until asked

- SurrealEditor / SurrealDebugger on device
- Discord, desktop launcher chrome
- Pushing to GitHub Origin or SurrealEngine
- Shipping copyrighted game data

---

## Suggested next task

**M1:** add a Switch CMake/platform branch and make the existing sources compile under ounce-devkit **without** turning off Vulkan, OpenAL, or Flipendo gameplay code. Then M2 WSI/loader probe.
