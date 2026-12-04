# Redmi Note 12 5G (`sunstone`) — KernelSU (`5.4.289-qgki`)

Custom Linux `5.4.289-qgki` kernel tree for **Xiaomi Redmi Note 12 5G (`sunstone`)** running **HyperOS 2.0 (`OS2.0.5.0.UMQMIXM`, Android 14)** with native **KernelSU (`v0.9.5`)** and full stock `.ko` module compatibility.

## Highlights & Fixes
- **Stock Toolchain & CFI/LTO ABI Match:** Built with AOSP `clang-r383902b1` (`clang 11.0.2`), `CONFIG_LTO_CLANG=y`, and enforcing `CONFIG_CFI_CLANG=y` (`__cfi_slowpath` + global `__stack_chk_guard`) to match all 39 prebuilt HyperOS `.ko` modules.
- **Exact Stock Config:** Derived from stock `boot.img` via `extract-ikconfig` (`arch/arm64/configs/vendor/sunstone-qgki_defconfig`) + `CONFIG_KSU=y`.
- **Omitted Techpack Bring-up:** Integrated `techpack/display/` and `techpack/dataipa/` (`ipa_v3` / `gsi`) omitted from `MiCode/Xiaomi_Kernel_OpenSource`, with 5.4.289 API compatibility fixes (`ipa_pm.c`, `rmnet_ipa.c`, `sde_irq.c`, `msm_drv.c`, `msm_atomic.c`).
- **Proprietary Symbol Stubs:**
  - `drivers/misc/miev_stub.c`: `EXPORT_SYMBOL` stubs for Xiaomi MiSight `cdev_tevent_*` telemetry symbols required by `sipa_dlkm.ko`, `bt_fm_slim.ko`, and `mbhc_dlkm.ko`.
  - `techpack/display/msm/dsi/dsi_display.c`: `EXPORT_SYMBOL` stubs for Xiaomi `BSP.LCM` display symbols.
- **KernelSU (`v0.9.5`):** Integrated as a git submodule at `KernelSU/` (`drivers/kernelsu`).

## Build
```bash
git clone --recursive https://github.com/Abir-droid/android_kernel_xiaomi_sunstone_ksu.git
# Place AOSP clang-r383902b1 in ../toolchain-r383902b1/ (or update TOOLCHAIN_BIN in build.sh)
./build.sh
```

Repack with `magiskboot` against your stock `boot.img`:
```bash
cp ../out/arch/arm64/boot/Image kernel
magiskboot repack boot.img new-boot.img
fastboot flash boot_b new-boot.img
```
