# A7800 for Maximus78

Linux and Mac builds of [A7800](https://github.com/7800-devtools/a7800), the Atari 7800 emulator, for use with
[Maximus78](https://github.com/AtariusMaximus/Maximus78-Avalonia). A7800's own downloads are Windows-only; use those on Windows.

This repository doesn't copy A7800's source. It names the exact upstream commit (`UPSTREAM`) and keeps the changes as
patches (`patches/`). GitHub Actions fetches the source, applies the patches and builds it.

## What the patches change

Only what's needed to compile the 2024 source with today's tools; the emulation is untouched:

- Python 3.11+: `open(..., 'rU')` and `array.tostring()` no longer exist.
- GNU make 4.3+: the archive step of the bundled GENie lost a space (`ar ... lib.afile.o`).
- GCC 11+: an ambiguous overload in the bundled sol2 (Lua binding) library.
- Linux: link ALSA explicitly (the bundled PortAudio needs it).

## Building it yourself

```sh
scripts/fetch-source.sh        # pinned source + patches into src-a7800/
scripts/build-linux.sh 1.0     # or scripts/build-mac.sh 1.0
```

Linux needs g++-9 and the SDL2 development packages listed in `scripts/build-linux.sh`; the program needs SDL2,
SDL2_ttf and fontconfig at run time (installed on desktop distros).

## Running

`./a7800 a7800 -cart game.a78` (NTSC) or `./a7800 a7800p -cart game.a78` (PAL). A7800 doesn't need the Atari BIOS file.
In Maximus78, point Folder setup's A7800 folder at the folder holding `a7800`.

## License

A7800 is GPL v2 or later (see the LICENSE.md in each download); the scripts and patches here are under the same terms.
