# NRO packaging — Flipendo Switch 2

**Tools:** ounce-devkit `elf2nro` and `nacptool`  
**Game data:** none. The NRO romfs and deploy dir carry original SurrealEngine UI resources only.

## Command

```sh
# Requires a linked build-switch2/SurrealEngine.elf and host-zipdir SurrealEngine.pk3
bash tools/switch2/package-nro.sh
```

The script:

1. Refuses an AArch64 zipdir.
2. Copies the linked ELF, strips the copy, writes a NACP (`Harry Potter` / `cyberpunkych` / `1.11`).
3. Builds romfs from `src/engine/Resources/noto/`, `SurrealEngine.pk3`, and `tools/switch2/release-art/copyright-splash.bmp`.
4. Runs `elf2nro --icon --nacp --romfsdir` with `tools/switch2/release-art/nro-icon.jpg` and checks the `NRO0` magic.
5. Writes `dist/switch2/` with the NRO, pk3, Noto fonts, `SHA256SUMS`, and `MANIFEST.txt`.

The NRO icon is an original drawing in `tools/switch2/release-art/nro-icon.jpg`. The first frames replace the old magenta clear with the English copyright splash in `tools/switch2/release-art/copyright-splash.bmp`, loaded from `romfs:/copyright-splash.bmp`. The splash shows `Press A to continue` and stays until A is pressed. That A starts the selected game. Neither file uses purchased game art. Hardware boot is not verified.

Standard deploy (`dist/switch2/`) is a rebuild of the first HW sources (`5c83573`). Diagnostic deploy is `dist/switch2-diag/`. See `docs/HW_BLACKSCREEN.md` and `docs/DIAGNOSTIC_NRO.md`. Hardware boot is not verified.

Playable release NRO: `Flipendo-Switch2.nro` 26557743 bytes, SHA-256 `c233b12857fec49dbf7698c50f73322e42a9df76cb93ac11d069e8fef21b3954`. See the repository `README.md` for SD layout and run steps.

Historical deploy hashes from earlier porting builds:

| File | Bytes | SHA-256 |
| --- | --- | --- |
| `dist/switch2/Flipendo-Switch2.nro` | 23711868 | `85c185f90018cbc9d9c123a83c557773d98749c7fd7b3549b2fc9cad3f10c97b` |
| `dist/switch2-play/Flipendo-Switch2.nro` (save rename, cast lightmaps, FPS digits) | 23761020 | `ace956b6f3f4462891370e6ccc5e5cbf161a2ad02f2d2dcf457b39c558d6d00f` |
| `dist/switch2-play-d8bf23bc/Flipendo-Switch2.nro` (FPS counter and frame-time graph) | 23761020 | `d8bf23bc4538f112df006a2a4fffd8cd883871c6dc9883c2b56c5869b5516291` |
| `dist/switch2-play-d0a01738/Flipendo-Switch2.nro` (touch restore and Switch audout) | 23756924 | `d0a0173842326a787d345e8aaec2d0b384fcecdd8a827fd2ac33d84126bec3d7` |
| `dist/switch2-play-ad46fa51/Flipendo-Switch2.nro` (modern-stick camera look restored) | 23748732 | `ad46fa510676b79141d3f970fac1e93edbe327b59b585e2f1d1d789a2ff447e2` |
| `dist/switch2-play-2bbb87fe/Flipendo-Switch2.nro` (touch cursor and click) | 23748732 | `2bbb87fe914d3d073d2579dff382c6e7702a05eb62f13d5a479be7ebf2898106` |
| `dist/switch2-play-8456a115/Flipendo-Switch2.nro` (steady stick cursor) | 23744636 | `8456a115e75a371913c2d15a38fb53ff87a8b68e77024f0f6814dc68637143bb` |
| `dist/switch2-play-9a62672e/Flipendo-Switch2.nro` (modern sticks playable) | 23744636 | `9a62672eca7d49d556dbd99a89e8961007703061407a6523b87d08c7d609bc4d` |
| `dist/switch2-play-054730db/Flipendo-Switch2.nro` (quiet playable) | 23744636 | `054730dbc46297e6abc18d116a26aa375b1ba9e221b303d519309057f1519b37` |
| `dist/switch2-diag/Flipendo-Switch2-diag.nro` | 23736444 | `330766dea3ffe36de427306e1d4cebcdb7dd92c7a5a492c72e1f987df5785e70` |
| `dist/switch2-diag-c1485404/Flipendo-Switch2-diag.nro` (menu-click diag) | 23736444 | `c1485404856581b7fd16c5c329f6b5291a74428e7bed6cd8a362ebe78eb74a01` |
| `dist/switch2-diag-8fa8e84a/Flipendo-Switch2-diag.nro` (null-audio diag) | 23728252 | `8fa8e84ab90b911ca68c7d4d5e9aa0ef0a86313362f33411140b34fdf35bf4f6` |
| `dist/switch2-diag-6ff3f905/Flipendo-Switch2-diag.nro` (first-loop diag) | 23728252 | `6ff3f9056d56eede8bbfff86ec438f1b4b7fce877ad6d713fb44ae3f99afbe33` |
| `dist/switch2-diag-9a60de17/Flipendo-Switch2-diag.nro` (post-audio diag) | 23728252 | `9a60de1720a4a7d6a461d7e83e51d8363a0fec0a0a93c3810fbdfaed46dd6a29` |
| `dist/switch2-diag-7f9a6920/Flipendo-Switch2-diag.nro` (HP1 SHA-1 diag) | 23728252 | `7f9a692063f492441cefcc13aa4dd0f918673b490369de1db96642f7d4e0493c` |
| `dist/switch2-diag-2983207/Flipendo-Switch2-diag.nro` (first diag) | 23728252 | `2f4ede1528aa9c589185d3484e70d946d3d1c836a38e899c2d6146f238897e40` |

## Remaining gaps

- **OpenAL:** the playable NRO mixes with vendored OpenAL loopback and plays the result on Switch audout. Hardware playback is unverified. If audout cannot start, the null-device guards remain.
- **TTF:** widget fonts load from `SurrealEngine.pk3`. Native `KWNativeFont` looks for DejaVu first, then Noto. DejaVu is not in the engine tree; Noto from original Resources is deployed and placed in romfs.
- **Bindless:** descriptor indexing / bindless support is unverified on device and was not a compile blocker.
