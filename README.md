# A7800-Maximus

**An Atari 7800 emulator for Windows, Linux and macOS (Apple Silicon and Intel), based on current MAME.**

A7800-Maximus is [A7800](https://github.com/7800-devtools/a7800), the 7800 homebrew community's emulator, rebuilt on
current MAME. A7800 5.2 is based on a 2017 version of MAME. That version doesn't run natively on Apple Silicon Macs and
doesn't build with today's compilers. This project ports everything A7800 adds for the 7800 to current MAME and builds
only the 7800 driver, so you get a small, fast, native emulator with A7800's accuracy and features.

It runs the whole 7800 library, from the original retail games to the latest homebrews: bankswitching boards, POKEY
and YM2151 sound, the XM expansion and the High Score Cartridge.

> **Provided as is, without support.** A7800-Maximus is shared in the hope that it's useful, with no warranty and no
> promise of fixes, updates or answers to questions. Issues and pull requests may not be looked at. You're welcome to
> fork it and carry it on: [A7800_DESIGN.md](A7800_DESIGN.md) explains how the project works and how to change it.

## Download

Get the latest version from the [Releases page](https://github.com/AtariusMaximus/A7800-Maximus/releases). There is a
zip for each system:

| System | File |
|---|---|
| Windows 10/11 (64-bit) | `a7800-<version>-windows-x64.zip` |
| Linux (x86-64) | `a7800-<version>-linux-x64.zip` |
| macOS, Apple Silicon (M1 and later) | `a7800-<version>-macos-arm64.zip` |
| macOS, Intel | `a7800-<version>-macos-x64.zip` |

Unzip it anywhere. Nothing needs installing.

- **Windows:** the first time you run it, SmartScreen may warn about an unrecognised app. Click *More info*, then
  *Run anyway*.
- **macOS:** the builds aren't notarized, so macOS blocks them at first. In Terminal, clear the download flag on the
  unzipped folder once (drag the folder onto the Terminal window to fill in its path):
  `xattr -dr com.apple.quarantine ~/Downloads/a7800-v6.0-macos-arm64`.
  Or try to run it once, click *Cancel*, then use *Open Anyway* in System Settings > Privacy & Security.
- **Linux:** needs SDL2, SDL2_ttf and fontconfig, which desktop distributions already have.

## Playing a game

```sh
a7800 a7800 -cart "Game.a78"                  # NTSC console
a7800 a7800p -cart "Game.a78"                 # PAL console
a7800 a7800 -cart1 xm -cart2 "Game.a78"       # with the XM expansion
a7800 a7800 -cart1 hiscore -cart2 "Game.a78"  # with the High Score Cartridge
```

The cartridge type is read from the `.a78` header, so you don't need to choose it.

### Consoles

| Machine | NTSC | PAL |
|---|---|---|
| Warm palette (default) | `a7800` | `a7800p` |
| Cool palette | `a7800u1` | `a7800pu1` |
| Hot palette | `a7800u2` | `a7800pu2` |
| Developer mode | `a7800dev` | `a7800pdev` |

Developer mode draws a bar at the left edge of each line that shows how much of the line's time MARIA spent on DMA,
and changes colour when a line runs out of DMA time. It helps when tuning a homebrew's display lists.

### BIOS and High Score Cartridge files

The Atari BIOS is optional. Without it, games start straight away, as they do in A7800. To use the BIOS, or to play
with the XM or the High Score Cartridge, put these files in `roms/a7800.zip` next to the program:

- `7800.u7` (NTSC BIOS) and `7800pal.rom` (PAL BIOS), optional
- `highscre.bin`, needed for `-cart1 xm` and `-cart1 hiscore`

### Controls

| Console | Key |
|---|---|
| Reset | T |
| Select | E |
| Pause | O |
| Difficulty switches | Tab menu > DIP Switches |

| | Player 1 | Player 2 |
|---|---|---|
| Joystick | Arrow keys | I J K L |
| Fire buttons | Z and C | A and D |

Press Tab for MAME's menu, where you can remap keys, set up gamepads and choose controllers.

### Controllers

Each port takes any of the 7800 controllers. Choose them on the command line or in Tab menu > Slot Devices:

```sh
a7800 a7800 -joy1 lightgun -cart "Alien Brigade.a78"
```

`proline_joystick` (default), `vcs_joystick`, `paddle`, `lightgun`, `driving_wheel`, `cx22_trakball`, `keypad`,
`amiga_mouse`, `st_mouse`.

### Video

All of MAME's video options work. For example, `-video bgfx -bgfx_screen_chains crt-geom` gives a CRT look, and
`-nowindow` runs full screen.

## What's included

- Every cartridge type A7800 supports: SuperGame, Activision and Absolute boards, bankset boards, extra RAM, POKEY at
  $450, $800 and $4000, XM (with YM2151 and POKEY), the High Score Cartridge and Versaboard
- The full set of 7800 controllers, on either port
- A7800's MARIA timing: the picture is drawn pixel by pixel as the beam moves, so mid-line colour and mode changes show
  where they happen, with the same DMA limits as A7800
- Warm, cool and hot palettes, and developer mode
- Optional BIOS
- Current MAME's features, such as the debugger (`-debug`), BGFX shaders, cheats, input recording and gamepad support

## Accuracy

The emulator is checked against A7800 5.2 by running every ROM in Trebor's 7800 ROM PROPack (1309 retail games,
homebrews, hacks, demos and prototypes) in both, with the same inputs at the same moments, and comparing screenshots
pixel by pixel. 980 match exactly in every screenshot. 221 more have identical title screens and drift apart later in
play, because a tiny timing difference changes a game's random numbers. Every ROM that runs in A7800 5.2 also runs
here, and a few prototypes and hacks that 5.2 can't run work too. Details:
[tools/compare/RESULTS.md](tools/compare/RESULTS.md).

## Front ends

A7800-Maximus is the emulator for [Maximus78](https://github.com/AtariusMaximus/Maximus78), a game browser
and launcher for the 7800 with screenshots, box art, manuals and high scores. It also works on its own from the command
line, or with any front end that supports A7800 5.2, since the machine names and options are the same.

## Building from source

This repository doesn't copy MAME. [mame/UPSTREAM](mame/UPSTREAM) names the MAME commit it builds on, and
[mame/patches](mame/patches) holds A7800's changes as a short series of patches:

1. Cartridge slot: A7800's board types and header handling
2. Controller ports: all 7800 controllers
3. 7800 driver and MARIA: timing, palettes, developer mode, optional BIOS
4. A7800 defaults: program name, ROM path, windowed mode, keys
5. WSYNC timing, matching A7800 5.2
6. ROM loading: find `highscre.bin` in `roms/a7800.zip`, as A7800 5.2 did
7. ROM loading: a missing optional BIOS is not a warning, as in A7800 5.2

Before changing anything, read [A7800_DESIGN.md](A7800_DESIGN.md): how the build works, step-by-step recipes, the
command-line options front ends rely on, and lessons from earlier changes.

```sh
scripts/fetch-source.sh   # MAME at the pinned commit with the patches applied, in src-mame/
scripts/build.sh 6.0      # builds and packs dist/a7800-6.0-<system>.zip
```

- **Linux:** GCC 11 or later, Python 3, and the SDL2, SDL2_ttf, fontconfig, Xinerama, Xi, ALSA and PulseAudio
  development packages.
- **Windows:** an [MSYS2](https://www.msys2.org/) MINGW64 shell with `git make zip mingw-w64-x86_64-gcc
  mingw-w64-x86_64-python`.
- **macOS:** Xcode command line tools and SDL2. Set `SDL2_PREFIX` to an SDL2 install. A static build is best, so the
  program runs without Homebrew.

[GitHub Actions](.github/workflows/build.yml) builds all four systems on every push. Pushing a version tag (such as
`v6.0`) publishes a release with the four zips.

To change the emulator: run `scripts/fetch-source.sh`, commit your changes inside `src-mame`, then update the patches
with `git -C src-mame format-patch <commit in mame/UPSTREAM> -o ../mame/patches`.

### Comparing with A7800 5.2

[tools/compare](tools/compare) runs a folder of ROMs in two emulators and compares their screenshots:

```sh
python3 tools/compare/compare.py --ref path/to/a7800-5.2 --new path/to/a7800 \
    --roms path/to/roms --rompath path/to/bios --out /tmp/compare -j 4
```

It writes `report.md` and `report.csv`. Both emulators need a display (Xvfb on a server). A Linux build of A7800 5.2
to compare against comes from [legacy/](legacy), or from the *Legacy A7800 5.2* workflow.

## Credits

- [A7800](https://github.com/7800-devtools/a7800) by Mike Saarna and the 7800 development community, whose 7800
  emulation work this is built on
- [MAME](https://www.mamedev.org/) and its developers
- Trebor's 7800 ROM PROPack, used for testing

## License

GPL version 2 or later, the same as MAME and A7800. Each download includes `COPYING.txt`. As the GPL says, the program
is provided without any warranty, and this project offers no support (see the note at the top).
