#!/usr/bin/env bash
# Builds A7800 for Linux x86-64 and packs it as dist/a7800-<version>-linux-x64.tar.gz.
# Needs: g++-9 (the A7800 source predates newer compilers), python3, libsdl2-dev, libsdl2-ttf-dev,
# libfontconfig1-dev, libxinerama-dev, libxi-dev, libasound2-dev, libpulse-dev.
set -euo pipefail
cd "$(dirname "$0")/.."
# (the 5.2 build lives in legacy/)
version=${1:-dev}
CXX_VER=${CXX_VER:-9}
[ -d src-a7800 ] || legacy/fetch-source.sh
make -C src-a7800 -j"$(nproc)" USE_QTDEBUG=0 NO_USE_MIDI=1 NOWERROR=1 \
  OVERRIDE_CC=gcc-$CXX_VER OVERRIDE_CXX=g++-$CXX_VER
out=dist/a7800-5.2-$version-linux-x64
rm -rf "$out"; mkdir -p "$out"
cp src-a7800/mame64 "$out/a7800"
strip "$out/a7800" || true
cp -R src-a7800/hash "$out/" 2>/dev/null || true
cp src-a7800/README.md "$out/README-A7800.md"
cp src-a7800/LICENSE.md "$out/LICENSE.md"
cp README.md "$out/README-A7800-Maximus.md"
tar -C dist -czf "$out.tar.gz" "$(basename "$out")"
echo "Built $out.tar.gz"
