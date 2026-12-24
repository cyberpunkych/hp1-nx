# First Flipendo Switch 2 hardware run

**When:** 2026-12-22 Europe/Moscow  
**Reporter:** Mikhail  
**Source commit tested:** `5c83573`  
**Hardware result:** not independently re-run here.

## Observed on device

- `Flipendo-Switch2.nro` launches
- Screen stays black
- `sdmc:/switch/flipendo/SurrealEngine/Settings.json` is created
- Settings select Vulkan and MSAA4x
- `SE-Log-LastRun.txt` is absent
- `CrashReports/` exists and is empty

## Host-side reading of that evidence

`SE-Log-LastRun.txt` is written only in `Engine::~Engine()`, after a game session. The launcher writes `Settings.json` on exit. Empty `CrashReports` is created at startup. The first run therefore reached launcher settings save and did not complete an Engine session.

The launcher draws with `BitmapCanvas`. On the `5c83573` NRO, `SwitchDisplayWindow::PresentBitmap` discards those pixels. That is enough to produce a black screen even if startup continued.

Bindless was not rewritten. MSAA4x in Settings.json is the stored game-renderer default; the launcher does not use that path.

## Preserved artifacts

Original packaged bytes SHA-256 `0c47c7e6d2df4b956c4a773ecf547be403f327f4c2d9395dc6ab9badfc12c008` were overwritten on the host during a later rebuild. A rebuild of the same `5c83573` sources is kept at:

- `dist/switch2/Flipendo-Switch2.nro`
- `dist/switch2-hw-blackscreen/Flipendo-Switch2.nro`

Rebuild size matches 23711868 bytes. Rebuild SHA-256 is `85c185f90018cbc9d9c123a83c557773d98749c7fd7b3549b2fc9cad3f10c97b` because NRO packaging is not bit-reproducible.

Git tag: `hw-flipendo-blackscreen-5c83573`

## Diagnostic NRO

`dist/switch2-diag/Flipendo-Switch2-diag.nro` writes unbuffered `sdmc:/switch/flipendo/startup.log` with BEGIN/OK/FAIL markers, disables MSAA/bloom/HDR/debug-layer/audio, and presents a magenta clear on the first launcher frame.

Hardware boot of the diagnostic NRO is not verified.
