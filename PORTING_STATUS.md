# Flipendo Switch 2 — porting status

**Updated:** 2026-12-23 Europe/Moscow  
**Verdict:** Playable HP1 NRO SHA-256 `c233b12857fec49dbf7698c50f73322e42a9df76cb93ac11d069e8fef21b3954`. If `Settings.json` is missing or `SearchList` is empty, the NRO uses `"SearchList": ["sdmc:/switch/flipendo/games/HP"]`. HP1/HP2 detection accepts `HP.exe` / `Game.exe` without matching a checksum. The release NRO has no NX2 Capture, shows an English copyright splash with `Press A to continue`, starts the selected game on that A press, and embeds an original NRO icon.

The published NRO keeps:

- write-through save packages (`PackageStreamWriter::WriteBytes` writes the temp file during serialize)
- authored live particles on the spell-training pattern
- ZR-release hitch gate (`SwitchStartupClickTrace()` returns false)

Game files are not in this repository. Users copy their own install to `sdmc:/switch/flipendo/games/HP/`. If `Settings.json` is missing or `SearchList` is empty, the NRO uses `"SearchList": ["sdmc:/switch/flipendo/games/HP"]`. See `README.md`.

| Milestone | Status |
| --- | --- |
| Switch compile and NRO packaging | Done |
| Vulkan present, pad, touch, audio | In the playable NRO |
| Playable HP1 | Playable after supplying user-owned game files |
| HP2 | Same engine paths; not the focus of this release |

Pins:

- SurrealEngine `e679ce6f9f914eef3209b484971aa56bceb4d54b`
- Flipendo desktop base `v1.11`
