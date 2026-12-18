# JioFi 3 (JMR541) — Universal Wi-Fi Repeater Firmware

[![Platform](https://img.shields.io/badge/SoC-Qualcomm%20MDM9607-blue)](#hardware-jiofi-3-jmr541)
[![Kernel](https://img.shields.io/badge/Linux-3.18.20%20ARMv7-informational)](#technical-architecture)
[![Wi-Fi](https://img.shields.io/badge/Wi--Fi-Realtek%20RTL8189ES%20(STA%2BAP)-success)](#technical-architecture)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

Reverse engineering and open-source firmware solution that converts a **JioFi 3 (`JMR541`)** 4G LTE pocket hotspot into a **universal 2.4 GHz wireless Wi-Fi repeater / range extender** for **any Wi-Fi router** (BSNL Fiber, JioFiber, Airtel Xstream, TP-Link, D-Link, ASUS, or mobile hotspots) — using **zero additional hardware** and **no SIM card**.

> **First Public Open-Source JMR541 Repeater:** Previously published JMR541 repositories (`jiofiunlocked`, `JIOFI-3-JMR541-Firmware`) focused only on SIM-unlocking or stock partition dumps. Across public GitHub and XDA resources, this is the first documented, reproducible, working concurrent `STA + AP` wireless repeater implementation for the **JioFi 3 JMR541** (`FXN_JMR541_R3.10` / Realtek `RTL8189ES`).

---

## What This Project Does

The **JioFi 3 (`JMR541`)** is a compact, battery-powered 4G LTE pocket hotspot sold by Reliance Jio in India. Out of the box, it is intentionally limited:
- **Cellular-only WAN:** Only routes internet from an active Jio 4G SIM (no Wi-Fi-to-Wi-Fi repeater or range-extender mode).
- **Single-mode stock Wi-Fi driver:** Its stock `rtl8189es.ko` kernel module was compiled without `VXD`/`VAP`/`CONCURRENT_MODE`, and `hostapd`/`wpa_supplicant` are omitted from the rootfs.
- **Locked-down web server:** Foxconn's `thttpd` restricts custom endpoints (`403 Forbidden`) and the stock `udhcpc.script` omits gateway/DNS setup.

**What this firmware adds (preserving stock `boot.img`, `aboot`, `recovery`, and modem/IMEI partitions):**
- Cross-compiled `rtl8189es-concurrent.ko` (`CONFIG_CONCURRENT_MODE` + `CONFIG_IOCTL_CFG80211`) enabling simultaneous `wlan0` (STA) + `wlan1` (AP) on the single 2.4 GHz radio.
- Static `wpa_supplicant` + `hostapd` (`libnl-tiny`), `dnsmasq`, and `iptables` NAT (`bridge0 -> wlan0`) so **any** 2.4 GHz Wi-Fi router can be extended without WDS.
- Mobile-friendly web dashboard at `http://192.168.225.1:8080/` to scan networks, configure upstream/extended SSIDs, monitor signal strength (`dBm`), and reboot.

---

## Hardware (`JioFi 3 JMR541`)

| Front | Back (Label & Slots) |
| :---: | :---: |
| ![JioFi JMR541 Front](docs/images/front.jpeg) | ![JioFi JMR541 Back](docs/images/back.jpeg) |

---

## Key Features

- **Universal Router Compatibility:** Works with **any** 2.4 GHz WPA2-PSK router or ISP ONT (no WDS/4-address support required on the upstream router).
- **Zero Extra Hardware & No SIM Required:** Runs natively on the JMR541's internal **Realtek RTL8189ES** SDIO radio; LTE cellular data is never used.
- **Mobile-First Web Dashboard (`http://192.168.225.1:8080/`):** Scan nearby 2.4 GHz networks, select your upstream router, set your extended SSID/password, monitor signal strength (`dBm`) and connected clients, or reboot from any phone or laptop.
- **Non-Destructive & 100% Recoverable:** Modifies **only** the `system` (`mtd23`) partition. Bootloaders (`sbl`, `aboot`), `boot.img`, `recovery`, `recoveryfs`, modem, IMEI, and RF calibration partitions remain untouched.

---

## Web Dashboard (`http://192.168.225.1:8080/`)

- **Default Login:** `administrator` / `administrator` (configured in `/etc/httpd-repeater.conf` — change this if untrusted guests share the network).

<img width="1917" height="1012" alt="JMR541 Repeater Dashboard" src="https://github.com/user-attachments/assets/25cd8270-40c0-4bb3-964d-4d8b449a5a21" />

![JMR541 Wi-Fi Repeater Web Dashboard](docs/images/repeater-ui.png)

---

## Technical Architecture

```
[Any 2.4 GHz Upstream Wi-Fi Router (BSNL / JioFiber / Airtel / TP-Link / Hotspot)]
        ▲
        │ 2.4 GHz STA (wlan0 — wpa_supplicant + udhcpc)
        ▼
[JioFi JMR541 (Qualcomm MDM9607 • Linux 3.18.20 • RTL8189ES Concurrent Driver)]
  ├── rtl8189es-concurrent.ko  (Dual-interface STA + AP on single radio)
  ├── hostapd + bridge0        (Extended AP on wlan1, 192.168.225.1/24)
  ├── dnsmasq                  (DHCP 192.168.225.20–250 + DNS forwarder)
  └── iptables NAT             (MASQUERADE bridge0 -> wlan0; LTE excluded)
        ▲
        │ 2.4 GHz AP (wlan1 — Extended Wi-Fi)
        ▼
[Phones / Laptops / Smart TVs / IoT Devices]
```

### Hardware & Firmware Findings (Verified on Device)
- **SoC & Kernel:** Qualcomm `MDM9607` (`LE.BR.1.3.1-05110-9x50`), Linux `3.18.20 preempt mod_unload ARMv7 p2v8`.
- **Wi-Fi Chipset:** Realtek `RTL8189ES` (SDIO `024C:8179`). Stock `rtl8189es.ko` lacked `VXD`/`VAP`/`CONCURRENT_MODE`, so a matching GPL `rtl8189es-concurrent.ko` (`CONFIG_IOCTL_CFG80211` + `CONFIG_CONCURRENT_MODE`) was cross-compiled with `netdev_ops` offset `0x118` matching the stock `boot.img` kernel.
- **Stock Rootfs Fixes:** Re-extracted with `ubireader_extract_files -k -x` to preserve POSIX execute/setuid bits, packed with `mkfs.ubifs -c 1073 -F` and `ubinize`, and fixed the truncated stock `udhcpc.script` so `wlan0` configures its default gateway and DNS properly.

---

## Quick Start

1. **Charge Battery:** Ensure the JMR541 battery is **> 40%** charged.
2. **Enter Fastboot Mode:** Remove battery → hold the **Reset** pinhole → plug in USB → release when all LEDs turn **RED**.
3. **Flash `system-repeater.img`:**
   ```powershell
   fastboot devices
   fastboot erase system
   fastboot flash system .\firmware\build\system-repeater.img
   fastboot reboot
   ```
4. **Configure Your Router:** Reinsert the battery, power on (~45s first boot), connect via Wi-Fi or USB, open **`http://192.168.225.1:8080/`** (`administrator` / `administrator`), click **Scan Upstream Wi-Fi**, select your router, set your extended SSID/password, and click **Save & Connect**.

> Full step-by-step instructions (including reverting to stock): [docs/installation-guide.md](docs/installation-guide.md)

---

## Live Verification & Throughput Benchmark

| Test | Result | Details |
| :--- | :--- | :--- |
| **Upstream Association & DHCP** | **PASS** | `wlan0` associated (`-47 dBm`) and received upstream IP via `udhcpc` |
| **Downstream AP, DHCP & DNS** | **PASS** | `192.168.225.x` lease + DNS resolution via `192.168.225.1` |
| **ICMP Ping & HTTPS** | **PASS** | `8.8.8.8` 0% loss (77–97 ms); `https://www.google.com` HTTP `200` |
| **Fast.com Speed Benchmark** | **19 Mbps** | vs **53 Mbps** direct (expected ~50% single-radio half-duplex ceiling on 20 MHz 1x1 802.11n) |

---

## LED Indicators

| State | Out of the Box (Stock) | After Flashing (`system-repeater.img`) |
| :--- | :--- | :--- |
| **Normal Boot / Running** | Power/Battery + Wi-Fi LED ON; LTE LED blinks/red without SIM | Power/Battery + Wi-Fi LED ON (`bridge0` + `wlan1` AP active; LTE unused) |
| **Charging (Deep-Discharged)** | Red battery LED blinks until cell voltage recovers | Unchanged (stock PMIC/battery safety preserved) |
| **Fastboot Mode** | All LEDs turn **RED** (hold Reset pinhole + plug USB without battery) | Unchanged (`aboot` `V065` Fastboot intact for instant recovery) |

---

## Documentation & Repository Map

| Path | Description |
| :--- | :--- |
| [docs/hardware-research.md](docs/hardware-research.md) | Verified SoC, kernel `IKCFG_ST`, NAND layout, and `rtl8189es.ko` ELF audit |
| [docs/wireless-feasibility.md](docs/wireless-feasibility.md) | Driver capabilities and repeater architecture feasibility analysis |
| [docs/network-architecture.md](docs/network-architecture.md) | Routed NAT (`bridge0 -> wlan0`) design for universal router compatibility |
| [docs/recovery-procedure.md](docs/recovery-procedure.md) | Partition safety rules, SHA-256 checksums, and Fastboot recovery |
| [docs/installation-guide.md](docs/installation-guide.md) | Flashing, universal router setup, security hardening, and stock revert |
| [docs/testing-report.md](docs/testing-report.md) | Live connectivity, DNS, ping, HTTPS, and Fast.com throughput results |
| [firmware/build-instructions.md](firmware/build-instructions.md) | Reproducible WSL2 cross-compilation (`rtl8189es.ko`, `wpa_supplicant`, `hostapd`, UBIFS) |
| [configuration/](configuration/) | `repeater.sh` service manager and `repeater.conf.example` |
| [web-dashboard/](web-dashboard/) | Mobile-friendly `repeater.html` UI and `repeater.cgi` backend |
| [scripts/](scripts/) | Windows 11 read-only USB, network, device, and checksum audit scripts |

---

## Frequently Asked Questions

<details>
<summary><strong>Do I need a Jio SIM card or active mobile recharge?</strong></summary>

No. The repeater works with **no SIM card** inserted and never uses cellular LTE data for internet routing.
</details>

<details>
<summary><strong>Which upstream routers are supported?</strong></summary>

**Any** 2.4 GHz WPA2-PSK router or hotspot—including BSNL Fiber, JioFiber, Airtel Xstream, TP-Link, D-Link, ASUS, and Android/iPhone hotspots. Because it uses routed NAT (`MASQUERADE` on `wlan0`), the upstream router does not need WDS or 4-address support. *(Note: Avoid non-ASCII Unicode characters or trailing spaces in the upstream SSID.)*
</details>

<details>
<summary><strong>Why is the repeater speed (~19 Mbps) lower than direct Wi-Fi (~53 Mbps)?</strong></summary>

The JMR541 has a single 2.4 GHz 1x1 `RTL8189ES` radio shared by both `wlan0` (upstream) and `wlan1` (downstream). Because Wi-Fi is half-duplex, every packet is transmitted twice over the same radio, cutting theoretical throughput roughly in half. Matching `AP_CHANNEL` in `/usr/sbin/repeater.sh` to your upstream router's channel avoids channel-switching overhead.
</details>

<details>
<summary><strong>Why do I use port :8080 instead of http://192.168.225.1/repeater.html?</strong></summary>

Foxconn's stock `thttpd` on port `80` enforces a hardcoded URL whitelist and returns `403 Forbidden` for custom pages. The repeater dashboard runs on `busybox httpd` at `http://192.168.225.1:8080/` with Basic Auth (`administrator` / `administrator`).
</details>

<details>
<summary><strong>What if the device won't boot (05C6:900E) or I want to revert to stock?</strong></summary>

Unplug USB and remove the battery for 10 seconds to clear RAM, then hold the **Reset** pinhole while plugging in USB until all LEDs turn **RED** (Fastboot mode) and run:
```powershell
fastboot erase system
fastboot flash system .\firmware\stock\system.img
fastboot reboot
```
</details>

---

## Disclaimer

This custom firmware is unofficial, not affiliated with or supported by Reliance Jio or Foxconn, and modifying device software may void your warranty. Only the `system` (`mtd23`) partition is modified—bootloaders (`sbl`, `aboot`), `boot.img`, `recovery`, `recoveryfs`, and modem/IMEI/calibration partitions remain untouched. Always keep your battery charged **> 40%** before flashing, keep `firmware/stock/system.img` on hand for Fastboot recovery, and verify SHA-256 checksums against [docs/recovery-procedure.md](docs/recovery-procedure.md) before flashing.

---

© 2027 Lovnish Verma. Open-source project under the [MIT License](LICENSE).
