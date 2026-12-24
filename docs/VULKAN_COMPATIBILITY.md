# Vulkan compatibility — Flipendo / SurrealGPU vs OunceVK

**Compared:** Flipendo `v1.11` + SurrealEngine `e679ce6f` Vulkan renderer  
**Against:** installed OunceVK headers in Docker `ounce-devkit:latest` (read-only)  
**Package:** `ouncevk 20261123.1-1`  
**Header:** `/opt/devkitpro/portlibs/switch2/include/vulkan/vulkan_core.h`  
**This is a header/API audit.** No Switch 2 GPU was queried (`vkEnumeratePhysicalDevices` not run on device).

---

## 1. Version

| Source | Vulkan headers | API macros |
| --- | --- | --- |
| SurrealGPU vendored | `src/engine/SurrealGPU/include/vulkan/vulkan_core.h` `VK_HEADER_VERSION 270` | 1.0–1.x as of that Khronos drop |
| OunceVK install | `VK_HEADER_VERSION 354`, `VK_HEADER_VERSION_COMPLETE` = 1.4.354 | `VK_API_VERSION_1_0` … `1_4` |
| ounce-devkit sample `vulkan-clear` | uses OunceVK headers | `apiVersion = VK_API_VERSION_1_3` |

SurrealGPU `VulkanInstanceBuilder` requests **1.2, then 1.1, then 1.0** (`vulkanbuilders.cpp`). It does not require 1.3/1.4. If OunceVK reports ≥ 1.2, Flipendo will compile shaders for Vulkan 1.2 / SPIR-V 1.4 (`GLSLCompiler::Compile`).

OunceVK headers are newer than SurrealGPU’s vendored set. The port should compile SurrealGPU against **OunceVK’s** `portlibs/switch2/include` (or refresh vendored headers) so WSI and 1.3 entry points match the ICD.

Vendored tree already contains `vulkan_vi.h` (`VK_NN_vi_surface`).

---

## 2. Instance and WSI

| Requirement | Flipendo / SurrealGPU | OunceVK headers | Notes |
| --- | --- | --- | --- |
| `VK_KHR_surface` | Required via widget `GetVulkanInstanceExtensions` | Present | |
| `VK_KHR_swapchain` | Required when a surface exists (`VulkanDeviceBuilder::Surface`) | Present | Sample uses the same |
| Win32 / Xlib / Wayland / XCB / Android surfaces | Widget backends | Headers present | Unused on Switch |
| `VK_NN_vi_surface` / `vkCreateViSurfaceNN` | **Not used** | Present in `vulkan_vi.h`; `vulkan.h` includes it only if `VK_USE_PLATFORM_VI_NN` | **Must add** a VI backend; see ounce-devkit `examples/vulkan-clear` (`nwindowGetDefault`) |
| `VK_KHR_get_surface_capabilities_2` | Optional instance ext | Check at runtime | Swapchain helper uses it if present |
| `VK_EXT_swapchain_colorspace` | Optional (HDR) | Runtime | Optional; HDR can stay off |
| volk `dlopen("libvulkan.so.1")` | `volk.c` `volkInitialize` | Switch links static `libvulkan.a` → `-louncevk` | **Loader mismatch.** Use `volkInitializeCustom(vkGetInstanceProcAddr)` or compile volk with `VK_NO_PROTOTYPES` against linked symbols |
| `dlfcn.h` | volk UNIX path | libounce provides `dlfcn.h` | `dlopen` of a desktop SONAME is still wrong for NRO |

Linux Flipendo never links `-lvulkan`. A Switch NRO must link OunceVK and skip `dlopen`.

---

## 3. Device extensions Flipendo actually requires

From `VulkanRenderDevice.cpp`:

```text
RequireExtension(VK_EXT_DESCRIPTOR_INDEXING_EXTENSION_NAME);
RequireExtension(VK_KHR_SAMPLER_MIRROR_CLAMP_TO_EDGE_EXTENSION_NAME);
+ VK_KHR_swapchain (via Surface)
```

