#!/usr/bin/env sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)

if [ ! -d "$repo_root/nuttx" ] || [ ! -d "$repo_root/apps" ]; then
  echo "error: run git submodule update --init --recursive first" >&2
  exit 1
fi

cp -R "$repo_root/overlays/apps/." "$repo_root/apps/"
cp -R "$repo_root/overlays/nuttx/." "$repo_root/nuttx/"

echo "Applied Fruit Jam TRMNL overlays into nuttx/ and apps/."
