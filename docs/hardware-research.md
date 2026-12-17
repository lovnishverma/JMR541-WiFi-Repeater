# JMR541 Hardware & Firmware Research (Phase 1)

## 1. Verified Platform Specifications (from `JMR_541_original_system.zip` + `mount.txt`)

| Component | Verified Value | Source / Evidence | Confidence |
| :--- | :--- | :--- | :--- |
| **Device** | JioFi 3 JMR541 (Black), Foxconn ODM | Physical label + `fox*` MTD partitions | High |
| **SoC** | Qualcomm MDM9207 (ARMv7-A Cortex-A7) | `ro.build.version.release=LE.BR.1.3.1-05110-9x50` + `vermagic=3.18.20 preempt mod_unload ARMv7 p2v8` | High |
| **Linux Kernel** | `3.18.20` (`preempt mod_unload ARMv7 p2v8`) | `/usr/lib/modules/3.18.20/kernel/drivers/net/wireless/rtl8189es/rtl8189es.ko` | High |
| **Wi-Fi Chipset** | **Realtek RTL8189ES** (SDIO `024C:8179`, 2.4 GHz 802.11b/g/n 1x1) | `rtl8189es.ko` `alias=sdio:c*v024Cd8179*` | High |
| **Wi-Fi Driver** | Realtek `rtl8192cd`-derived `rtl8189es.ko` (829,740 bytes, GPL, WEXT/`iwpriv set_mib`) | ELF `.symtab` (`__rtl8192cd_init`, `set_mib`, `iwpriv`) | High |
| **Flash Storage** | 256 MiB SLC NAND (`mtd0`–`mtd23`, 128 KiB eraseblock) | `sheikhshahnawaz41299/JIOFI-3-JMR541-Firmware/mount.txt` | High |
| **Root Filesystem** | UBIFS (`system.img`, 40,894,464 bytes, SHA-256 `DB5136B6690B8B6A402494CC8D8ABED7A62920B8B2D890DFD9C03670DB1434A2`) | `uc-priyadmm/jiofiunlocked/JMR_541_original_system.zip` | High |
| **Included Network Tools** | `iw`, `iwpriv`, `iwcontrol`, `brctl`, `iptables`, `ebtables`, `dnsmasq`, `udhcpc`, `udhcpd`, `QCMAP_ConnectionManager`, `adbd` | Extracted `rootfs` `/bin`, `/sbin`, `/usr/bin`, `/usr/sbin` | High |
| **Missing Userspace Tools** | `hostapd`, `wpa_supplicant` (not present; Wi-Fi is managed via `iwpriv` + `/usr/wifi_script/`) | Extracted `rootfs` search | High |

## 2. Remaining Items to Verify on Live Device (Phase 2)
- Exact stock firmware version (`FXN_JMR541_*`)
- RAM capacity (`/proc/meminfo`) and CPU revision (`/proc/cpuinfo`)
- Whether USB ADB (`adbd`) is enabled in `/sys/class/android_usb/android0/functions` on stock firmware
- Exact `insmod` parameters used to load `rtl8189es.ko` at boot