| Extension | In OunceVK `vulkan_core.h` | Runtime on device |
| --- | --- | --- |
| `VK_EXT_descriptor_indexing` | Yes (`#define VK_EXT_descriptor_indexing 1`) | **Unknown** until HW/OunceVK device query |
| `VK_KHR_sampler_mirror_clamp_to_edge` | Yes | **Unknown**; also Vulkan 1.2 core if `samplerMirrorClampToEdge` feature is used that way |
| `VK_KHR_swapchain` | Yes | Expected for present; sample creates a swapchain |

If descriptor indexing is missing at runtime, the current VulkanDrv **throws** and the game cannot start. Do not “fix” that by turning Vulkan off.

Optional device extensions SurrealGPU enables when present (not required to boot): dedicated allocation, memory budget/priority, device fault, pipeline libraries, ray query / acceleration structure, buffer device address.

---

## 4. Features and limits Flipendo assumes

| Feature / limit | Where | Risk on Switch 2 |
| --- | --- | --- |
| Bindless sampled-image array | `VulkanRenderDevice` ctor; shader `textures[]` + `nonuniformEXT` | Hard requirement |
| `VK_FORMAT_D32_SFLOAT` depth | `SceneTextures.cpp`, render passes | Must be supported as depth attachment |
| `VK_FORMAT_B8G8R8A8_UNORM` | present / blit paths | Common |
| BC1–BC3, BC4/5, BC6H, BC7 | `TextureUploader.cpp` | Desktop packs / DDS overrides; original HP textures are mostly P8 expanded to RGBA. Need `textureCompressionBC` **or** a decode path |
| Anisotropy 8.0 | `SamplerManager::CreateSceneSamplers` | Needs `samplerAnisotropy` or clamp maxAnisotropy |
| MIRROR_CLAMP_TO_EDGE samplers | `SamplerManager.cpp` | Ties to the required extension |
| Push constants (scene + present) | `RenderPassManager.cpp` | Need adequate `maxPushConstantsSize` |
| Runtime GLSL 450 compile | glslang in SurrealGPU | CPU cost at startup; no precompiled SPIR-V in tree |
| `depthClamp` | `RenderPassManager.cpp` optional branch | Optional |

`Precomp.h` enables **NEON** on `__aarch64__`, which matches the Switch 2 CPU (`cortex-a78c` in the feasibility compile).

---

## 5. Shader / SPIR-V

- No `.spv` files in tree; all shaders are GLSL strings in `RenderDevice/Vulkan/FileResource.cpp`.
- `ShaderManager::LoadShaderCode` injects `#version 450` and `GL_ARB_separate_shader_objects`.
- Scene shaders add `#extension GL_EXT_nonuniform_qualifier : enable`.
- glslang **did compile for AArch64** in the feasibility build (`libsurrealgpu.a` linked). Runtime compile still needs a working Vulkan device.

OunceVK’s GLES path (`sdl2-hello`) is irrelevant to Flipendo’s default VulkanDrv. A GLES port would be a second renderer, not a small adaptation.

---

## 6. Compatibility verdict

| Layer | Verdict |
| --- | --- |
| Header / API surface | **Compatible enough to start.** OunceVK headers expose 1.4, swapchain, VI surface, descriptor indexing, mirror-clamp. |
| WSI | **Not compatible as shipped.** Flipendo has no `VK_NN_vi_surface` / NWindow backend. |
| Loader | **Not compatible as shipped.** volk wants `libvulkan.so.1`. |
| Device features | **Unverified.** Bindless + mirror-clamp + D32 + BC support must be queried on hardware. |
| Fallback | OpenGL device exists but still needs a GL context from the window backend; Switch 2 GL is OunceVK EGL. Not the first path. |

**Do not claim VulkanDrv runs on OunceVK until a device reports the required extensions/features and a VI swapchain presents.**

Next engineering step: a minimal NWindow + `vkCreateViSurfaceNN` + static volk probe linked with `-lvulkan -lnx`, without loading game packages.
