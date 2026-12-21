# A7800-Maximus design notes (for coding agents)

Read this before changing anything in this repository. It explains how the project is put together, how to make the
common changes safely, and the mistakes that have already cost time. It is written for AI coding agents, including
less capable ones, so it spells things out. Humans are welcome too.

If you only read one section, read [Rules](#rules) and [Hard-won lessons](#hard-won-lessons).

## What this project is

- **A7800** is the 7800 homebrew community's Atari 7800 emulator ([7800-devtools/a7800](https://github.com/7800-devtools/a7800)).
  Version 5.2 is a fork of MAME 0.188 (2017). It no longer builds with current compilers and has no Apple Silicon build.
- **A7800-Maximus** (this repo) ports A7800's 7800-specific changes onto **current MAME** and builds **only the 7800
  driver**. Versions start at 6.0. It behaves like A7800 5.2: same machine names, same command-line options.
- It is the emulator that the **Maximus78** front end launches. Maximus78 builds command lines and reads A7800's
  console output, so the command-line behaviour is a contract (see [Front-end contract](#front-end-contract)).
- The project is provided **as is, without support** (see the README).

## Repository map

```
mame/UPSTREAM        line 1: MAME git URL, line 2: the pinned MAME commit everything is built on
mame/patches/        A7800's changes, as git format-patch files applied in order (0001, 0002, ...)
scripts/fetch-source.sh   clones MAME at the pinned commit into src-mame/ and applies every patch
scripts/build.sh     builds src-mame (7800 driver only), packs dist/a7800-<version>-<platform>.zip, smoke-tests it
.github/workflows/build.yml       CI: Linux, Windows, macOS arm64 and x64 on every push and PR; release on v* tags
.github/workflows/legacy-5.2.yml  builds the old A7800 5.2 for Linux, as the comparison reference (manual run)
legacy/              how to build A7800 5.2 itself (pinned upstream commit + one build-fix patch)
tools/compare/       runs ROMs in two emulators with identical input and compares screenshots pixel by pixel
.gitattributes       keeps *.patch byte-exact (no line-ending conversion). Do not remove.
```

`src-mame/` and `dist/` are build output. They are git-ignored and must never be committed. **The patches are the
source of truth.** There is no copy of MAME in this repo.

### What each patch does

| Patch | What it changes |
|---|---|
| 0001 | Cartridge bus: A7800's board types (bankset, POKEY at $450/$800, XM, Versaboard), header decoding, and A7800's two-entry software list `hash/a7800.xml` (`hiscore` and `xm`) |
| 0002 | Controller ports: ProLine and VCS joysticks, paddles, light gun, wheel, trackball, keypad, mice |
| 0003 | The 7800 driver and MARIA: pixel-by-pixel output, A7800 DMA timing, optional BIOS, warm/cool/hot palettes, developer mode, all 8 machine names |
| 0004 | Front-end defaults: program name `a7800`, rompath `bios;roms`, windowed, A7800's keys |
| 0005 | WSYNC releases the CPU one cycle earlier, matching A7800 5.2 (mid-line writes after WSYNC were 2 pixels late) |
| 0006 | ROM loading also searches `<rompath>/a7800.zip` for software-list items, as MAME 0.188 did, so `highscre.bin` is found there |
| 0007 | A missing optional ROM (the BIOS) is only logged with `-verbose`, not a warning, so no "ROMs are incorrect" screen |

When you add a patch, add a row here and to the list in the README.

## Rules

1. **Change emulator code only through patches.** Edit inside `src-mame/`, commit there, export with
   `git format-patch`, commit the `.patch` file. Never hand-edit a `.patch` file's diff lines unless you know exactly
   what you are doing: a wrong line count breaks `git apply` for everyone.
2. **Patches must stay LF and byte-exact.** `.gitattributes` has `*.patch -text`. On Windows, set
   `git config core.autocrlf false` before creating patches. A patch with CRLF line endings fails in CI with
   "patch does not apply" or "corrupt patch".
3. **Keep the 8 machine names:** `a7800`, `a7800u1`, `a7800u2`, `a7800dev`, `a7800p`, `a7800pu1`, `a7800pu2`,
   `a7800pdev`. `build.sh` fails the build if any are missing, on purpose. Front ends depend on them.
4. **Keep the command-line options front ends send working** (list below). If a MAME update renames an option, add
   compatibility instead of breaking it.
5. **Never put Atari ROM files in this repo or in release zips** (BIOS files, `highscre.bin`). They are Atari's
   copyrighted ROMs. Releases ship an empty `roms/` folder with a README, on purpose.
6. **Test in CI, not only locally.** All four platforms must build. A change that builds on Linux can still fail on
   Windows (MSYS2) or macOS (clang, SDL2).
7. **Releases are made by the repository owner** by creating a `v*` tag on `main` (for example on the GitHub Releases
   page). The workflow then builds and attaches the four zips. Agents open pull requests and do not create releases.
8. Commit messages: say what changed and why, in plain words. Do not include links to AI chat sessions.

## How a build works

1. `scripts/fetch-source.sh` reads `mame/UPSTREAM`, does a shallow fetch of that one MAME commit into `src-mame/`,
   and runs `git apply` for each `mame/patches/*.patch` in name order. It deletes any existing `src-mame/` first.
2. `scripts/build.sh <version>` runs `make` in `src-mame` with `SUBTARGET=a7800 SOURCES=src/mame/atari/a7800.cpp`
   (only the 7800 driver, so it takes minutes, not hours), then copies into `dist/a7800-<version>-<platform>/`:
   the program, `hash/a7800.xml`, `bgfx/`, `plugins/`, `artwork/`, `COPYING.txt`, the README, and an empty
   `roms/README.txt`.
3. **Smoke test:** the packaged program must start and list all 8 machine names, or the build fails.
4. The folder is zipped as `dist/a7800-<version>-<platform>.zip`.

Platforms (see `build.yml` for the exact steps):

- **Linux:** Ubuntu 22.04 (older glibc, so the binary runs on more distros), GCC, SDL2 dev packages.
- **Windows:** MSYS2 **MINGW64** shell, `mingw-w64-x86_64-gcc`. (A comment in `build.sh` says UCRT64; the workflow
  uses MINGW64. MINGW64 is what is tested.)
- **macOS arm64 and x64:** SDL2 is built from source as a **static** library in CI, so the app runs without
  Homebrew. MAME defaults to SDL3 on macOS, so `build.sh` forces `OSD=sdl USE_LIBSDL=1 SDL_INSTALL_ROOT=...` and adds
  SDL2's include folder to `CPATH` (some files include `<SDL2/SDL.h>`). Binaries are ad-hoc signed, not notarized.

A full CI run takes roughly 20 minutes. Each platform's zip is attached to the run as an artifact
(`a7800-windows-x64` and so on), which is the easiest way to get a test build without a local toolchain.

## Recipes

### Change the emulator

```sh
scripts/fetch-source.sh                     # fresh src-mame with all patches applied (uncommitted)
cd src-mame
git add -A && git commit -qm "patched"      # baseline: upstream + existing patches
# ... edit files ...
git -c core.autocrlf=false commit -am "a7800: <what and why>"
git format-patch -1 --stdout > ../mame/patches/000N-short-name.patch   # N = next number
cd ..
```

Then: add a row to the patch table above and to the README list, push a branch, open a PR, and wait for all four
CI builds. Check that the new patch applies after the existing ones (CI does this for you; `fetch-source.sh` stops
at the first patch that fails).

To change what an **existing** patch does, it is usually safer to add a new small patch on top than to rewrite the
old one. Rewrite only if the new patch would undo most of the old one.

### Update to a newer MAME

1. Change line 2 of `mame/UPSTREAM` to the new commit.
2. Run `scripts/fetch-source.sh`. Where a patch fails, apply it with `git apply --3way` (or `--reject`) inside
   `src-mame`, fix the conflicts, commit, and regenerate that patch.
3. Build, then run the accuracy comparison (below) against A7800 5.2 and against the previous 6.x release. Look for
   ROMs that ran before and fail now, not for small drift (see lessons).
4. Check the command-line options still work: run each option from the front-end list with `-seconds_to_run 5`.

### Test without changing the user's setup

```sh
a7800 a7800 -cart game.a78 -seconds_to_run 5 -verbose \
      -cfg_directory /tmp/cfg -nvram_directory /tmp/nv -rompath /tmp/romfiles
```

- Exit code 0 means it ran for 5 seconds. Code 2 is "missing files". Code 6 is "unknown option".
- `-cfg_directory` and `-nvram_directory` keep test runs from changing the user's saved settings and high scores.
- `-rompath` points at a folder with a test `a7800.zip`, so you can test with and without the BIOS and
  `highscre.bin` without touching the install.
- Screenshots without a person: pass `-autoboot_script snap.lua -snapshot_directory out` with

  ```lua
  local frames = 0
  _snapsub = emu.add_machine_frame_notifier(function()   -- keep the subscription in a global, or it is collected
    frames = frames + 1
    if frames == 200 then manager.machine.video:snapshot() end
  end)
  ```

  Snapshots show the emulated screen **without** bgfx shaders, so they can't show whether a video filter applied.

### Accuracy comparison with A7800 5.2

`tools/compare/compare.py` runs every ROM in a folder in both emulators with the same scripted input
(`shots.lua`) and compares four screenshots per ROM. It needs a display (Xvfb on a server) and a Linux build of 5.2
(from `legacy/` or the *Legacy A7800 5.2* workflow). Results for PROPack v8.17 are in `tools/compare/RESULTS.md`.
It ran **plain cartridges and XM only, with no BIOS**; also test `-cart1 hiscore` separately (see lessons).

## Front-end contract

Maximus78 (and other A7800 5.2 front ends) start A7800 with the **A7800 folder as the working directory** and these
arguments. All of them must keep working:

| Purpose | Arguments |
|---|---|
| Machine | first argument: one of the 8 machine names |
| Plain game | `-cart <rom>` |
| High Score Cartridge | `-cart1 hiscore -cart2 <rom>` |
| XM expansion | `-cart1 xm -cart2 <rom>` |
| Debugger | `-debug` |
| Compatibility video | `-video d3d` (Windows) or `-video opengl` |
| Video filters | `-video bgfx -bgfx_screen_chains <name>`, where name is `none`, `crt-geom`, `crt-geom-deluxe`, `super-eagle`, `hlsl`, `hq2x` or `hq4x` |
| Picture | `-triplebuffer` (Windows), `-waitvsync`, `-nowindow` (full screen), `-nokeepaspect` (stretch) |

Users also pass `-joy1 <type>` / `-joy2 <type>` for controllers (`proline_joystick`, `paddle`, `lightgun`, ...), as
the README documents.

Maximus78 reads A7800's stdout and stderr and shows the last lines when it exits with an error, and looks for
"Required files are missing" and "NOT FOUND" to explain missing files. Keep MAME's wording of those messages.

`hiscore` and `xm` are items in A7800's software list `hash/a7800.xml` (patch 0001); both need `highscre.bin`.

## ROM files A7800 uses

None of these ship with A7800. Users supply them in `roms/a7800.zip` next to the program (the default rompath is
`bios;roms`, relative to the working directory).

| File | CRC32 | Needed for |
|---|---|---|
| `highscre.bin` | 9be408d3 | `-cart1 hiscore` and `-cart1 xm` (**required**: without it A7800 exits with code 2) |
| `7800.u7` | 5d13730c | NTSC BIOS, optional (`-bios a7800`) |
| `c300558-001a.u7` | a0e10edf | prototype NTSC BIOS, optional (`-bios a7800pr`) |
| `7800pal.rom` | d5b61170 | PAL BIOS, optional |

Where `highscre.bin` is searched (6.1 and later): in each rompath folder, `a7800.zip` (patch 0006), then `hiscore/`
or `xm/` folders and zips, and `a7800/hiscore/`. The `-verbose` output and the error line list the places tried.
Users can get these files from the first post of the AtariAge A7800 thread:
https://forums.atariage.com/topic/268458-a7800-the-atari-7800-emulator/

## Hard-won lessons

Each of these cost real time. Check your change against them.

1. **Patches broke on Windows because of line endings.** Git converted LF to CRLF on checkout, and `git apply`
   rejected the patches. Fixed with `*.patch -text` in `.gitattributes`. Keep it, and create patches with
   `core.autocrlf=false`.
2. **Current MAME searches different places than MAME 0.188.** 6.0 looked for `highscre.bin` only in
   `roms/hiscore/` and `roms/a7800/hiscore/`. Everyone's existing setup has it in `roms/a7800.zip`, so 1942 and other
   High Score Cart / XM games failed with "Required files are missing" (patch 0006). When MAME changes ROM loading,
   test with a real 5.2-style `roms/a7800.zip`.
3. **The accuracy check missed it** because its rompath wasn't a 5.2-style `roms/a7800.zip`. Always test the High
   Score Cart and XM paths, with the files present **and** absent, using a 5.2-style folder layout.
4. **Current MAME warns about missing optional ROMs.** With no BIOS, every game opened with a "ROMs/disk images for
   this system are incorrect" screen, which A7800 users had never seen (patch 0007). There is no `-skip_warnings`
   command-line option (it is a `ui.ini` setting and does not cover this case anyway).
5. **One CPU cycle matters.** Current MAME releases a CPU waiting on a trigger one cycle later than 0.188, so writes
   after WSYNC landed 2 pixels late (patch 0005). Its 6502 also samples interrupts one cycle earlier and takes 5 more
   cycles to reset, as the real chip does. Those two are **more** accurate and were kept.
6. **"Later play drifts" is not a bug.** A one-cycle difference changes a game's random numbers, so screenshots
   taken later in play differ even when both emulators are correct. Judge accuracy by the title screen and by
   whether the game runs. Don't chase identical gameplay frames.
7. **Unknown bgfx chain names are silently ignored.** MAME falls back to no filter with exit code 0 and no message,
   even with `-verbose`. A filter can't be tested by exit code; check that `bgfx/chains/**/<name>.json` exists
   (chains are found by file name, including in subfolders such as `eagle/` and `hqx/`) and look at the screen.
8. **macOS builds need SDL2 forced.** MAME now defaults to SDL3 there. Without `OSD=sdl USE_LIBSDL=1` and the
   `CPATH` include, the build fails or links the wrong SDL. Build SDL2 statically so users don't need Homebrew.
9. **A build can succeed without being A7800.** The smoke test requires all 8 A7800 machine names, so a build where
   a patch didn't take effect fails instead of shipping. Don't weaken the check to make a build pass.
10. **Release zips ship an empty `roms/` folder.** Users upgrading from 5.2 need to copy their `roms/a7800.zip`.
    Front ends should check for `highscre.bin` before launching High Score Cart or XM games (Maximus78 does).
11. **Full screen (`-nowindow`) with Direct3D crashed once on Windows** (D3D error 8876086C, then an access
    violation) and did not repeat in 7 more runs. If you see it again, note the GPU, driver and display scaling.

## Before you open a pull request

- [ ] The change is in a new or updated `mame/patches/*.patch`, with LF line endings.
- [ ] `scripts/fetch-source.sh` applies every patch cleanly from scratch.
- [ ] All four CI builds pass, including the smoke test.
- [ ] The options in the front-end contract still work (run them with `-seconds_to_run 5`).
- [ ] If timing or video changed: the comparison was run, and no ROM that ran before fails now.
- [ ] The patch table in this file and the list in the README are updated.
- [ ] No Atari ROM files were added anywhere.
