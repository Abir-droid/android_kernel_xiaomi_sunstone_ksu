# Redmi Note 12 5G (`sunstone`) KernelSU Build — Handoff Notes

## Device & Firmware Info (Verified via `adb` / `fastboot`)
- **Device:** Redmi Note 12 5G (`sunstone`, serial `501189470624`)
- **Active slot:** `_b`
- **OS:** HyperOS 2.0 (`OS2.0.5.0.UMQMIXM`, Android 14, `ro.miui.ui.version.name=V816`)
- **Stock kernel (`/proc/version`):** `5.4.289-qgki-ga319a11388f1 #1 SMP PREEMPT Mon Oct 20 14:47:03 UTC 2025 aarch64` built with `Android (6877366 based on r383902b1) clang version 11.0.2`
- **Bootloader:** Unlocked. `fastboot boot <img_file>` is **not** supported (`FAILED (remote: 'unknown command')`); must use `fastboot flash boot_b <img_file>`.
- **Stock firmware folder:** `/run/media/abir/New Volume/SunstoneFiles/Roms/Stock/sunstone_global_images_OS2.0.5.0.UMQMIXM_20251020.0000.00_14.0_global_f4ad534bf4/images/`
- **Current phone state:** Running custom KernelSU `5.4.289-qgki-ga319a11388f1+` on `boot_b` with `KernelSU_v0.9.5_11872-release.apk` (`me.weishu.kernelsu`) and working Wi-Fi, SIM/cellular, and all 39 stock `.ko` modules.

---

## Workspace Layout (`/home/abir/sunstone-kernel/`)
- **`kernel/`** — `MiCode/Xiaomi_Kernel_OpenSource` branch `sunstone-u-oss` (`5.4.289`, shallow clone), with:
  - `techpack/display/` copied from `kernel-stone/techpack/display/`.
  - `techpack/dataipa/` copied from `kernel-stone/techpack/dataipa/`.
  - `KernelSU/` (`tiann/KernelSU` tag `v0.9.5`) symlinked at `drivers/kernelsu` and wired in `drivers/Kconfig` & `drivers/Makefile`.
- **`kernel-stone/`** — `Fucking-Projekt/android_kernel_xiaomi_stone` branch `meme` (`5.4.302`, shallow clone). Reference & source of omitted `techpack/display` and `techpack/dataipa`.
- **`toolchain-r383902b1/`** — AOSP `clang-r383902b1` (`clang 11.0.2`, downloaded from `android.googlesource.com` tag `android-11.0.0_r48`), matching the stock kernel compiler.
- **`toolchain/`** — Neutron Clang 24 (kept from earlier attempt; unused).
- **`tools/magiskboot`** — Extracted from `Magisk-v31.1.apk` (`lib/x86_64/libmagiskboot.so`).
- **`pack/`** — Contains clean stock `boot.img` (`128M`, header v3, raw kernel) and working `new-boot.img`.
- **`ksu-modules/`** — Downloaded KSU modules (`Zygisk-Next-1.1.0-release.zip`, `PlayIntegrityFork-v19.zip`, `Tricky-Store-v1.4.1-release.zip`, plus `Zygisk-Next-1.5.3` / `ReZygisk-v1.0.0` which were incompatible with `ksud 0.9.5`).
- **`build.sh`** — Build script targeting `kernel/` -> `out/` using `toolchain-r383902b1/bin` (`vendor/sunstone-qgki_defconfig`, `LLVM=1`, `LLVM_IAS=1`, `ccache` in `.ccache/` capped at `10G`).

---

## Modified Files in `/home/abir/sunstone-kernel/kernel/`
1. **`arch/arm64/configs/vendor/sunstone-qgki_defconfig`**:
   - Replaced with the exact stock `.config` extracted from `pack/boot.img` via `scripts/extract-ikconfig` (removing `sunstone_debug.config` options like `CONFIG_DEBUG_FS`, `CONFIG_PAGE_EXTENSION`, `CONFIG_PAGE_OWNER`, etc. that broke struct ABI).
   - Appended: `CONFIG_LOCALVERSION="-qgki-ga319a11388f1"`, `# CONFIG_LOCALVERSION_AUTO is not set`, `CONFIG_KSU=y`.
   - Includes `CONFIG_LTO_CLANG=y` and enforcing `CONFIG_CFI_CLANG=y` (`CONFIG_CFI_PERMISSIVE` not set, so `__cfi_slowpath` is exported rather than `__cfi_slowpath_diag`).
2. **`drivers/misc/miev_stub.c`** + **`drivers/misc/Makefile`**:
   - Added no-op `EXPORT_SYMBOL` stubs for Xiaomi MiSight telemetry (`cdev_tevent_alloc`, `cdev_tevent_add_int`, `cdev_tevent_add_str`, `cdev_tevent_write`, `cdev_tevent_destroy`) needed by `sipa_dlkm.ko`, `bt_fm_slim.ko`, and `mbhc_dlkm.ko`.
3. **`techpack/dataipa/drivers/platform/msm/ipa/ipa_v3/ipa_pm.c`** & **`rmnet_ipa.c`**:
   - Replaced `create_singlethread_power_efficient_workqueue` with `create_singlethread_workqueue` in `ipa_pm.c`.
   - Removed `dev_set_threaded(dev, true)` in `rmnet_ipa.c` (5.4.302 backport not in 5.4.289).
4. **`techpack/display/`** (from earlier setup):
   - `msm/msm_drv.c`: replaced 3 `kthread_run_perf_critical` calls with `kthread_run`.
   - `msm/msm_atomic.c`: replaced `s->connectors_preallocated` with `s->connectors != state->connectors`.
   - `msm/sde/sde_irq.c`: replaced `generic_handle_irq_safe` with `generic_handle_irq`.
   - `rotator/sde_rotator*_debug.h`: gated on `CONFIG_MSM_SDE_ROTATOR_EVTLOG_DEBUG && CONFIG_DEBUG_FS`.
   - `msm/dsi/dsi_display.c`: no-op stubs + `EXPORT_SYMBOL` for 7 Xiaomi `BSP.LCM` symbols.
5. **`kernel/module.c`**:
   - Relaxed `check_version()` and `same_magic()` to bypass `MODVERSIONS`/vermagic rejection.
6. **Manual hook remnants (`#ifdef CONFIG_KSU_MANUAL_HOOK`)** in `fs/` and `drivers/input/input.c` (inactive; KernelSU v0.9.5 uses `CONFIG_KPROBES=y`).

---

## Rebuild & Flash Workflow
```bash
/home/abir/sunstone-kernel/build.sh
cp /home/abir/sunstone-kernel/out/arch/arm64/boot/Image /home/abir/sunstone-kernel/pack/kernel
cd /home/abir/sunstone-kernel/pack && ../tools/magiskboot repack boot.img new-boot.img
adb reboot bootloader
fastboot flash boot_b /home/abir/sunstone-kernel/pack/new-boot.img
fastboot reboot
```

## Backup Notes (for moving to another machine / GitHub)
- Push `kernel/` (convert `drivers/kernelsu` symlink to a submodule or copy `KernelSU/kernel/` in) + `build.sh` + `HANDOFF.md`.
- Keep `pack/boot.img` (128 MB) backed up separately (over GitHub's 100 MB file limit).
- Re-download `clang-r383902b1` from AOSP on the new machine; `out/` and `.ccache/` don't need to be backed up.
