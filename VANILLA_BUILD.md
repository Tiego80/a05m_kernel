# A05m VANILLA (zero-root) kernel — phase 1 cam/torch test

Clean vanilla `Image` for **Samsung Galaxy A05m (SM-A055F), MT6768, Android 14,
kernel 4.19 non-GKI**, built from the Skydiver727/a05m_kernel tree with
**zero root**:

- No KernelSU / KernelSU-Next / SukiSU / FinaSU
- No SUSFS, no SELinux-hide, no KPM, no extra root hooks

Purpose: check whether camera + flashlight work on this tree. Vanilla Images
from G85-JDM/rsuntk lineage, Dani/pushistik-style trees and the Miez12208
fork (rsuntk defconfig without KSU fragment) all failed with:

- `camerahalserver` SIGSEGV loop (`libmtkcam.logicalmodule` /
  `camera.provider@2.6` during enumerate)
- Flashlight: "Can't turn on flashlight because the light is being used by
  another app"

This build tests the Skydiver727 tree as the next alternate.

## Tree audit (2026-12-17)

| Item | Finding |
|---|---|
| Kernel | 4.19.192, Samsung/MTK (`Makefile`: VERSION=4 PATCHLEVEL=19 SUBLEVEL=192) |
| Defconfig | `arch/arm64/configs/a05m_defconfig` — full standalone config (5754 lines), generated with `Android (6443078 based on r383902) clang version 11.0.1`. `a05m_00_defconfig` is only a 620-line fragment whose contents are already inside `a05m_defconfig` — **not merged separately**. |
| Toolchain implied | clang r383902 + `LLVM=1 LLVM_IAS=1`, `CLANG_TRIPLE=aarch64-linux-gnu-`; CI uses GCC 14.2 AArch64 cross-tools (`CROSS_COMPILE=aarch64-none-linux-gnu-`) as in the prior build workflow (defconfig header, `build.config.mtk.aarch64`, `build_kernel.sh` imply Clang for the compiler) |
| In-tree root code | **None.** `grep -rniE "kernelsu\|susfs\|CONFIG_KSU\|CONFIG_SUSFS\|CONFIG_KPM"` over `arch/ drivers/ fs/ security/ include/ kernel/` → empty. No `drivers/kernelsu`, no `fs/susfs`, no KPM dirs. |
| Old CI (`.github/workflows/build.yml` before this change) | Injected KernelSU-Next via `curl .../setup.sh`, forced `CONFIG_KSU=y` + KPROBES, **disabled EROFS** (breaks Android 14 boot), disabled `SND_SOC_MT6357/6359_ACCDET`, rewrote `include/uapi/linux/limits.h`, appended a `dma_contiguous_early_fixup` stub at CI time. Root/config tampering is removed; the two actual source fixes are now committed in-tree: UAPI limits guard and arm64 DMA stub. |
| Camera/flashlight in defconfig | Kept enabled: `CONFIG_MTK_IMGSENSOR=y`, `CONFIG_MTK_FLASHLIGHT=y`, `CONFIG_MTK_FLASHLIGHT_OCP8111=y`, `CONFIG_MTK_LEDS=y`, `CONFIG_MTK_CAMERA_ISP=y`, `CONFIG_MTK_CAM_CAL=y`, full `CONFIG_CUSTOM_KERNEL_IMGSENSOR` list. |
| Boot-critical | `CONFIG_EROFS_FS=y`, `CONFIG_SECURITY_SELINUX=y`, `CONFIG_MTK_COMBO_WIFI=y` (Wi-Fi/BT via MTK combo) — all kept. |
| Localversion | `CONFIG_LOCALVERSION=""` + `AUTO=y` in defconfig; CI/build script set `-Skydiver727-VANILLA` via `scripts/config` so the test kernel is identifiable in Settings. |

### Required compile fixes (only source changes for this vanilla build)

1. `include/uapi/linux/limits.h` incorrectly used the same `_LINUX_LIMITS_H`
   include guard as `include/linux/limits.h`. The kernel header therefore
   suppressed the UAPI header it includes, leaving `PATH_MAX` undefined and
   causing the compiler error at `include/linux/cgroup-defs.h:488`. Corrected
   the UAPI guard to `_UAPI_LINUX_LIMITS_H` (the standard guard name).
2. `arch/arm64/include/asm/dma-contiguous.h` declares
   `dma_contiguous_early_fixup()` but no arm64 file defines it (only
   `arch/arm/mm/dma-mapping.c` does), so with `CONFIG_OF_RESERVED_MEM=y` +
   `CONFIG_DMA_CMA=y` the vmlinux link fails. Added a **weak empty stub** at the
   end of `kernel/dma/contiguous.c` (same as `include/asm-generic/dma-contiguous.h`;
   the MMU-remap fixup is arm32-only, no-op on arm64).
3. The staging EROFS implementation has its own `include/trace/events/erofs.h`,
   but the kernel's global include path selected the newer fs/erofs trace header
   instead; it references `EROFS_I`, unavailable in staging EROFS (which uses
   `EROFS_V`). Updated staging EROFS sources to include their local trace header
   and set its trace re-include path explicitly. EROFS remains enabled.

No camera/flashlight/LED code touched.

## Build

GitHub Actions (`.github/workflows/build.yml`, manual dispatch) or locally:

```bash
# toolchain/clang/host/linux-x86/clang-r383902/bin/clang (r383902, clang 11)
./build_kernel.sh
# -> out/arch/arm64/boot/Image
```

CI uploads artifact **`samsung-a05m-Skydiver727-VANILLA-cam-test`** containing:

- `Image` — the raw arm64 kernel Image
- `build-info.txt` — defconfig, commit SHA, toolchain, zero-root proof
  (tree grep + `.config` grep), camera/flashlight/EROFS options, Image sha256
- `samsung-a05m-Skydiver727-VANILLA-cam-test.zip` — Image-only zip
- `samples-a05m-Skydiver727-VANILLA-cam-test-anykernel3.zip` — AnyKernel3 zip

## Flash notes

Replace the kernel `Image` inside the `boot` partition, the same way as a
typical A05m Image/AnyKernel flash:

**Option A — AnyKernel3 (recovery):** flash
`samples-a05m-Skydiver727-VANILLA-cam-test-anykernel3.zip` from TWRP/recovery.
It only replaces the kernel in `boot` (`/dev/block/by-name/boot`); no modules,
no ramdisk changes.

**Option B — manual (magiskboot):** unpack your current `boot.img`
(`magiskboot unpack`), replace `kernel` with the new `Image`, repack
(`magiskboot repack`), flash the repacked `boot.img` via fastboot/bootloader
(`fastboot flash boot new-boot.img`). Keep a backup of the stock `boot.img`
first — this kernel is a test build.

## Success criteria (after flashing)

- [ ] Boots on A05m
- [ ] Camera app works (no `camerahalserver` crash loop)
- [ ] Flashlight toggles without "used by another app"
- [ ] Wi-Fi/BT status (note if broken)
