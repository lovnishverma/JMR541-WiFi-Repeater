# JMR541 Firmware & Concurrent Wi-Fi Driver Build Instructions

## 1. Prerequisites (Windows 11 + WSL2 Ubuntu 24.04)

Inside WSL2 (`Ubuntu 24.04`):
```bash
sudo apt-get update
sudo apt-get install -y gcc-arm-linux-gnueabi binutils-arm-linux-gnueabi mtd-utils bc bison flex libssl-dev git kmod python3-pip python3-venv
```

## 2. Kernel Headers (`3.18.20`, `ARMv7`, `PREEMPT`, no `MODVERSIONS`)

1. Extract `kernel.config` from `firmware/stock/boot.img` (`IKCFG_ST` at offset `5954532` inside decompressed `zImage`).
2. Prepare vanilla `linux-3.18.20` headers with:
   - Remove `CONFIG_ARCH_MSM` / `CONFIG_ARCH_MDM` and set `CONFIG_ARCH_MULTIPLATFORM=y`, `CONFIG_ARCH_MULTI_V7=y`, `CONFIG_ARCH_VEXPRESS=y`, `CONFIG_CPU_V7=y`
   - Copy `include/linux/compiler-gcc5.h` to `include/linux/compiler-gcc13.h` (for GCC 13)
   - Pass `HOSTCFLAGS="-fcommon"` for `scripts/dtc`
   - `include/linux/netdevice.h`: force `#if 1` for `CONFIG_WIRELESS_EXT` so `netdev_ops` stays at offset **`0x118`** (280 bytes), matching stock JMR541 `rtl8189es.ko`.
   - `include/net/iw_handler.h`: force `#if 1` for `CONFIG_WEXT_PRIV`.

## 3. Concurrent `rtl8189es.ko` (`jwrdegoede/rtl8189ES_linux`)

1. Enable in `include/autoconf.h`:
   - `#define CONFIG_IOCTL_CFG80211`
   - `#define CONFIG_CONCURRENT_MODE`
2. In `Makefile`, comment out `EXTRA_CFLAGS += $(ccflags-y)` to prevent `scripts/Makefile.lib` recursion.
3. In `os_dep/linux/sdio_intf.c`, return early in `dump_sdio_card_info()` to avoid `struct mmc_card` field offset differences between vanilla `3.18.20` and Qualcomm `msm-3.18`.
4. Build & verify:
   ```bash
   make -j$(nproc) ARCH=arm CROSS_COMPILE=arm-linux-gnueabi- KSRC=~/jmr541-build/linux-3.18.20 USER_EXTRA_CFLAGS="-DCONFIG_WEXT_PRIV -Wno-error" modules
   modinfo 8189es.ko | grep -E "vermagic|alias"
   # Expect: vermagic: 3.18.20 preempt mod_unload ARMv7 p2v8
   arm-linux-gnueabi-objdump -d 8189es.ko | grep -B 5 -A 2 "register_netdev"
   ```

## 4. Static `wpa_supplicant` & `hostapd` (`arm-linux-gnueabi`)

1. Build `libnl-tiny.a` from `openwrt/libnl-tiny` using `arm-linux-gnueabi-gcc`.
2. Build `wpa_supplicant-2.10` (`wpa_supplicant`, `wpa_cli`) and `hostapd-2.10` (`hostapd`, `hostapd_cli`) with:
   - `CONFIG_DRIVER_NL80211=y`
   - `CONFIG_LIBNL_TINY=y`
   - `CONFIG_TLS=internal`
   - `CONFIG_INTERNAL_LIBTOMMATH=y`
   - `LDFLAGS += -static`

## 5. Packing `system-repeater.img` (UBI / UBIFS)

1. **Extract stock `firmware/stock/system.img` as `root` in Linux** preserving POSIX permissions and symlinks:
   ```bash
   ubireader_extract_files -k -x -o rootfs_orig firmware/stock/system.img
   ```
   *(Verify `/bin/busybox` is `-rwsr-xr-x` and `/sbin/init.sysvinit` is `-rwxr-xr-x`; without `-k -x`, `init` will panic on boot.)*
2. Install `rtl8189es-concurrent.ko` (stripped with `--strip-unneeded`), `wpa_supplicant`, `wpa_cli`, `hostapd`, `hostapd_cli`, `configuration/repeater.sh`, `/etc/init.d/repeater` (`S99repeater`), and `web-dashboard/` under `/usr/www-repeater/` (`busybox httpd -p 8080`).
3. Pack UBIFS & UBI matching stock geometry:
   - `mkfs.ubifs -r rootfs_work -o system_ubifs.img -m 2048 -e 126976 -c 1073 -x lzo -F`
   - `ubinize -o system-repeater.img -m 2048 -p 128KiB -s 2048 ubinize.cfg` (`vol_id=0`, `vol_size=33648640`, `vol_type=dynamic`, `vol_name=rootfs`, `vol_alignment=1`, no `autoresize`)
