# Flipendo Switch 2 diagnostic NRO

**Build:** `-DFLIPENDO_SWITCH2_DIAG=ON`  
**Artifact:** `dist/switch2-diag/Flipendo-Switch2-diag.nro`  
**Log:** `sdmc:/switch/flipendo/startup.log` (unbuffered, flushed every line)

This build keeps the diagnostic graphics and audio limits that reached HP1 `Lev_Tut1`. The playable NRO from the same sources is `dist/switch2-play/Flipendo-Switch2.nro`. In gameplay the left stick moves Harry and the right stick looks with the modern-stick per-frame step. In menus the left stick moves the cursor and ZR clicks. A finger on the screen moves the cursor, including when the cursor stays locked, and holds the same click as ZR until the finger lifts. Spell-learning stick motion stays timed, and the mouse-speed slider scales it. The playable NRO creates Switch audout audio and draws a small top-left FPS counter, including the digits, with a recent frame-time graph during the menu and gameplay; this preserved diagnostic NRO still skips audio. Bindless is unchanged.

This diagnostic rebuild accepts HP1 `System/HP.exe` without matching its SHA-1. Game search still uses only `Games.SearchList` in `sdmc:/switch/flipendo/SurrealEngine/Settings.json`. If that file is missing or `SearchList` is empty, the NRO uses `"SearchList": ["sdmc:/switch/flipendo/games/HP"]`. The Switch Folders tab cannot add a folder.

After `OK audio skipped` the log now flushes `OK after-audio`, then markers for the render subsystem, entry map, start map, login, first frame, and the existing `render targets` stage. After `OK login` the game loop restarts the watchdog (`OK watchdog-restart`) and the first iteration flushes `first loop`, `loop time`, `loop input`, `hp1 begin mods`, `console tick`, `hp1 tick mods`, `level tick`, `calc view`, and `update audio` before `BEGIN first frame`. Fatal `SIGSEGV`/`SIGABRT`/`SIGBUS`/`SIGILL`/`SIGFPE` write `FAIL signal ... stage=...` when those POSIX handlers run. A libounce CPU fault writes `FAIL cpu-exception stage=...` with the fault PC.

Diagnostic `InitDevice` skips `AudioDevice::Create`, so the first-loop `UpdateAudio` must tolerate a null `m_Device`. `USound::CheckSoundSamples` decodes the sound and calls `AddSound` only when that device exists. `PlayMusic` and `StopMusic` also return when the device is null. After `BEGIN update audio` the next expected line is `OK update audio`, then `BEGIN first frame`.

After `OK first loop` the log does not write per-frame present, pad, or loop markers. A is Enter: `OK click a` / `OK release a`. A change of the HP1 menu book page, `bIsOpen`, or `bGamePlaying` writes `OK menu action ...`. Travel writes `OK menu travel`. The click-trace and the 2-second frame watchdog stay off so Lev_Tut1 does not flush `startup.log` every frame, including the ZR-release input dump that ran on every Flipendo fire while `FLIPENDO_SWITCH2_DIAG=ON`. Crash handlers still write `FAIL` lines. Held buttons with no edge write nothing.

## Temporary diagnostic limits

- MSAA forced to `VK_SAMPLE_COUNT_1_BIT`
- Bloom, HDR, debug layer off
- Optional ray query not requested
- Audio device init skipped; later `UpdateAudio`, `PlaySound` sample load, and music start/stop must tolerate a null device
- First launcher present is a magenta clear, then later frames copy the widget bitmap
- Fence and acquire waits are bounded to 2 seconds

## Test steps

1. Copy `Flipendo-Switch2-diag.nro` to the SD, for example `sdmc:/switch/Flipendo-Switch2-diag.nro`.
2. Keep `sdmc:/switch/flipendo/` writable.
3. Launch the diagnostic NRO.
4. If the screen stays black or magenta, exit to hbmenu.
5. Read `sdmc:/switch/flipendo/startup.log`.
6. The last `BEGIN` without a matching `OK` is the stalled stage. `FAIL` lines include `VkResult` when a Vulkan call failed. `FAIL signal` names a POSIX fatal signal and the last begun stage. `FAIL cpu-exception` names a libounce CPU fault and the last begun stage.
7. `WATCHDOG still in <stage>` means that stage did not finish within about 2 seconds. The watchdog is restarted after login for the game loop.
8. After magenta, A is Enter. If a game is listed, that starts the engine. The last log line then shows whether the crash is after audio, during map load, login, or the first loop before `DrawGame`.

Do not treat a host rebuild as a hardware pass.
