# JMR541 Firmware & Concurrent Wi-Fi Driver Build Instructions

## 1. Prerequisites (Windows 11 + WSL2 Ubuntu 24.04)

Inside WSL2 (`Ubuntu 24.04`):
```bash
sudo apt-get update
sudo apt-get install -y gcc-arm-linux-gnueabi binutils-arm-linux-gnueabi mtd-utils bc bison flex libssl-dev git kmod
```

## 2. Kernel Headers (`3.18.20`, `ARMv7`, `PREEMPT`, no `MODVERSIONS`)

1. Extract `kernel.config` from stock JMR541 `boot.img` (`IKCFG_ST` at offset `5954532` inside decompressed `zImage`).
2. Prepare vanilla `linux-3.18.20` headers with:
   - `CONFIG_ARCH_MULTIPLATFORM=y`, `CONFIG_ARCH_MULTI_V7=y`, `CONFIG_ARCH_VEXPRESS=y`, `CONFIG_CPU_V7=y` (removing `CONFIG_ARCH_MSM`/`CONFIG_ARCH_MDM`)
   - `include/linux/compiler-gcc13.h` copied from `compiler-gcc5.h` (for GCC 13 host/cross tools)
   - `HOSTCFLAGS="-fcommon"` for `scripts/dtc`
   - `include/linux/netdevice.h`: force `#if 1` for `CONFIG_WIRELESS_EXT` so `netdev_ops` stays at offset **`0x118`** (280 bytes), matching stock JMR541 `rtl8189es.ko`.
   - `include/net/iw_handler.h`: force `#if 1` for `CONFIG_WEXT_PRIV`.

## 3. Concurrent `rtl8189es.ko` (`jwrdegoede/rtl8189ES_linux`)

1. Enable in `include/autoconf.h`:
   - `#define CONFIG_IOCTL_CFG80211`
   - `#define CONFIG_CONCURRENT_MODE`
2. In `Makefile`, comment out `EXTRA_CFLAGS += $(ccflags-y)` to prevent `scripts/Makefile.lib` recursion.
3. In `os_dep/linux/sdio_intf.c`, return early in `dump_sdio_card_info()` to avoid `struct mmc_card` field offset differences between vanilla `3.18.20` and Qualcomm `msm-3.18`.
4. Build:
   ```bash
   make -j$(nproc) ARCH=arm CROSS_COMPILE=arm-linux-gnueabi- KSRC=~/jmr541-build/linux-3.18.20 USER_EXTRA_CFLAGS="-DCONFIG_WEXT_PRIV -Wno-error" modules
   ```
5. Verify:
   - `modinfo 8189es.ko` shows `vermagic: 3.18.20 preempt mod_unload ARMv7 p2v8 `
   - `arm-linux-gnueabi-objdump -d 8189es.ko` confirms `netdev_ops` store at `0x118` (`#280`).

## 4. Stock `system.img` UBI / UBIFS Geometry (Verified via `ubireader_display_info`)

- **Extraction:** Always run `ubireader_extract_files -k -x` as `root` in Linux so POSIX execute/setuid bits (`-rwsr-xr-x` on `busybox`, `-rwxr-xr-x` on `init.sysvinit`) and symlinks are preserved.
- **Min I/O size (`-m`):** `2048`
- **LEB size (`-e`):** `126976`
- **PEB size (`-p`):** `131072` (`128KiB`)
- **Sub-page size (`-s`):** `2048`
- **Max LEB count (`-c`):** `1073` (with `-F` space-fixup)
- **Volume Name / ID / Type / Flags:** `rootfs` / `0` / `dynamic` / `0` (`vol_size=33648640`, no `autoresize`)
