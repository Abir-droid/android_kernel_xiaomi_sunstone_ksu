#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="/home/abir/sunstone-kernel"
KERNEL_DIR="${ROOT_DIR}/kernel"
OUT_DIR="${ROOT_DIR}/out"
TOOLCHAIN_BIN="${ROOT_DIR}/toolchain-r383902b1/bin"

export PATH="${TOOLCHAIN_BIN}:${PATH}"
export CCACHE_DIR="${ROOT_DIR}/.ccache"
export CCACHE_CONFIGPATH="${CCACHE_DIR}/ccache.conf"
export ARCH=arm64
export SUBARCH=arm64

mkdir -p "${OUT_DIR}" "${CCACHE_DIR}"
ccache -M 10G >/dev/null 2>&1 || true

cd "${KERNEL_DIR}"

MAKE_ARGS=(
    -j"$(nproc)"
    --jobserver-style=pipe
    O="${OUT_DIR}"
    ARCH=arm64
    LLVM=1
    LLVM_IAS=1
    CC="ccache clang"
    HOSTCC="clang"
    HOSTCXX="clang++"
    CROSS_COMPILE=aarch64-linux-gnu-
    CLANG_TRIPLE=aarch64-linux-gnu-
    KCFLAGS="-Wno-error -Wno-unknown-warning-option"
)

echo "==> Configuring kernel (vendor/sunstone-qgki_defconfig)..."
make "${MAKE_ARGS[@]}" vendor/sunstone-qgki_defconfig

echo "==> Building kernel Image..."
make "${MAKE_ARGS[@]}" Image

echo "==> Build complete: ${OUT_DIR}/arch/arm64/boot/Image"
