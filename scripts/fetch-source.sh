#!/usr/bin/env bash
# Checks out the pinned MAME source (mame/UPSTREAM) into ./src-mame and applies A7800's changes (mame/patches).
set -euo pipefail
cd "$(dirname "$0")/.."
url=$(sed -n 1p mame/UPSTREAM); rev=$(sed -n 2p mame/UPSTREAM)
rm -rf src-mame
git init -q src-mame
git -C src-mame fetch -q --depth 1 "$url" "$rev"
git -C src-mame -c core.autocrlf=false checkout -q FETCH_HEAD
for p in mame/patches/*.patch; do
  echo "Applying $p"
  git -C src-mame apply --whitespace=nowarn "../$p"
done
