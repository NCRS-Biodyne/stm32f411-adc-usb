#!/usr/bin/env bash
# Downloads the STM32CubeF4 package (HAL + CMSIS + USB Device library) into
# ./STM32CubeF4, which the Makefile references by default.
set -euo pipefail

DEST="${1:-STM32CubeF4}"
VER="${CUBE_F4_VER:-v1.28.0}"
URL="https://github.com/STMicroelectronics/STM32CubeF4.git"

if [ -d "$DEST/Drivers" ]; then
  echo "STM32CubeF4 already present in '$DEST' — nothing to do."
  exit 0
fi

echo "Cloning STM32CubeF4 $VER (shallow) into '$DEST'..."
git clone --depth 1 --branch "$VER" "$URL" "$DEST"

# HAL driver and CMSIS device headers are git submodules — fetch only those two.
echo "Fetching required submodules (HAL driver + CMSIS device)..."
git -C "$DEST" submodule update --init --depth 1 \
  Drivers/STM32F4xx_HAL_Driver \
  Drivers/CMSIS/Device/ST/STM32F4xx

echo "Done. Build with:  make CUBE_F4=$DEST   (or just 'make' if DEST=STM32CubeF4)"
