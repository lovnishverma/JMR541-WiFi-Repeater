# Wireless Feasibility Analysis (Phase 3 — Static Firmware Evidence)

## 1. Driver & Hardware Capabilities (Realtek RTL8189ES)

Static ELF symbol analysis of the stock `/usr/lib/modules/3.18.20/kernel/drivers/net/wireless/rtl8189es/rtl8189es.ko` reveals:

- **Driver Family:** Realtek `rtl8192cd` codebase (`__rtl8192cd_init`, `set_mib`, `iwpriv`), **not** `cfg80211`/`mac80211` (`cfg80211: 0`, `nl80211: 0`).
- **AP Mode (`opmode=16`):** Supported and active in stock firmware.
- **Client / STA Mode (`opmode=8`):** Compiled in (`start_clnt_ss`, `DOT11_Indicate_MIC_Failure_Clnt`) and referenced in `/usr/wifi_script/test_client.sh`.
- **Concurrent STA + AP (`vxd` / `vap` / `mbssid` / `wds`):** **NOT compiled into the stock `rtl8189es.ko`** (`vxd: []`, `vap: []`, `mbssid: []`, `wds: []` in ELF `.symtab`), even though `/usr/wifi_script/test_repeater.sh` exists as an unused reference script.

## 2. Architecture Feasibility Matrix

| Architecture | Stock `rtl8189es.ko` | Custom-Compiled `rtl8189es.ko` (Kernel `3.18.20`) | Notes |
| :--- | :--- | :--- | :--- |
| **A. Routed Repeater (Concurrent STA + AP)** | **Not Supported** (single `wlan0` only) | **Feasible** (`CONFIG_CONCURRENT_MODE=y` or `CONFIG_RTL_VAP_SUPPORT` + `CONFIG_RTL_REPEATER_MODE_SUPPORT`) | Requires building `rtl8189es.ko` matching `vermagic=3.18.20 preempt mod_unload ARMv7 p2v8` (or `wpa_supplicant` + `hostapd` if using `cfg80211` RTL8189ES driver). |
| **B. Wireless Bridge (WDS / 4-address)** | **Not Supported** (`wds` symbols absent) | Not recommended | WDS often fails across mixed vendors (BSNL Fiber ONT + Realtek). |
| **C. Single-Mode STA + USB RNDIS** | **Feasible** (no kernel module rebuild) | Feasible | JMR541 connects to BSNL Fiber as STA (`wlan0`) and shares internet over USB RNDIS only — does **not** broadcast a Wi-Fi AP. |

## 3. Preliminary Engineering Conclusion

**B. CONDITIONALLY FEASIBLE** — Verified from both `system.img` (`rtl8189es.ko`) and `boot.img` (`kernel.config` via `IKCFG_ST`):

1. **Stock `boot.img` kernel (`3.18.20`) already has everything needed:**
   - `CONFIG_ARCH_MDM9607=y`
   - `CONFIG_CFG80211=y`, `CONFIG_CFG80211_WEXT=y`, `CONFIG_WIRELESS_EXT=y`, `CONFIG_WEXT_PRIV=y`
   - `CONFIG_NF_NAT_MASQUERADE_IPV4=y`, `CONFIG_IP_NF_IPTABLES=y`, `CONFIG_IP_NF_TARGET_MASQUERADE=y`, `CONFIG_BRIDGE=y`, `CONFIG_BRIDGE_NF_EBTABLES=y`
   - `CONFIG_MODVERSIONS` is **not set** (`vermagic=3.18.20 preempt mod_unload ARMv7 p2v8`).
   - **Result:** We do **NOT** need to modify or reflash `boot.img`!
2. **Stock `rtl8189es.ko` limitation:** The stock module was compiled without `VXD`/`VAP`/`WDS`/`CONCURRENT_MODE`.
3. **Path to full wireless repeater:** Cross-compile a replacement `rtl8189es.ko` (`jwrdegoede/rtl8189ES_linux` with `CONFIG_CONCURRENT_MODE=1`) against a matching `msm-3.18` (`3.18.20`) ARMv7 kernel tree using the extracted `kernel.config`, and add `wpa_supplicant` + `hostapd` (static/musl or ARMv7-LE) + `dnsmasq` + `iptables` NAT into a repacked `system.img` (`ubinize`/`mkfs.ubifs`) in WSL2 `Ubuntu 24.04`.
