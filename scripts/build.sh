#!/usr/bin/env bash
# Builds A7800 (current MAME with A7800's changes, 7800 driver only) and packs it as
#   dist/a7800-<version>-<platform>.zip
# Platforms: linux-x64 (Linux), windows-x64 (MSYS2 UCRT64 shell), macos-arm64 / macos-x64 (macOS, needs SDL2:
# set SDL2_PREFIX to an SDL2 install, ideally static, see .github/workflows/build.yml).
set -euo pipefail
cd "$(dirname "$0")/.."
version=${1:-dev}
[ -d src-mame ] || scripts/fetch-source.sh

jobs=$( (nproc || sysctl -n hw.ncpu) 2>/dev/null || echo 2)
args=(SUBTARGET=a7800 SOURCES=src/mame/atari/a7800.cpp USE_QTDEBUG=0 TOOLS=0 NOWERROR=1 REGENIE=1 -j"$jobs")
exe=a7800
case "$(uname -s)" in
  Linux*)  platform=linux-x64 ;;
  MINGW*|MSYS*) platform=windows-x64; exe=a7800.exe ;;
  Darwin*)
    if [ "$(uname -m)" = arm64 ]; then platform=macos-arm64; else platform=macos-x64; fi
    args+=(OSD=sdl USE_LIBSDL=1 SDL_INSTALL_ROOT="${SDL2_PREFIX:?set SDL2_PREFIX}")  # MAME defaults to SDL3 on macOS; A7800's build uses SDL2 everywhere
    export PATH="${SDL2_PREFIX:?set SDL2_PREFIX}/bin:$PATH"
    # some OSD files include <SDL2/SDL.h>, which sdl2-config's -I.../include/SDL2 doesn't cover
    export CPATH="$SDL2_PREFIX/include${CPATH:+:$CPATH}" LIBRARY_PATH="$SDL2_PREFIX/lib${LIBRARY_PATH:+:$LIBRARY_PATH}"
    ;;
  *) echo "unknown system $(uname -s)"; exit 1 ;;
esac

make -C src-mame "${args[@]}"

out=dist/a7800-$version-$platform
rm -rf "$out"; mkdir -p "$out"
cp "src-mame/$exe" "$out/$exe"
strip "$out/$exe" 2>/dev/null || true
mkdir -p "$out/hash" "$out/roms"
cp src-mame/hash/a7800.xml "$out/hash/"
cp -R src-mame/bgfx src-mame/plugins src-mame/artwork "$out/"
cp src-mame/COPYING "$out/COPYING.txt"
cp README.md "$out/README-A7800-Maximus.md"
echo "Put the optional BIOS files and highscre.bin (High Score Cart and XM) here, in a7800.zip." > "$out/roms/README.txt"

if [ "${platform%-*}" = macos ]; then
  # SDL2 is normally linked in statically (the workflow builds it that way). If it's a dylib, ship it alongside.
  lib=$(otool -L "$out/$exe" | awk '/libSDL2/ {print $1}')
  if [ -n "$lib" ]; then
    cp "$SDL2_PREFIX/lib/$(basename "$lib")" "$out/"
    install_name_tool -change "$lib" "@executable_path/$(basename "$lib")" "$out/$exe"
    install_name_tool -id "@executable_path/$(basename "$lib")" "$out/$(basename "$lib")"
    codesign --force -s - "$out/$(basename "$lib")"
  fi
  codesign --force -s - "$out/$exe"
fi

# Smoke test: the program starts and has all eight A7800 machine names that Maximus78 uses.
names=$("$out/$exe" -listfull | awk '{print $1}' | tr -d '\r' | grep -cE '^a7800(p)?(u1|u2|dev)?$' || true)
if [ "$names" != 8 ]; then echo "expected 8 a7800 machines, found $names"; "$out/$exe" -listfull || true; exit 1; fi
echo "Smoke test passed: $("$out/$exe" -version | tr -d '\r')"

(cd dist && rm -f "$(basename "$out").zip" && if command -v zip >/dev/null; then zip -qr "$(basename "$out").zip" "$(basename "$out")"; else 7z a -bd -tzip "$(basename "$out").zip" "$(basename "$out")" >/dev/null; fi)
echo "Built $out.zip"
