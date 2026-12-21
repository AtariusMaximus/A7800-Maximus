#!/usr/bin/env bash
# Builds A7800 for macOS (Intel x86-64; runs on Apple Silicon through Rosetta) and packs it as
# dist/a7800-<version>-mac.zip. Needs Xcode command line tools, python3, and SDL2 + SDL2_ttf (Homebrew).
set -euo pipefail
cd "$(dirname "$0")/.."
version=${1:-dev}
[ -d src-a7800 ] || scripts/fetch-source.sh
make -C src-a7800 -j"$(sysctl -n hw.ncpu)" USE_QTDEBUG=0 NO_USE_MIDI=1 NOWERROR=1 PYTHON_EXECUTABLE=python3 \
  OVERRIDE_CC=clang OVERRIDE_CXX=clang++ ARCHOPTS="-stdlib=libc++" USE_LIBSDL=1 \
  SDL_INSTALL_ROOT="$(brew --prefix sdl2)"
out=dist/a7800-$version-mac
rm -rf "$out"; mkdir -p "$out"
bin=$(ls src-a7800/mame64 src-a7800/a7800 2>/dev/null | head -1)
cp "$bin" "$out/a7800"
cp -R src-a7800/hash "$out/" 2>/dev/null || true
cp src-a7800/README.md "$out/README-A7800.md"
cp src-a7800/LICENSE.md "$out/LICENSE.md"
cp README.md "$out/README-A7800-Maximus.md"
(cd dist && zip -qry "$(basename "$out").zip" "$(basename "$out")")
echo "Built $out.zip"
