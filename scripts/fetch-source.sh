#!/usr/bin/env bash
# Checks out the pinned A7800 source into ./src-a7800 and applies this repo's patches.
set -euo pipefail
cd "$(dirname "$0")/.."
url=$(sed -n 1p UPSTREAM); rev=$(sed -n 2p UPSTREAM)
rm -rf src-a7800
git init -q src-a7800
git -C src-a7800 fetch -q --depth 1 "$url" "$rev"
git -C src-a7800 checkout -q FETCH_HEAD
for p in patches/*.patch; do
  echo "Applying $p"
  git -C src-a7800 apply --whitespace=nowarn "../$p"
done
