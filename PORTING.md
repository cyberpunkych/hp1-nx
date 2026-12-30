# Porting Harry Potter 1 (Flipendo / SurrealEngine) to the original Nintendo Switch

Russian version: [PORTING.ru.md](PORTING.ru.md)

Standalone note for the repository `cyberpunkych/hp1-nx`. It repeats the shared process, so you need no other file. Written on 2026-12-30 from the project notes and the public repository.

This is a handoff for an agent that will port a similar PC game from the Unreal Engine 1 era to the original Switch. It covers *Harry Potter and the Philosopher's / Sorcerer's Stone* (PC, 2001).

Evidence labels used in this file:

- **Measured / hardware**: a number or result recorded from a console run.
- **Host**: seen only on a PC build or by static inspection. Not proof for the console.
- **Source**: read from the published source tree on 2026-12-30.
- **Release text**: stated in a GitHub release or README.
- **Not measured / not verified**: nobody recorded a result. Treat it as an open question, not as a pass.

## 1. Status in one page

| Item | Value |
| --- | --- |
| Repository | [cyberpunkych/hp1-nx](https://github.com/cyberpunkych/hp1-nx) |
| Upstream | [Flipendo](https://github.com/kroplabeskidu/flipendo) on [SurrealEngine](https://github.com/dpjudas/SurrealEngine), pinned at `e679ce6f9f914eef3209b484971aa56bceb4d54b` |
| Made from | The Switch 2 port of the same game, [hp1-nx2](https://github.com/cyberpunkych/hp1-nx2) |
| Latest release checked (2026-12-30, 02:30 Moscow time) | `v1.0.2`, commit `5307120270832e98a13a05c54672df1b34a20269` |
| NRO | `Flipendo-Switch.nro`, 31321391 bytes, SHA-256 `50a6915aa93a4289cc4604c1dd71a6cd7963823617bcc441bff0861b65e36237` |
| Speed at stock clocks | About 34 FPS in an enclosed room, 21-27 outdoors in one set of tests; the hut yard stays near 25 |
| Confirmed by the owner | Ledge freeze fixed, dialogue endings fixed |
| Not measured | Full playthrough, docked mode, a second launch in one hbmenu session |

| Release | What changed |
| --- | --- |
| `v1.0.0` (2026-12-25) | First public build |
| `v1.0.1` (2026-12-25) | Ambient sounds preloaded |
| `v1.0.2` (2026-12-26) | FPS counter off unless `ShowFpsCounter` is `true` |

## 2. The process in order

1. Start from the working Switch 2 port. Copy it to a new tree.
2. Swap the toolchain and the Vulkan library. Add the original Switch platform flag.
3. Change paths so the two ports can never share settings or saves.
4. Add the full-memory check at launch.
5. Reach splash, menu, level. Compare the picture with the Switch 2 build.
6. Look for effects lost to speed limits written for the other console.
7. Measure frame time by stage. Fix correctness bugs in visibility first; they are also speed bugs.
8. Remove logging cost. Find single long stalls by name.
9. Fix sound endings, check saves, clean, publish.

## 3. Original Switch environment: toolchain, launch, limits

### Toolchain

| Item | Value |
| --- | --- |
| Docker image | `devkitpro/devkita64:20260219` (public) |
| Environment | `source /opt/devkitpro/switchvars.sh`, compiler wrapper `aarch64-none-elf-cmake` |
| Vulkan | Turbo Switch Vulkan 2.0, a static NVK build: `third_party/turbo-switch-vulkan/lib/libvulkan.a` |
| That library | 123225474 bytes, SHA-256 `0490c8780d04253e03c2af5cc14465680f60d9e2fab00ccbba3cbb2a92fc75a8`. Too large for GitHub, so it is git-ignored. You must place it yourself before building. |
| Vulkan headers | Official Switch 1 portlibs have none. Use the engine's own Khronos headers. |
| Build command | `bash tools/switch/build-switch.sh` |

The build stops with a clear message if the Docker image or `libvulkan.a` is missing. Both have happened.

### Launching homebrew

1. Boot Atmosphère. The test console was an Erista unit on firmware 18.1.0 with Atmosphère 1.12.2.
2. Hold **R** while starting an installed title. hbmenu opens with full application memory.
3. Start the NRO.
4. Album or applet mode cannot run the game. The NRO checks `appletGetAppletType` and shows a message instead of dying later.

### Hardware budget

| Item | Value |
| --- | --- |
| Handheld stock clocks | CPU 1020 MHz, GPU 307 MHz, memory 1331 MHz |
| Output used | 1280x720 |
| Frame budget | 33.3 ms for 30 FPS, 16.7 ms for 60 FPS |
| Usual limit | CPU. In the first HP1 measurements the fence wait was 0 ms. |

Do not plan to fix performance with clocks. See the clock section below.

## 4. How this port was made: from the Switch 2 port to the original Switch

The direction matters. The Harry Potter ports were **first made for Switch 2 and then brought back to the original Switch**. The older console did not provide a base to copy from.

What was reused: the engine patches, the platform layer (window, pad, touch, splash, `audout` sound), the game code and the settings format. What was replaced: the toolchain, the Vulkan library, the paths, the log key, and everything related to speed.

| Step | Where |
| --- | --- |
| 1. Reset the pinned engine and apply `src/surreal-patches/` | `tools/apply_patches.sh --reset` |
| 2. Apply the original Switch changes on top | `tools/switch/apply-switch1-overlay.sh` |
| 3. Compile with `FLIPENDO_SWITCH1=ON` | `tools/switch/docker-switch-build-inner.sh` |
| 4. Package | `tools/switch/package-nro.sh` |

**Trap:** `FLIPENDO_SWITCH1` also turns on `FLIPENDO_SWITCH2`. Any limit, counter or diagnostic written for Switch 2 is active here unless you exclude it. This leaked particle caps into test builds and an always-on FPS counter into the first two releases of the first game.

**Trap:** the overlay edits files after patching, by text replacement. If you change a patch, build again from a clean reset and check that every edit still applies.

```bash
git clone --recursive https://github.com/cyberpunkych/hp1-nx.git
cd hp1-nx
# put libvulkan.a at third_party/turbo-switch-vulkan/lib/
bash tools/switch/build-switch.sh          # -> dist/switch/Flipendo-Switch.nro
```

### SD card layout and settings

```text
sdmc:/switch/Flipendo-Switch.nro
sdmc:/switch/flipendo-nx/SurrealEngine/Settings.json
sdmc:/switch/flipendo-nx/games/HP/      System, Maps, Textures, Sounds, Music (your PC copy)
sdmc:/switch/flipendo-nx/games/HP/Save/ saves
```

If `Settings.json` is missing, the NRO creates it with that folder. `"ShowFpsCounter": true` shows the counter and graph. `"SwitchLog": true` turns on `startup.log` and `SE-Log-LastRun.txt`. The Switch 2 port uses a different log key, `EnableLogging`.

Controls: left stick moves, right stick looks, ZR or touch clicks and casts, A is Enter, B and Plus are Escape, X is Space, R jumps, L held runs the game 2.5 times as fast.

## 5. Lessons from the first original Switch build of this engine

These were found while making this port and are fixed in this repository.

### Lost effects

The player's trail in spell training disappeared. Particle caps written for speed on Switch 2 exempted systems with a `Pattern`, but this trail (`TemplateSparkle01`, drawing `DrawBadPoint` and `GoodDrawPoint`) has no `Pattern` and is meant to live for 60 s. The caps set both its live count and its `ParticlesMax` to 6, so drawing stopped after a short trail. Lesson figures are now exempt by class. The first explanation, about pattern systems, was wrong for this console. Look at the finished figure on the console after every cap you add.

### Frame time: what was expensive

| Finding | Evidence | Fix |
| --- | --- | --- |
| Holding a spell dropped 47 to 28 FPS | Timers per stage | A search for visible actors ran a full line trace for each one. A BSP-only line check brought it to 0.4 ms or less. |
| Outdoor drawing slow | Counters | Two bugs in the software visibility code: wrong edge clipping in the non-SSE path and wrong span merging (1991 of 20000 random cases). Fixing them cut visible surfaces from 959 to 891 and from 263 to 220. |
| Too many spans | Counters | Skip triangles already covered (101104 to 73110 spans). Merge sky spans (14705 to 1174). |
| Fog lights | Host timer, 0.90 to 0.09 ms | Reject lights that cannot touch the surface |
| Visibility buffer larger than the screen | Source | 2048x1080 down to 1280x720 |

ARM uses the scalar path, not SSE. Test that path on the PC as well, with random input against a simple reference.

### Clocks are not a solution

A clock request was reset to stock within a second. Holding it every frame gave about 31 FPS at the gate and 24-26 at the hut, then the clock services failed: `pcv` died with `OutOfSessionMemory`, followed by `ptm` and `hoc-clk`, an overclock module installed on that console. All clock code was removed.

### Spikes made by the profiler

Once a second a frame took 57.6-69.8 ms. The cause was the timing log itself: three flushes to the SD card. Moving it to a writer thread caused a startup crash with the text "error": `std::thread::detach` throws on this platform. The thread is now joinable. Logs are off unless `"SwitchLog": true`.

### A one-second stop near a ledge

Entering part of a level froze the game for 1058.5 ms, of which `audio=1015.2`. The first guess (voice sounds) was wrong. Logging the sound name showed the first decode of `AMB_cave1`, a 43.73 s stereo ambient sound. All ambient sounds of the level are now decoded during loading, and the owner confirmed the fix.

### Dialogue lost its last word

Voice clips are MPEG Layer II with zero padding after the last frame, so the decoder stopped early: 1387 of 1395 clips in the first game were short by up to 0.522 s. The loader now trims to the last whole frame and reads until the decoder stops. The fix is in `0210-hp1-dialog-length.patch`.

### Inherited from the Switch 2 work

- Saves write each step through to `SaveN.tmp`. A version that kept the package in memory hung on Switch 2; do not bring it back.
- The old save is removed before `rename`.
- One stick, one job: left moves, right looks. Aiming and cursor speed are timed, not per frame.
- The splash appears only in the launch window and closes on A.
- A BOM in `Settings.json` is stripped.

## 6. Test loop on the original Switch

- **Large files over USB, small files over Wi-Fi.** Use DBI in MTP mode for the NRO and game data. Use the remote kit for logs and settings.
- **Remote kit:** [nx-autodev](https://github.com/SebasKitten/nx-autodev) 0.9.0. The PC tool `swkit` can take screenshots (`shot`), press buttons (`press`), open hbmenu with full memory (`launch`), send an NRO (`run`) and close a title (`close`).
- **Trust screenshots, not the screen classifier.** `launch` and `close` failed on a Russian HOME screen because it was classified as `other`. Closing by hand is HOME, X, A.
- `launch` stops at hbmenu. Picking an NRO already on the card still needs button presses and a screenshot.
- Button presses have no acknowledgement. Take a screenshot after each important one.
- **Read the file back and compare SHA-256** after every copy.
- Back up `Settings.json` and saves, and confirm they are byte-identical after the test.
- A black screen that returns to hbmenu without an Atmosphère crash report usually means a handled startup error. Turn on the log (`"SwitchLog": true`) before guessing.
- Keep every NRO that ran on hardware under its hash.

## 7. Diagnosis rules

1. **Match the log to the build.** Check for a string that only the new build prints.
2. **Measure the measurement.** A once-a-second timing log with three flushes produced the very spikes it was reporting.
3. **Attribute by stage, then by call.** Split a slow frame into tick, draw, audio and wait. Then log the one slow function with its argument, for example the sound name.
4. **Host milliseconds are not Switch milliseconds.** Use the PC for correctness and counts. Decide speed on the console.
5. **Same save, same place, same duration.** FPS from two different rooms cannot be compared.
6. **A first guess is only a guess.** Two confident ones on this project were wrong; both are described in this file.
7. **Revert what does not help.** A change with no measured gain is only risk.

### Platform rules

- `std::thread::detach` throws. `pthread_detach` in libnx always returns 88 (ENOSYS), so libstdc++ throws `std::system_error`; the visible message may be only `error`. Keep threads joinable and join them at exit.
- A thread that is still alive at exit keeps heap pages of its stack blocked. hbmenu starts the next homebrew in the same process with the same heap, so the **next** launch can crash. Join every worker.
- `rename` does not replace an existing file. Remove or move the old one first.
- `std::filesystem::copy_file` leaves an empty file. libstdc++ truncates the target, then calls `fchmod`, which the SD driver refuses, and returns before any data is copied.
- Flushing a log line is an SD write. Keep logs off by default.
- Strip a UTF-8 BOM from settings files.

## 8. Known issues and fixes to bring back

A later port of the second game on the same engine found more problems. This repository was compared with it on 2026-12-30.

| Problem | What was learned | State here |
| --- | --- | --- |
| `std::filesystem::copy_file` leaves an empty file on the SD driver | Replace it with read, write, size check and a safe swap | `src/knowwonder/KWSave.cpp` line 431 still uses it for the slot picture `Save0.bmp`. The same line left 0-byte pictures in Harry Potter 2 on a Switch 2; this game was not checked. |
| Crash on the second launch from the same hbmenu | A live worker thread at exit kept heap pages blocked | This port joins its audio and log threads, and does not have the two workers that caused it. A second launch is not recorded as tested. |
| Every level load slower than the last | The driver's free-memory query walks the whole heap. Do not enable the VMA memory-budget query; keep empty memory blocks. After nine loads: 25.1 s became 10.0 s in the other port. | The fix is not here. Not measured. |
| Footsteps cost 33-35 ms | Each step traced a line to 466 characters, none of which listened | The fix is not here. Not measured for this game. |
| Indoor speed doubled | `-O3`, caches, a 640x360 visibility buffer (the picture stays 1280x720), a later GPU wait, slower updates for hidden objects | Not here. This is the best candidate for the slow hut yard. |

The source for all of these is [hp2-nx](https://github.com/cyberpunkych/hp2-nx): `tools/switch/apply-switch1-performance.py`, `tools/switch/apply-switch1-overlay.sh` (footsteps), `src/flipendo-platform.cmake` (`-O3`), `src/surreal-patches/0006-switch1-load-time.patch`, `src/knowwonder/KWSafeFile.*`. Bring them over one at a time and measure each.

## 9. Checklist before you call it done

- [ ] NRO structure (`HOMEBREW` at 0x08, `NRO0` at 0x10), size and SHA-256 recorded; card copy read back and equal.
- [ ] Album launch shows a message, not a crash. Launch with **R** works.
- [ ] Starts with no `Settings.json`, with a valid one, and with one that has a BOM.
- [ ] Splash, menu by pad and touch, new game, load game.
- [ ] Spell training shows the full figure. Held spell does not halve FPS.
- [ ] Ledge and cave areas: no stop on first entry.
- [ ] Every line of a long dialogue ends with its last word.
- [ ] Save twice into one slot, load after a restart. No file is 0 bytes.
- [ ] Ten level changes: note each load time.
- [ ] Exit, start again from the same hbmenu, start a new game.
- [ ] Frame-time record at stock clocks: closed room, gate, hut yard.
- [ ] Logs and FPS counter off by default. No game files and no `libvulkan.a` in the repository.

## 10. What carries over and what does not

**To any port to the original Switch:** the toolchain image and static NVK library; full-memory check; stage timers before opinions; correctness tests for the non-SSE path; joinable threads; safe file replacement; no free-memory query on every graphics allocation; no clock overrides; logs off by default.

**To another UE1 / SurrealEngine game:** engine patches `0003`-`0005` and `0010`, the visibility fixes, ambient-sound preloading, the smaller visibility buffer, the noise check.

**Check again for each game:** which hidden objects drive the camera, which effects rely on capped particles, front end and save format, executable name, audio formats, paths.

**Does not carry over:** FPS figures, class names used for exemptions, map names, and Switch 2 facts such as six cores for the game or 1080p presets.

## 11. Publishing

1. Get the owner's approval for each release.
2. Publish from a clean tree. Leave out game files, `libvulkan.a`, `dist/`, logs and machine paths.
3. Attach the NRO, `SHA256SUMS` and `README.md`. Put SHA-256 and size in the README.
4. Download the published NRO and compare it with the tested file.
5. Say which file was tested. If measurements come from a build with extra logging, say that too.
6. Rebuilds do not match byte for byte: the NRO embeds the `git describe` version, some source paths, file times inside `SurrealEngine.pk3`, and a linker build id.

## 12. Open questions and thin evidence

- The hut yard stays under 30 FPS. No accepted fix exists in this repository.
- Several speed figures come from the host or from counters. They are marked as such.
- Loads over a long session, a second launch, docked mode and a full playthrough are not recorded.
- The empty-copy risk for the slot picture was found by reading source, not by a failed test.

## 13. Where the evidence came from

Project notes: `hp1-switch1-nro.md` (build, figure, speed, clocks, spikes, ledge, dialogue), `hp1-nx-fps-default.md`, `hp1-nx-showfpscounter-nro-build.md`, `hp1-nx-v1.0.2-publish.md`, `nx-autodev-direct-commands.md`, and the `flipendo-*` series for the shared engine. Public text and source: this repository and hp2-nx, read on 2026-12-30. The project notes are private and are not in this repository. No new console run was made for this file.
