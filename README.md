# A7800 for Maximus78

Work on [A7800](https://github.com/7800-devtools/a7800), the Atari 7800 emulator, for
[Maximus78](https://github.com/AtariusMaximus/Maximus78-Avalonia).

For playing, use the official A7800 5.2 downloads (Windows, Linux, and Intel Mac):
https://7800.8bitdev.org/index.php/A7800_Emulator#Download_and_Installation_Notes

## Plan

A7800 is a fork of a 2017-era MAME, from before MAME ran natively on Apple Silicon. The goal here is to bring A7800's
enhancements onto current MAME (building only the 7800 driver), which gives native ARM Macs, current compilers and MAME's
window embedding. Current MAME already has XM, XBoarD, the High Score Cart and most of A7800's cartridge types. Still to
port: bankset carts, A7800's controller bus (lightgun, paddles, trak-ball, mice, keypad, driving), the optional BIOS, the
warm/cool/hot palettes and developer (DMA) mode, and the remaining timing fixes. Accuracy will be checked by capturing
screenshots of every PROPack ROM in both emulators and comparing them.

## Building A7800 5.2 with today's tools

This repository doesn't copy A7800's source. It names the exact upstream commit (`UPSTREAM`: the v5.2 release, the same
version as the Windows download) and keeps the changes as patches (`patches/`). GitHub Actions fetches the source, applies the patches and builds it.

## What the patches change

Only what's needed to compile the 2022 source with today's tools; the emulation is untouched:

- Python 3.11+: `open(..., 'rU')` and `array.tostring()` no longer exist.
- GNU make 4.3+: the archive step of the bundled GENie lost a space (`ar ... lib.afile.o`).
- GCC 11+: an ambiguous overload in the bundled sol2 (Lua binding) library.
- Linux: link ALSA explicitly (the bundled PortAudio needs it).

### Building it yourself

```sh
scripts/fetch-source.sh        # pinned source + patches into src-a7800/
scripts/build-linux.sh 1.0
```

Linux needs g++-9 and the SDL2 development packages listed in `scripts/build-linux.sh`; the program needs SDL2,
SDL2_ttf and fontconfig at run time (installed on desktop distros).

## Running

`./a7800 a7800 -cart game.a78` (NTSC) or `./a7800 a7800p -cart game.a78` (PAL). Palettes: `a7800` warm, `a7800u1` cool,
`a7800u2` hot, `a7800dev` developer mode (add `p` after `a7800` for PAL: `a7800pu1`). A7800 doesn't need the Atari BIOS file.
In Maximus78, point Folder setup's A7800 folder at the folder holding `a7800`.

## License

A7800 is GPL v2 or later (see the LICENSE.md in each download); the scripts and patches here are under the same terms.
