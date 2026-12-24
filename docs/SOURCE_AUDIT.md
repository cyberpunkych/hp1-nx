# Flipendo source audit — Switch 2 port baseline

**Audit date:** 2026-12-22 (Europe/Moscow)  
**Scope:** Source-only inspection of the cloned tree plus the patched SurrealEngine working tree. No game files.  
**Repo:** this Flipendo tree

This audit records what the code actually does, with paths and functions. Switch 2 adaptation notes live in [`PLATFORM_ADAPTATION.md`](PLATFORM_ADAPTATION.md); Vulkan vs OunceVK in [`VULKAN_COMPATIBILITY.md`](VULKAN_COMPATIBILITY.md).

---

## 1. Revision and licenses

| Item | Value |
| --- | --- |
| Upstream | [kroplabeskidu/flipendo](https://github.com/kroplabeskidu/flipendo) `master` |
| Flipendo commit | `3c73840f2ef80a65c541e94c69f7b86c1b652447` |
| Tag / describe | `v1.11` |
| Commit time | 2026-11-22 06:38:32 +0100 (08:38 Europe/Moscow) |
| Subject | HP1 sound and music volumes as loud as the original (#45) |
| Submodule | `src/engine` → [dpjudas/SurrealEngine](https://github.com/dpjudas/SurrealEngine) |
| Submodule SHA | `e679ce6f9f914eef3209b484971aa56bceb4d54b` (`nightly~65`) |
| Submodule subject | Keyboard focus improvements, reset UE1 input when switching to AVI or DX UI… |
| `.gitmodules` | `engine` at `src/engine`, `ignore = dirty`, branch `master` |

Licenses kept in tree (do not strip):

| Path | License |
| --- | --- |
| `LICENSE` | GNU GPL v3 (Flipendo’s own code) |
| `src/engine/LICENSE.md` | SurrealEngine zlib-style; SurrealVideo LGPL 2.1+; Thirdparty notices |
| `src/engine/SurrealGPU/LICENSE.md` | zlib-style (SurrealGPU, VMA, volk, glslang, …) |
| `src/engine/SurrealWidgets/LICENSE.md` | zlib-style |
| `src/engine/SurrealVideo/COPYING.LGPLv2.1`, `COPYING.LGPLv3` | LGPL |
| `src/engine/Thirdparty/**/LICENSE*` | MIT / BSD / Unlicense / etc. as shipped |
| `src/engine/NO-AI Code Rule.md` | SurrealEngine asks LLM-assisted PRs not be sent upstream |

Flipendo’s SurrealEngine changes live only as `src/surreal-patches/*.patch`, applied by `tools/apply_patches.sh`. The submodule is never committed. This audit inspected the **patched** working tree (all 10 patches applied cleanly).

Game data (`*.u *.unr *.utx *.uax *.umx`, exes, DLLs) is gitignored and was not present.

---

## 2. Language and layout

| Area | Language | Role |
| --- | --- | --- |
| Flipendo port | C++20 | `src/knowwonder/`, `src/hp1/`, `src/hp2/`, `src/tests/` |
| SurrealEngine | C++20 | `src/engine/SurrealEngine/` — UE1 reimplementation |
| SurrealGPU | C++17 | Vulkan abstraction, volk, VMA, runtime glslang |
| SurrealWidgets | C++20 | Windowing, widgets, launcher UI |
| SurrealVideo | C17 / C++20 | Shared library; Indeo 5 / ADPCM (LGPL ffmpeg fork) |
| openmpt | C++ | Tracker music decoder (vendored) |
| Shaders | GLSL `#version 450` in C++ raw strings | `RenderDevice/Vulkan/FileResource.cpp` |

Approximate tracked source: ~1256 `.cpp`, ~1267 `.h`, ~72 `.c` including vendored third party.

CMake is the only build system. There is no Meson/Make for the engine.

---

## 3. CMake and entry points

**Root of the native build:** `src/engine/CMakeLists.txt` (patched to `include(../flipendo.cmake OPTIONAL)` at line 1153).

`src/flipendo.cmake` sets `FLIPENDO_VERSION` / `git describe`, then includes:

- `src/knowwonder/knowwonder.cmake` — glob `KW*.cpp`
- `src/hp1/hp1.cmake`
- `src/hp2/hp2.cmake`
- `src/tests/tests.cmake` — `FlipendoTests`

Targets:

| Target | Entry | File |
| --- | --- | --- |
| `SurrealEngine` | `main` / `wWinMain` | `SurrealEngine/MainGame.cpp` → `GameApp::main` |
| `SurrealEditor` | editor | `MainEditor.cpp` |
| `SurrealDebugger` | console debugger | `MainDebugger.cpp` |
| `FlipendoTests` | unit tests | `src/tests/TestMain.cpp` |
| `zipdir` | host tool | packs `Resources/` → `SurrealEngine.pk3` |
| `SurrealVideo` | `add_library(... SHARED)` | Indeo decoder |
| `SurrealCommon` | static | engine + Flipendo sources |

Linux CMake branch (`else()` after WIN32 / APPLE / HAIKU):

- Defines `-DUNIX -D_UNIX`
- Links `openal`, `${CMAKE_DL_LIBS}`, `-lasound`, `-pthread`
- SurrealWidgets always compiles the X11 backend (`USE_X11`) and, if found, SDL2 (this Linux reference build found SDL2, not SDL3, not waylandpp)

Game start path:

1. `MainGame.cpp` `main` builds argv and calls `GameApp::main`
2. `GameApp::main` (`GameApp.cpp`): `InitWidgetResources("dark")` → `DisplayBackend::TryCreateBackend()`
3. `--list-mods` / `--autolaunch` / launcher `LauncherWindow::ExecModal`
4. `Engine engine(info); engine.Run();` (`Engine.cpp`)
5. `Engine::OpenWindow` → `GameWindow::Create` → `RenderDevice::Create`

---

## 4. SurrealEngine subsystems

| Subsystem | Paths | Notes |
| --- | --- | --- |
| VM / UnrealScript | `SurrealEngine/VM/` | Bytecode, natives, iterators |
| Packages | `Package/`, `Packages/` | `.u/.unr` loading, ini, Core/Engine classes |
| GC | `GC/GC.cpp` | Mark-sweep over `GCObject` allocations |
| Collision / light | `Collision/`, `Light/` | BSP traces; SSE2 on x86, NEON on ARM (`Precomp.h`) |
| Render scene | `Render/` | BSP walk, meshes, canvas |
| Render devices | `RenderDevice/` | Vulkan, OpenGL; D3D11 Win32-only |
| Audio | `Audio/` | `AudioDevice::Create` → `OpenALAudioDevice` |
| Video | `Video/VideoPlayer.cpp` + `SurrealVideo` | AVI / Indeo |
| UI / launcher | `UI/` | SurrealWidgets windows |
| Network | `Packages/IpDrv/` | `std::thread` per internet link; HP2 patch notes “no IpDrv” for that game |
| Files | `Utils/File.cpp` | POSIX `open`/`read` on UNIX; `Directory::localAppData()` needs `HOME` |

Flipendo hooks are gated by `LaunchInfo.IsKnowWonder()` / `IsHarryPotter1()` / `IsHarryPotter2()`; see [`engine-hooks.md`](engine-hooks.md).

---

## 5. Platform layer (window / present / input)

Windowing is **SurrealWidgets**, not SDL for the desktop Linux default.

`DisplayBackend::TryCreateBackend` (`SurrealWidgets/src/window/window.cpp`):

1. Optional `SURREALWIDGETS_DISPLAY_BACKEND`
2. Else: Win32 → Cocoa → Wayland → X11 → SDL3 → SDL2

Linux reference configure: Wayland **off** (no waylandpp), X11 **on**, SDL2 **on**.

Vulkan surface creation is per-backend:

| Backend | Function | Surface API |
| --- | --- | --- |
| Win32 | `Win32DisplayWindow::CreateVulkanSurface` | `vkCreateWin32SurfaceKHR` |
| X11 | `X11DisplayWindow::CreateVulkanSurface` | `vkCreateXlibSurfaceKHR` |
| Wayland | `WaylandDisplayWindow::CreateVulkanSurface` | `vkCreateWaylandSurfaceKHR` |
| SDL2 | `SDL2DisplayWindow::CreateVulkanSurface` | `SDL_Vulkan_CreateSurface` |
| SDL3 | `SDL3DisplayWindow::CreateVulkanSurface` | SDL3 Vulkan |

`GameWindow` (`GameWindow.cpp`) is a SurrealWidgets `Widget`. It creates the `RenderDevice`, forwards mouse/keyboard to `GameWindowHost` (`Engine`). Fullscreen uses `ShowFullscreen` / `ShowNormal`. Resolutions come from `DisplayBackend::GetScreenSize()`.

**Joystick:** only SDL2/SDL3 backends map `SDL_CONTROLLERBUTTON*` to `IK_Joy*` (`sdl2_display_window.cpp` `GameControllerButtonToInputKey`). X11 does not open gamepads. Keyboard/mouse are the HP games’ primary input (`docs/re/engine/input.md`).

**Present:** `VulkanRenderDevice::Unlock` / `SubmitAndWait(..., present, ...)` → SurrealGPU swapchain (`vulkanswapchain.cpp`). Present shader is `shaders/Present.frag` (gamma/HDR variants).

There is **no** Switch, libnx, NWindow, or `VK_NN_vi_surface` backend.

---

## 6. Render backends, Vulkan, shaders

Default device: `LauncherSettings::RenderDevice.Type = Vulkan` (`LauncherSettings.h`). OpenGL is the other non-Windows backend (`GLRenderDevice`, `#version 420`).

Vulkan path:

- `VulkanRenderDevice::VulkanRenderDevice` (`VulkanRenderDevice.cpp`)
- Instance: `VulkanInstanceBuilder` tries API 1.2, 1.1, 1.0 (`vulkanbuilders.cpp`)
- **Required device extensions:** `VK_EXT_descriptor_indexing`, `VK_KHR_sampler_mirror_clamp_to_edge`, `VK_KHR_swapchain`
- **Required features:** bindless (`descriptorBindingPartiallyBound`, `runtimeDescriptorArray`, `shaderSampledImageArrayNonUniformIndexing`) or throw `"VulkanDrv requires a GPU that supports bindless textures!"`
- volk: `VulkanInstance::InitVolk` → `volkInitialize()` dlopens `libvulkan.so.1`
- Memory: VulkanMemoryAllocator (`vk_mem_alloc`)
- Shaders compiled at runtime by glslang (`GLSLCompiler::Compile`); scene fragment uses `sampler2D textures[]` + `nonuniformEXT`
- Scene samplers: `SamplerManager::CreateSceneSamplers` uses `VK_SAMPLER_ADDRESS_MODE_MIRROR_CLAMP_TO_EDGE` and anisotropy 8
- Depth: `VK_FORMAT_D32_SFLOAT` (`SceneTextures.cpp`)
- Texture upload formats include P8, BC1–BC7, BC6H (`TextureUploader.cpp`)

Shader sources are embedded strings, not files on disk (`FileResource::readAllText`). `ShaderManager` prefixes `#version 450`.

---

## 7. Audio

`AudioDevice::Create` always constructs `OpenALAudioDevice` (`AudioDevice.cpp`).

`OpenALAudioDevice` (`OpenALAudioDevice.cpp`):

- `alcOpenDevice(nullptr)`, context with `ALC_OUTPUT_LIMITER_SOFT`
- Music streaming on `std::thread` `MusicThreadMain`
- Soft extensions: `ALC_SOFT_reopen_device`, `AL_SOURCE_SPATIALIZE_SOFT`

Linux links system `libopenal`. Win32/Apple build vendored `Thirdparty/openal-soft`.

HP1 music uses tracker modules decoded by vendored **libopenmpt**. HP2 uses Ogg/XA paths in Flipendo (`KWSound.cpp`, `HP2Audio.cpp`). Unit tests cover XA and mix gain without game files.

---

## 8. Filesystem, threads, memory

**FS**

- `File::open_existing` / `Directory::create` — POSIX on UNIX (`File.cpp`)
- Settings: `Directory::localAppData()` → `$HOME/.config/SurrealEngine/Settings.json` (`LauncherSettings.cpp`)
- Logs/crash dirs under the same local-app-data root (`Engine.cpp`, `ErrorWindow.cpp`)
- Widget resources: `SurrealEngine.pk3` next to the executable (`WidgetResourceData.cpp` `ResourceLoaderPK3`); Linux also searches `/usr/share/surrealengine` and XDG paths. Needs `OS::executable_path()` (`/proc/self/exe` on Linux)
- Saves: game `SavePath` from ini; Flipendo `KW::UserFolderName` / `FolderWritable` (`KWUserFolder.cpp`) uses `std::filesystem`

**Threads**

- OpenAL music thread
- Optional Discord IPC worker (`src/hp1/mods/DiscordPresence.cpp`, detached `std::thread`, UNIX sockets)
- IpDrv `UInternetLink` thread
- glslang has internal mutexes

**Memory**

- `AlignedAlloc` → `std::aligned_alloc` (`AlignedAlloc.h`)
- Engine `Array<T>` malloc/realloc
- GC for UObjects
- VMA for Vulkan allocations
- ARM: `USE_NEON` in `Precomp.h` (`__aarch64__`); x86 uses SSE2. pfft warns SIMD disabled when neither SSE nor NEON is compiled in; AArch64 should take NEON if headers match

---

## 9. Desktop-only and optional pieces

| Piece | Path | Switch 2 impact |
| --- | --- | --- |
| X11 / Xi | SurrealWidgets X11 backend | Not in ounce portlibs; compile fails today |
| Wayland++ | optional | Not installed even on this Linux host |
| DBus file dialogs | `window/dbus/` | Desktop only |
| fontconfig / GLib / GIO | `resourcedata_unix.cpp`, `KWNativeFont.cpp` | Desktop font discovery |
| ALSA `-lasound` | engine CMake UNIX libs | OpenAL backend; no libasound in portlibs |
| Launcher / editor / debugger | `SurrealEditor`, `SurrealDebugger`, launcher widgets | Need a window + pk3; game can `--autolaunch` |
| Discord Rich Presence | `DiscordPresence.cpp` | Needs `sys/un.h`; default-on mod |
| `/proc/self/exe` | `OS::executable_path` | May be missing on Switch; need `argv[0]` or romfs path |
| Crash reporter | `CrashReporter.cpp` | Linux stubs are empty (`#else // Linux`) |
| Registry game search | `GameFolder.cpp` `#ifdef WIN32` | N/A |
| D3D11 / D3D12 | Win32 | N/A |

Essential for playing: Vulkan (or GL), window/present, input, OpenAL, package FS, threads, pk3 resources. Discord, DBus dialogs, editor, and desktop fontconfig are not essential.

---

## 10. Tests that need no game files

`ctest` runs `FlipendoTests` (`src/tests/*.cpp`): cutscene skip timing, game-folder paths, mod flags, XA decode, volume ini, FOV/canvas math, BMP read, music gain, user-folder hash, package compact index, VM state.

`tools/check_repo.py` enforces patch/IDA/game-data rules.

`tools/smoke_test.py` **requires** an HP1 install — not run in this audit.

---

## 11. What this audit did not do

- Did not run the game (no commercial assets).
- Did not query a live OunceVK `VkPhysicalDevice` (no device on this host).
- Did not modify `src/engine` except applying Flipendo’s existing patches for the reference build.
- Did not touch `vulkan-hello`, `devilutionx-switch2`, `sdl2-hello`, `hello-world`, or shared SDK trees.
