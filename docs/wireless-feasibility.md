# Wireless Feasibility Analysis (Phase 3)

## 1. Driver & Hardware Capabilities (`Realtek RTL8189ES`)

Static ELF symbol analysis of the stock `/usr/lib/modules/3.18.20/kernel/drivers/net/wireless/rtl8189es/rtl8189es.ko` reveals:

- **Driver Family:** Realtek `rtl8192cd` codebase (`__rtl8192cd_init`, `set_mib`, `iwpriv`), **not** `cfg80211`/`mac80211` (`cfg80211: 0`, `nl80211: 0`).
- **AP Mode (`opmode=16`):** Supported and active in stock firmware.
- **Client / STA Mode (`opmode=8`):** Compiled in (`start_clnt_ss`, `DOT11_Indicate_MIC_Failure_Clnt`) and referenced in `/usr/wifi_script/test_client.sh`.
- **Concurrent STA + AP (`vxd` / `vap` / `mbssid` / `wds`):** **NOT compiled into the stock `rtl8189es.ko`** (`vxd: []`, `vap: []`, `mbssid: []`, `wds: []` in ELF `.symtab`), even though `/usr/wifi_script/test_repeater.sh` exists as an unused reference script.

## 2. Architecture Feasibility Matrix

| Architecture | Stock `rtl8189es.ko` | Custom `rtl8189es-concurrent.ko` (`3.18.20`) | Compatibility & Notes |
| :--- | :--- | :--- | :--- |
| **A. Routed Repeater (`STA` + `AP` + NAT)** | **Not Supported** (single `wlan0` only) | **Feasible & Verified** (`CONFIG_CONCURRENT_MODE` + `CONFIG_IOCTL_CFG80211`) | Works universally with **any** 2.4 GHz WPA2-PSK router (BSNL, JioFiber, Airtel, TP-Link, etc.). |
| **B. Wireless Bridge (WDS / 4-address)** | **Not Supported** (`wds` symbols absent) | Not recommended | WDS frequently fails across mixed-vendor routers and ISP ONTs. |
| **C. Single-Mode STA + USB RNDIS** | **Feasible** | Feasible | Shares internet over USB only — does **not** broadcast an extended Wi-Fi AP. |

## 3. Stock Kernel Verification (`boot.img` `IKCFG_ST`)

Extracted `kernel.config` (`# Linux/arm 3.18.20`) confirms the stock `boot.img` kernel already has everything required without kernel replacement:
- `CONFIG_ARCH_MDM9607=y`
- `CONFIG_CFG80211=y`, `CONFIG_CFG80211_WEXT=y`, `CONFIG_WIRELESS_EXT=y`, `CONFIG_WEXT_PRIV=y`
- `CONFIG_NF_NAT_MASQUERADE_IPV4=y`, `CONFIG_IP_NF_IPTABLES=y`, `CONFIG_IP_NF_TARGET_MASQUERADE=y`, `CONFIG_BRIDGE=y`, `CONFIG_BRIDGE_NF_EBTABLES=y`
- `CONFIG_MODVERSIONS` is **not set** (`vermagic=3.18.20 preempt mod_unload ARMv7 p2v8`)

## 4. Final Engineering Decision

**A. FEASIBLE (Verified Live on JMR541 Hardware)**

Cross-compiling `jwrdegoede/rtl8189ES_linux` (`CONFIG_CONCURRENT_MODE` + `CONFIG_IOCTL_CFG80211`, matching `netdev_ops` offset `0x118`) alongside static `wpa_supplicant` + `hostapd` (`libnl-tiny`) and packing into `system-repeater.img` enables simultaneous `wlan0` (STA) + `wlan1` (AP) operation on the stock `3.18.20` kernel with any standard 2.4 GHz Wi-Fi router.
