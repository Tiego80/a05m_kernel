#!/bin/bash
# VANILLA zero-root build for Samsung Galaxy A05m (SM-A055F), MT6768, 4.19.
# No KernelSU / SUSFS / KPM. Uses a05m_defconfig as-is with clang r383902.
# See VANILLA_BUILD.md for the full audit and flash notes.
set -e

export PATH=$(pwd)/toolchain/clang/host/linux-x86/clang-r383902/bin:$PATH
export CROSS_COMPILE=aarch64-linux-gnu-
export CC=$(pwd)/toolchain/clang/host/linux-x86/clang-r383902/bin/clang
export LD=$(pwd)/toolchain/clang/host/linux-x86/clang-r383902/bin/ld.lld
export CLANG_TRIPLE=aarch64-linux-gnu-
export ARCH=arm64
export ANDROID_MAJOR_VERSION=r

make -C $(pwd) O=$(pwd)/out KCFLAGS=-w CONFIG_SECTION_MISMATCH_WARN_ONLY=y LLVM=1 LLVM_IAS=1 a05m_defconfig
./scripts/config --file out/.config --set-str LOCALVERSION "-Skydiver727-VANILLA"
make -C $(pwd) O=$(pwd)/out KCFLAGS=-w CONFIG_SECTION_MISMATCH_WARN_ONLY=y LLVM=1 LLVM_IAS=1 olddefconfig

# Zero-root proof: abort if any root option slipped in
if grep -E "^CONFIG_(KSU|SUSFS|KPM|KERNELSU)" out/.config; then
  echo "ERROR: root config found in .config - aborting vanilla build" >&2
  exit 1
fi
echo "OK: no CONFIG_KSU*/SUSFS/KPM in .config"

make -C $(pwd) O=$(pwd)/out KCFLAGS=-w CONFIG_SECTION_MISMATCH_WARN_ONLY=y LLVM=1 LLVM_IAS=1 -j$(nproc)

test -f out/arch/arm64/boot/Image
cp out/arch/arm64/boot/Image $(pwd)/arch/arm64/boot/Image
echo "Built: out/arch/arm64/boot/Image"
ls -lh out/arch/arm64/boot/Image
