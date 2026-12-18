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

## 2. Live Device Verification (Phase 2 — Completed)

Verified directly from the live JMR541 over USB RNDIS (`Ethernet 3`, `192.168.225.1`, 426 Mbps) and `http://192.168.225.1/cgi-bin/en-jio/mStatus.html`, plus `boot.img` (`IKCFG_ST`) and `rtl8189es.ko` ELF inspection:

- **Model / Hardware Revision:** `JMR541` | `FXN_JMR541_V015`
- **Stock Firmware Version:** `FXN_JMR541_R3.10` (`Aug 22 01:28:27 CST 2017`) — 1:1 match with `JMR_541_original_system.zip`
- **USB Composition (Stock):** `USB\VID_0489&PID_E0A6&MI_00` (Foxconn RNDIS only; `adbd` is present in `/sbin/adbd` but killed/excluded in stock `/sbin/usb/compositions/rndis`)
- **Wi-Fi & MAC:** Enabled, MAC `2C:6F:C9:43:53:18`, 2.4 GHz (`rtl8189es.ko`)
- **Kernel & SoC Config (`boot.img` `IKCFG_ST`):**
  - `CONFIG_ARCH_MDM9607=y` (`# Linux/arm 3.18.20 Kernel Configuration`)
  - `CONFIG_CFG80211=y`, `CONFIG_CFG80211_WEXT=y`, `CONFIG_WIRELESS_EXT=y`, `CONFIG_WEXT_PRIV=y`
  - `CONFIG_NF_NAT_MASQUERADE_IPV4=y`, `CONFIG_IP_NF_IPTABLES=y`, `CONFIG_IP_NF_TARGET_MASQUERADE=y`, `CONFIG_BRIDGE=y`, `CONFIG_BRIDGE_NF_EBTABLES=y`
  - `CONFIG_MODVERSIONS` is not set (`vermagic=3.18.20 preempt mod_unload ARMv7 p2v8`)
- **Stock `rtl8189es.ko` Symbol Audit:** Imports 119 standard Linux SDIO/netdev symbols (zero `cfg80211` dependency); `netdev_ops` offset is `0x118` (280 bytes); `VXD`/`VAP`/`WDS`/`CONCURRENT_MODE` were not compiled into the stock `.ko` binary.
- **Bootloader (Fastboot):** `aboot` `V065` (`USB\VID_18D1&PID_D00D`, `serialno: 9a994110`, `product: JioFi3.1`, `max-download-size: 0x4500000`).
