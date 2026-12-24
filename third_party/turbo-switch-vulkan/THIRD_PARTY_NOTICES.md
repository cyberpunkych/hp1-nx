# Third-Party Notices

This repository distributes build scripts, patches, unit tests, and microbenchmarks under the **MIT License** (see [`LICENSE`](LICENSE)), targeting **Mesa 26.2.3 NVK** for Nintendo Switch (Horizon OS / Tegra X1 GM20B).

## Upstream Projects & Dependencies

| Project | Purpose | License |
|---|---|---|
| [Mesa](https://mesa3d.org) (`26.2.3`) | Vulkan driver (`NVK`), Maxwell/Tegra compiler (`NAK`), runtime & utilities | MIT (and per-file SPDX licenses under Mesa's `licenses/`) |
| [mesa-switch](https://github.com/danfromtico/mesa-switch) (commit `d4a00ea0ab3f59afb967cc5d779e4263d237bd77`) | Horizon OS (`switch` platform) window/channel integration and Switch NVK/NAK enablement | MIT / Mesa licenses |
| [SPIRV-Tools](https://github.com/KhronosGroup/SPIRV-Tools) & [SPIRV-Headers](https://github.com/KhronosGroup/SPIRV-Headers) (`vulkan-sdk-1.3.290.0`) | Build-time SPIR-V toolchain inside Docker | Apache-2.0 / MIT |
| [devkitPro / devkitA64 & libnx](https://devkitpro.org) | AArch64 cross-compiler, Horizon OS system headers & runtime libraries | ISC, GPL / GCC runtime exception, newlib licenses |

## Legal Note

This project contains **no game code, assets, or console keys**. Nintendo Switch is a trademark of Nintendo Co., Ltd.; Tegra and Maxwell are trademarks of NVIDIA Corporation; Vulkan is a trademark of The Khronos Group Inc. This project is independent and not affiliated with or endorsed by any trademark holder.
