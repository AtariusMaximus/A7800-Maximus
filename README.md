# A7800 for Maximus78

[A7800](https://github.com/7800-devtools/a7800), the Atari 7800 emulator, rebuilt on current MAME for
[Maximus78](https://github.com/AtariusMaximus/Maximus78-Avalonia). It runs natively on Windows, Linux, Apple Silicon
Macs and Intel Macs.

A7800 5.2 is a fork of MAME 0.188 (2017). This repository carries A7800's 7800 changes over to current MAME and builds
only the 7800 driver:

- Cartridges: A7800's bankset carts, POKEY at $450 and $800, SuperGame/Activision/Absolute mappers, XM (with YM2151 and
  POKEY), the High Score Cart and Versaboard, chosen from the .a78 header the way A7800 does it.
- Controllers: ProLine and VCS joysticks, paddles, lightgun, driving wheel, CX22 trak-ball, keypad, Amiga and ST mice
  (`-joy1` / `-joy2` options, or the slot menu).
- Video: A7800's MARIA timing (pixel-by-pixel output, DMA limits), warm/cool/hot palettes and developer mode, which shows
  MARIA's DMA use on each line.
- The Atari BIOS is optional, as in A7800.
- A7800's defaults: rompath `bios;roms`, windowed, mouse and cheats on, A7800's keys.

## Machine names

Same as A7800 5.2, so Maximus78 needs no change: `a7800` (warm palette), `a7800u1` (cool), `a7800u2` (hot),
`a7800dev` (developer mode); add `p` after `a7800` for PAL (`a7800p`, `a7800pu1`, `a7800pu2`, `a7800pdev`).

```sh
a7800 a7800 -cart game.a78                 # NTSC
a7800 a7800p -cart game.a78                # PAL
a7800 a7800 -cart1 xm -cart2 game.a78      # XM (needs highscre.bin)
a7800 a7800 -cart1 hiscore -cart2 game.a78 # High Score Cart (needs highscre.bin)
```

Put `highscre.bin` and the optional BIOS files (`7800.u7`, `7800pal.rom`) in `roms/a7800.zip`.

## Downloads

Each GitHub release has a zip for Windows, Linux, Apple Silicon Mac and Intel Mac. Unzip it anywhere and point
Maximus78's Folder setup at that folder. The Linux build needs SDL2, SDL2_ttf and fontconfig (installed on desktop
distros). On a Mac, the first launch may need right-click > Open, because the build isn't notarized.

## How it's built

The repository doesn't copy MAME. `mame/UPSTREAM` names the exact MAME commit, and `mame/patches/` holds A7800's
changes as patches (cart bus, controller bus, driver and MARIA, front-end defaults, WSYNC timing). GitHub Actions fetches MAME,
applies the patches and builds each platform. Pushing a tag such as `v6.0` makes a release with all four zips.

```sh
scripts/fetch-source.sh   # MAME at the pinned commit + patches, into src-mame/
scripts/build.sh 6.0      # builds and packs dist/a7800-6.0-<platform>.zip
```

Linux needs GCC 11 or later and the SDL2 development packages listed in `.github/workflows/build.yml`. Windows builds in
an MSYS2 MINGW64 shell. macOS needs an SDL2 build (`SDL2_PREFIX`); the workflow builds it statically.

To change the emulator: run `scripts/fetch-source.sh`, commit your changes in `src-mame`, then regenerate the patches
with `git -C src-mame format-patch <commit in mame/UPSTREAM> -o ../mame/patches`.

## Accuracy check

`tools/compare` runs every ROM in A7800 5.2 and in this build with the same inputs at the same frames, takes four
screenshots (title screen and three in play), and compares them pixel by pixel:

```sh
python3 tools/compare/compare.py --ref path/to/a7800-5.2 --new path/to/a7800 \
    --roms "path/to/PROPack" --rompath path/to/roms --out /tmp/compare -j 4
```

It writes `report.md` and `report.csv`. Both emulators need an X display (Xvfb on a server).

Result for all 1309 PROPack v8.17 ROMs: [tools/compare/RESULTS.md](tools/compare/RESULTS.md). 980 match 5.2 in all four
screenshots, 221 more have identical title screens, and no ROM that runs in 5.2 fails here.

## A7800 5.2

The old 5.2 build (MAME 0.188 with build fixes for today's compilers) is kept in `legacy/` as the comparison reference.
The `Legacy A7800 5.2` workflow builds it for Linux.

## License

MAME and A7800 are GPL v2 or later (`COPYING.txt` in each download). The scripts and patches here are under the same terms.
