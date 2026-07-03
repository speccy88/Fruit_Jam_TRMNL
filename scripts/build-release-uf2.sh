#!/usr/bin/env sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
pico_sdk_default="$HOME/.pico-sdk/sdk/2.2.0"

if [ "${PICO_SDK_PATH:-}" = "" ] || [ ! -f "${PICO_SDK_PATH:-}/pico_sdk_init.cmake" ]; then
  export PICO_SDK_PATH="$pico_sdk_default"
fi

export PATH="$PICO_SDK_PATH/_deps/picotool-build:$PICO_SDK_PATH/_deps/picotool:$HOME/.pico-sdk/picotool/2.1.1/picotool:$HOME/.local/toolchains/arm-gnu-toolchain-14.2.rel1/bin:$HOME/.local/nuttx-tools/kconfig-frontends/bin:$PATH"

"$repo_root/scripts/apply-overlays.sh"

cd "$repo_root/nuttx"
./tools/configure.sh -E -m -a ../apps adafruit-fruit-jam-rp2350:trmnl
make -j"${JOBS:-8}" VERSION_ARG="-v 12.8.0 -b fruit-jam-trmnl"

mkdir -p "$repo_root/release"
cp nuttx.uf2 "$repo_root/release/fruit-jam-trmnl.uf2"
shasum -a 256 "$repo_root/release/fruit-jam-trmnl.uf2"
