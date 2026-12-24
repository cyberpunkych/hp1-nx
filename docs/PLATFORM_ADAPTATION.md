# Platform adaptation — Flipendo on Switch 2 (kaiHEN / ounce-devkit)

**Baseline:** Flipendo `v1.11`, SurrealEngine `e679ce6f`  
**Target:** libounce + OunceVK, `.nro` via existing workspace samples’ packaging pattern  
**Constraint:** keep Vulkan, OpenAL, C++20, FlipendoTests, and both HP games’ code paths. Do not disable those to force a green compile.

---

## 1. What “platform” means in this tree

Flipendo has no `platforms/switch` directory. Platform code is:

1. **CMake OS branches** in `src/engine/CMakeLists.txt` and `SurrealWidgets/CMakeLists.txt`
2. **SurrealWidgets display backends** (Win32, Cocoa, X11, Wayland, SDL2, SDL3)
3. **UNIX file/path helpers** in `SurrealEngine/Utils/File.cpp`
4. **volk** dynamic Vulkan load

Switch 2 with `Switch2.cmake` sets `CMAKE_SYSTEM_NAME` to `NintendoSwitch` and `NINTENDO_SWITCH`. SurrealEngine’s CMake does **not** test those; it falls through to the generic UNIX `else()` branch (`-DUNIX`, `-lasound`, X11 widgets).

---

## 2. Adaptation map

| Concern | Current behaviour | Switch 2 adaptation |
| --- | --- | --- |
| CMake OS | WIN32 / APPLE / HAIKU / UNIX | New `NINTENDO_SWITCH` (or `__SWITCH2__`) branch: no X11, no ALSA, no dlopen assumptions; link `-lnx -lvulkan -lopenal` |
| Window | X11 default on this Linux build; SDL2 optional | New SurrealWidgets backend: one fullscreen `NWindow` (`nwindowGetDefault`), 1280×720 handheld / 1920×1080 docked via libounce operation mode |
| Vulkan surface | `vkCreateXlibSurfaceKHR` / SDL | `vkCreateViSurfaceNN` + `VK_USE_PLATFORM_VI_NN` (see vulkan-clear sample) |
| Present | Desktop swapchain + vsync setting | Same SurrealGPU swapchain once WSI exists; default 60 FPS cap already in Flipendo mods |
| Input | Keyboard/mouse; Joy only on SDL backends | Map libounce / SDL Switch pad to `IK_Joy*` **and** synthesize mouse/keys for menus (HP1 is mouse-heavy). Touch is optional later |
| Audio | OpenAL + music thread | `switch-openal-soft`; keep threads (`std::thread` compiled in feasibility build) |
| FS / saves | `HOME`, `/proc/self/exe`, cwd, game folder | SD paths: e.g. `sdmc:/switch/flipendo/` for NRO+pk3; game data beside it; saves next to game or in a writable user folder (`KWUserFolder`) |
| Resources | `SurrealEngine.pk3` | Ship pk3 next to NRO; `OS::executable_path` must not rely on `/proc/self/exe` |
| Fonts | fontconfig + GTK GSettings | Bundle DejaVu/Nimbus-equivalent TTF in pk3; point `OS::find_truetype_font` at it. Russian HP1 needs native fonts (`KWNativeFont.cpp`) |
| Launcher | Desktop SurrealWidgets UI | `--autolaunch` with a fixed game path is enough for first boot; full launcher later |
| Threads | pthreads | Keep |
| Memory | 64-bit AArch64, NEON | Feasibility compile already used `-mcpu=cortex-a78c+crypto`. Watch UE1 mmap-sized package loads vs homebrew RAM |
| Shared libs | `SurrealVideo` SHARED | Toolchain already converts to STATIC; keep LGPL source offer |
| zipdir | Host executable | Cross build must run an **x86_64** zipdir (or `cmake -E` / host tool) |
| Discord | UNIX socket thread | `#ifdef` stub when `sys/un.h` absent; default `--no-mod=discord` on Switch is acceptable (not gameplay) |
| Editor / debugger | Extra executables | Skip for NRO; keep compiling SurrealEngine + FlipendoTests |
| Network | IpDrv | HP games are offline; leave code, expect socket gaps later |

---

## 3. CMake work (first porting slice)

Add a Switch branch **without** removing Vulkan/OpenAL:

- Detect `NINTENDO_SWITCH` or `CMAKE_SYSTEM_NAME STREQUAL NintendoSwitch`
- SurrealWidgets: do **not** append `SURREALWIDGETS_X11_SOURCES`; do not `find_package(OpenGL)` desktop; enable a `switch` backend
- Skip `pkg_check_modules(DBUS)`, glib, fontconfig as **required**; widgets currently still compile UNIX `resourcedata_unix.cpp` which includes gio/fontconfig
- Engine link: `openal` yes, `asound` no, `dl` optional if volk is static
- `CMAKE_CROSSCOMPILING`: build or import host `zipdir`

`tools/apply_patches.sh` must still run before CMake so `flipendo.cmake` is included.

---

## 4. New files (planned, not written in this audit)

Suggested overlay, kept outside unrelated workspace projects:

- `src/engine/SurrealWidgets/src/window/switch/` — display backend (as a Flipendo patch if it touches the submodule)
- `cmake/switch2.cmake` or `tools/switch2/` — toolchain wrapper invoking Docker `ounce-devkit`
- `scripts/build-switch2.sh` — isolated `build-switch2/`, reuse image, no prune

Prefer Flipendo patches over editing SurrealEngine in place (`CLAUDE.md` rule). New backend files can live in Flipendo and be wired by patch.

---

## 5. Input design (HP1)

HP1 menus and spell gestures expect a pointer (`docs/re/engine/gestures.md`, `input.md`). A pad-only port needs:

- Left stick / right stick → move / look (improved-movement already strafes)
- Face buttons → keys the scripts already bind
- A cursor mode for the menu book (right stick or gyro later)

Do not drop mouse events from `GameWindowHost`; map pad to those callbacks.

---

## 6. What not to do

- Do not disable VulkanDrv to “get a compile”.
- Do not vendor commercial HP assets.
- Do not rebuild or prune `ounce-devkit:latest`.
- Do not edit `vulkan-hello`, `sdl2-hello`, `hello-world`, `devilutionx-switch2`, or `vendor/ounce-devkit`.
- Do not push Flipendo or SurrealEngine upstream (SurrealEngine NO-AI rule; assignment: do not push Origin).

---

## 7. Feasibility snapshot (2026-12-22)

Isolated Docker configure **succeeded**. Cross compile of SurrealGPU, most of SurrealCommon (including Vulkan render objects), OpenAL device, SDL2 widget sources, and `zipdir.elf` **succeeded**.

First compile failures (no feature flags changed):

1. `src/knowwonder/KWNativeFont.cpp` — `fontconfig/fontconfig.h`
2. `src/hp1/mods/DiscordPresence.cpp` — `sys/un.h`
3. `SurrealWidgets/.../resourcedata_unix.cpp` — `gio/gio.h`
4. X11 backend — `X11/Xlib.h`
5. `SurrealEngine.pk3` — host cannot run/find `zipdir` (produced `zipdir.elf`)

Link was not reached. Expected link failures after those: `-lasound -lX11 -lXi -lgio-2.0`, missing `-lvulkan`.

Details: [`BUILD_LOG.md`](../BUILD_LOG.md), [`PORTING_STATUS.md`](../PORTING_STATUS.md).
