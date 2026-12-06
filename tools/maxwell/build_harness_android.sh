#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
RYU="$ROOT/private/third_party/ryubing"
BUILD="$ROOT/private/build/spirv_harness_android"
NDK="${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-}}"

if [ -z "$NDK" ] || [ ! -d "$NDK" ]; then
    echo "ERROR: Android NDK tidak ditemukan."
    exit 1
fi

TOOLCHAIN="$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin"
if [ ! -x "$TOOLCHAIN/clang" ]; then
    echo "ERROR: NDK Linux ARM64 toolchain tidak ditemukan."
    exit 1
fi

export ANDROID_NDK_ROOT="$NDK"
export PATH="$TOOLCHAIN:$PATH"

mkdir -p "$RYU" "$BUILD"

if [ ! -f "$RYU/src/Ryujinx.Common/Ryujinx.Common.csproj" ]; then
    echo "Mengunduh Ryubing a82350bb77..."
    curl -fL --retry 3 \
      "https://codeberg.org/Software_arch/Ryubing/archive/a82350bb77.tar.gz" \
      | tar -xz --strip-components=1 -C "$RYU"
fi

for f in \
    "$RYU/src/Ryujinx.Common/Ryujinx.Common.csproj" \
    "$RYU/src/Spv.Generator/Spv.Generator.csproj" \
    "$RYU/src/Ryujinx.Graphics.Shader"; do
    if [ ! -e "$f" ]; then
        echo "ERROR: Sumber Ryubing tidak lengkap: $f"
        exit 1
    fi
done

echo "Membangun NativeAOT linux-bionic-arm64..."

dotnet publish \
    "$ROOT/tools/maxwell/spirv_harness/SpirvHarness.csproj" \
    -c Release \
    -r linux-bionic-arm64 \
    -p:PublishAot=true \
    -p:NativeLib=Shared \
    -p:DisableUnsupportedError=true \
    -p:PublishAotUsingRuntimePack=true \
    -p:NxBuildDir=spirv_harness_android

SOURCE="$(find "$BUILD/bin" -type f \
    \( -name 'spirv_harness.so' -o -name 'libspirv_harness.so' \) \
    -print -quit)"

if [ -z "$SOURCE" ]; then
    echo "ERROR: libspirv_harness.so tidak ditemukan."
    exit 1
fi

cp "$SOURCE" "$BUILD/libspirvharness.so"

echo "=== HASIL HARNESS ==="
ls -lh "$BUILD/libspirvharness.so"

echo "Harness berhasil dibangun."
