# PK3 packaging — host zipdir vs Switch 2 engine

**Baseline:** Flipendo audit `c2e233d` + SurrealEngine `e679ce6f`  
**Game data:** none. Validation uses `testdata/synthetic-pk3/` and the engine’s own `src/engine/Resources/` UI files.

---

## 1. What a pk3 is here

`SurrealEngine.pk3` is a ZIP archive of widget/UI resources. It is **not** a UE1 `.u` / `.utx` package and it is **not** Harry Potter game data.

At runtime, `ResourceLoaderPK3` (`src/engine/SurrealEngine/UI/WidgetResourceData.cpp`) opens `SurrealEngine.pk3` next to the executable (`OS::executable_path()`). On Linux it also tries `/usr/share/surrealengine/`, XDG data, and `~/.surrealengine`. Fonts loaded from the archive:

| Path in pk3 | Role |
| --- | --- |
| `theme/Theme.css` | widget stylesheet |
| `noto/NotoSans-Regular.ttf` | UI font |
| `noto/NotoSansArmenian-Regular.ttf` | UI font |
| `noto/NotoSansGeorgian-Regular.ttf` | UI font |
| `nerik/Nerik-normal.ttf` | UI font |

The loader also asks for `noto/notosans-regular.ttf` (lowercase). The archive members use the mixed-case names above. miniz lookup is case-sensitive unless flags say otherwise; that mismatch is a pre-existing engine issue and is out of scope for this packaging work.

---

## 2. How the archive is built

Upstream rule in `src/engine/CMakeLists.txt`:

1. `add_executable(zipdir …)` from `Tools/Zipdir/*` + `Thirdparty/miniz`.
2. `add_zip(SurrealEngine.pk3 ${CMAKE_CURRENT_SOURCE_DIR}/Resources)`.
3. Custom command: `zipdir ${CMAKE_BINARY_DIR}/SurrealEngine.pk3 ${ZIP_DIR}`.
4. Target `Resources` (ALL) depends on the pk3. `SurrealEngine` and `SurrealEditor` depend on `Resources`.
5. After a successful engine link, a POST_BUILD copies the pk3 next to the binary (non-Apple).

`zipdir` (`Tools/Zipdir/Zipdir.cpp`):

- CLI: `zipdir <zipfilename> <resourcedir>`
- Recurses with `Directory::files` / `Directory::folders`
- Adds every file with compression (`addFile(..., true, ...)`) via miniz `MZ_BEST_SPEED`
- Member names use `/` (`FilePath::forceSlash`) and are **relative to the resource root** (no leading `Resources/`)
- Empty directories are not stored
- Does **not** pass last-modified time, so miniz stamps members with pack time. Two packs of the same tree are **not** bit-identical. Validate names and uncompressed payloads, not the pk3 SHA-256 as a content hash.

---

## 3. Why the Switch 2 feasibility build failed

CMake documentation for `add_custom_command(COMMAND …)`:

> If COMMAND specifies an executable target name, it will automatically be replaced by the location of the executable created at build time if either of the following is true:
> - The target is not being cross-compiled
> - The target is being cross-compiled and an emulator is provided (`CROSSCOMPILING_EMULATOR`)
> If neither of the above conditions are met, it is assumed that the command name is a program to be found on the `PATH` at build time.

Observed ninja rules:

| Build | pk3 command |
| --- | --- |
| Linux `build-linux-ref` | `/…/build-linux-ref/zipdir …/SurrealEngine.pk3 …/Resources` |
| Switch `build-switch2-feas` | `zipdir …/SurrealEngine.pk3 …/Resources` → `/bin/sh: 1: zipdir: not found` |

The feasibility compile **did** link `zipdir.elf` (AArch64). CMake refused to substitute that target because it cannot run on the x86_64 host, and left the bare name `zipdir`. Putting `zipdir.elf` on `PATH` would still be wrong: this workstream **does not execute ARM64 tools on the host**.

A second upstream quirk: the pk3 custom command `DEPENDS zipdir` only. Resource file changes did not rebuild the pk3 unless `Resources` later `touch`ed the zipdir binary. The Flipendo patch lists `ZIP_SRCS` as dependencies and uses `CONFIGURE_DEPENDS` on the glob.

---

## 4. Fix

When `CMAKE_CROSSCOMPILING`:

- Do **not** add an AArch64 `zipdir` / `zipdir.elf` target.
- Build zipdir with `/usr/bin/gcc` and `/usr/bin/g++` into `${CMAKE_BINARY_DIR}/host-tools/zipdir` via `src/cmake/host-zipdir/` (native CMake, toolchain file cleared).
- Pack with that host binary path.

When not cross-compiling (Linux desktop):

- Keep `add_executable(zipdir)`.
- Invoke `$<TARGET_FILE:zipdir>` instead of the bare name.

Engine change lives in `src/surreal-patches/0100-knowwonder-core.patch` because `routes.txt` assigns `CMakeLists.txt` to that patch. Host CMake, scripts, synthetic fixtures, and this document live in the Flipendo tree.

`/usr/bin/cmake` is required for the nested host configure so `aarch64-none-elf-cmake` cannot inject `Switch2.cmake`. Do not pass `-DCMAKE_SYSTEM_NAME=Linux` on a Linux host: CMake then sets `CMAKE_CROSSCOMPILING` even though host and target names match. Clear `CMAKE_TOOLCHAIN_FILE` and name `/usr/bin/gcc` / `/usr/bin/g++` instead. After `source switch2vars.sh`, also drop `CFLAGS`/`CXXFLAGS`; those carry `-mcpu=cortex-a78c` and would make the host gcc fail.

---

## 5. Reproducible commands

From the repository root:

```sh
# Host zipdir + synthetic pk3 (no engine cross-compile, no game files)
bash tools/switch2/validate-synthetic-pk3.sh

# Native Linux zipdir + SurrealEngine.pk3 from engine Resources
bash tools/switch2/build-linux-pk3.sh

# Switch 2 cross configure; host zipdir; Resources/pk3 only
# Uses docker image ounce-devkit:latest (not rebuilt, not pruned).
# Bind-mounts this worktree and the main Flipendo .git at their host paths
# so the submodule gitdir resolves; sibling working trees are not mounted.
bash tools/switch2/build-switch2-pk3.sh
```

Guards:

- `tools/switch2/require-host-zipdir.sh` inspects `file(1)` and refuses AArch64. It does not execute the binary.
- Switch packaging fails if `zipdir.elf` is produced or mentioned in the build log.
- Scripts never invoke `qemu-aarch64`.

Synthetic fixture (`testdata/synthetic-pk3/`):

```
README.txt
root.txt
nested/dir/hello.txt
theme/Theme.css
```

---

## 6. What this workstream does not do

- Shipping or packing commercial HP1/HP2 files.
- Running any AArch64 executable on the host.
- Claiming a hardware boot. NRO conversion is `tools/switch2/package-nro.sh`.
