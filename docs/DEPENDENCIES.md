# Dependencies — Flipendo Switch 2 (inventory)

**Upstream pin:** Flipendo `v1.11` (`3c73840f2ef80a65c541e94c69f7b86c1b652447`)  
**SurrealEngine pin:** `e679ce6f9f914eef3209b484971aa56bceb4d54b`  
**Linux reference:** Ubuntu 24.04 host, GCC 13.3, `build-linux-ref/`  
**Switch 2 SDK (read-only, Docker `ounce-devkit:latest`):** libounce `20261127-1`, ouncevk `20261123.1-1`

Status key: **Have** = present for that target; **Need** = required for a playable port; **Port** = must be replaced or stubbed; **Opt** = optional.

---

## 1. Matrix

| Dependency | Role in Flipendo | Linux reference | ounce-devkit / Switch 2 | Port action |
| --- | --- | --- | --- | --- |
| CMake ≥ 3.15 | Build | Have 3.28.3 | Have 3.31.6 | Use `Switch2.cmake` / `aarch64-none-elf-cmake` |
| Ninja | Build | Have 1.11.1 | Have | Keep |
| C++20 compiler | Engine + Flipendo | Have GCC 13.3 | Have GCC 16.1 (`-std=gnu++20` already used) | Keep; do not drop C++20 |
| pthreads | CMake `-pthread` | Have | Have (`-lpthread`) | Keep |
| libdl | volk / widgets | Have | libounce `dlfcn.h` present | volk still `dlopen`s `libvulkan.so.1` — **Port** loader |
| OpenAL | `OpenALAudioDevice` | Have `libopenal-dev` | Have `switch-openal-soft` (`libopenal.a`, `AL/al.h`) | Link `-lopenal`; keep audio |
| ALSA `-lasound` | UNIX CMake link | Have `libasound2` | **Missing** | Drop from Switch link line; OpenAL uses its own backend |
| X11 / Xi | Default Linux window | Have | **Missing** (`X11/Xlib.h`) | Do not use; new NWindow backend |
| Wayland++ | Optional Linux window | Not found (OK) | Missing | Skip |
| SDL2 | Optional widgets + gamepad | Have (built) | Have `switch-sdl2` 2.28.5; **`SDL_VIDEO_VULKAN` undef** | Usable for pad/events only after a Vulkan surface path exists; stock SDL cannot create Flipendo’s Vulkan window |
| SDL3 | Preferred if found | Not found | Not present | N/A |
| DBus | File dialogs | Have | **Missing** (`gio`/`dbus`) | Stub dialogs (already have stub sources) |
| GLib / GIO | UNIX font/theme | Have | **Missing** `gio/gio.h` | Replace `resourcedata_unix.cpp` font lookup |
| fontconfig | Native fonts | Have | **Missing** | Bundle a TTF or stub `KWNativeFont` fallback |
| EGL / OpenGL | Widgets + GL device | Have | Have OunceVK `libEGL.a` | GL fallback possible later; Vulkan is default |
| Vulkan headers | SurrealGPU | Vendored `VK_HEADER_VERSION 270` + host | OunceVK `VK_HEADER_VERSION 354`, API 1.4 | Prefer OunceVK headers or keep vendored + `VK_USE_PLATFORM_VI_NN` |
| libvulkan | volk | Host ICD | `libvulkan.a` is `INPUT(-louncevk -lstdc++ -lm)` | Link `-lvulkan`; static init |
| OunceVK | ICD / WSI | N/A | Have | Required for present |
| libounce | Runtime | N/A | Have (`-lnx`) | Required |
| libnx (Switch 1) | — | N/A | Replaced by libounce | Do not link real libnx |
| zlib | pk3 / miniz | Vendored miniz | Vendored | Keep |
| libopenmpt | Music | Vendored | Vendored (compiled in feasibility build) | Keep |
| SurrealVideo | AVI | Shared `.so` | Forced **static** (no dynamic link) | Keep static; LGPL notice |
| glslang | Runtime SPIR-V | Vendored in SurrealGPU | Compiled on AArch64 in feasibility build | Keep (do not disable Vulkan) |
| zip / zipdir | `SurrealEngine.pk3` | Host `zipdir` works | Cross `zipdir.elf` is AArch64; CMake invokes host `zipdir` | Build zipdir **on the host** when cross-compiling |
| Discord IPC | Optional mod | UNIX sockets | `sys/un.h` **missing** | Compile-out or stub; not essential |
| Game files | Play | User-owned | User-owned on SD | Never commit |

---

## 2. Linux packages used for the reference build

Installed on this host for CI-equivalent packages (CONTRIBUTING / `.github/workflows/ci.yml`):

`cmake ninja-build g++ libX11-dev libxi-dev libxkbcommon-dev libasound2-dev libopenal-dev libfontconfig-dev libgl-dev libopengl-dev libegl-dev libglib2.0-dev libdbus-1-dev libvulkan-dev libsdl2-dev`

Configure still reported **wayland++ not found**; X11 + SDL2 were enough.

---

## 3. Linked libraries (Linux `SurrealEngine`)

From `ldd build-linux-ref/SurrealEngine`:

`libSurrealVideo.so`, `libopenal.so.1`, `libX11`, `libXi`, `libdbus-1`, `libEGL`, `libglib-2.0`, `libgio-2.0`, `libfontconfig`, `libSDL2-2.0`, plus transitive ALSA/Pulse from OpenAL.

Vulkan is **not** linked; volk loads it at runtime.

---

## 4. Switch 2 link line CMake produced (feasibility, before link)

From `build-switch2-feas/build.ninja` `SurrealEngine`:

```
-lopenal -lasound -lX11 -lXi -lgio-2.0 libSDL2.a -lEGL -lstdc++ -lglapi -ldrm_nouveau -lnx -lpthread -lm
```

`-lasound -lX11 -lXi -lgio-2.0` will fail at link even after compile fixes. `-lvulkan` is absent because SurrealGPU expects volk/`dlopen`.

---

## 5. Workspace / SDK (do not mutate)

| Component | Path |
| --- | --- |
| ounce-devkit SDK | user-provided; not shipped in this repository |
| Docker image | `ounce-devkit:latest` (`d5275b98f650…`) |
| libounce CMake | `/opt/devkitpro/libounce/cmake/Switch2.cmake` (inside image) |
| OunceVK headers | `/opt/devkitpro/portlibs/switch2/include/vulkan/` |
| Samples (pattern only) | `sdl2-hello` (GLES), `vulkan-hello` (parallel work; not edited) |

Shared image was **not** rebuilt, pruned, or retagged.

---

## 6. Licenses to keep when shipping a binary

GPL-3.0 (Flipendo) + zlib-style (SurrealEngine/GPU/Widgets) + LGPL (SurrealVideo) + third-party notices under `src/engine/Thirdparty` and SurrealGPU. No commercial game assets in the repo or NRO.
