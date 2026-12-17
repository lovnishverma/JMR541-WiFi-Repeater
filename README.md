# JMR541-WiFi-Repeater

Reverse engineering and open-source firmware implementation converting a **JioFi 3 (JMR541)** 4G LTE hotspot into a wireless Wi-Fi repeater/range extender for a **BSNL Fiber** router — using **zero additional hardware** and **no SIM card**.

## Engineering Conclusion
**A. FEASIBLE (Verified on Live Hardware)**
- **Platform:** Qualcomm `MDM9607` (`LE.BR.1.3.1-05110-9x50`, Linux `3.18.20 preempt mod_unload ARMv7 p2v8`) + **Realtek RTL8189ES** SDIO Wi-Fi (`024C:8179`).
- **Solution:** Preserved stock `aboot`, `boot.img`, `recovery`, and all modem/calibration partitions; added a concurrent-mode `rtl8189es-concurrent.ko` + static `wpa_supplicant` (`wlan0` STA) + static `hostapd` (`wlan1` AP bridged to `bridge0`) + `dnsmasq` + `iptables` NAT + responsive web dashboard at `http://192.168.225.1:8080/`.

## Web Dashboard (`http://192.168.225.1:8080/`)
<img width="1917" height="1012" alt="image" src="https://github.com/user-attachments/assets/25cd8270-40c0-4bb3-964d-4d8b449a5a21" />

![JMR541 Wi-Fi Repeater Web Dashboard](docs/images/repeater-ui.png)

## Repository Structure
- [docs/hardware-research.md](docs/hardware-research.md) — SoC, kernel, NAND, and RTL8189ES hardware verification
- [docs/wireless-feasibility.md](docs/wireless-feasibility.md) — Driver ABI and repeater architecture analysis
- [docs/network-architecture.md](docs/network-architecture.md) — Routed NAT (`bridge0 -> wlan0`) design
- [docs/recovery-procedure.md](docs/recovery-procedure.md) — Partition safety rules and Fastboot recovery
- [docs/installation-guide.md](docs/installation-guide.md) — Flashing and web dashboard setup
- [docs/testing-report.md](docs/testing-report.md) — Live hardware connectivity, DNS, ping, and HTTPS test results
- [firmware/build-instructions.md](firmware/build-instructions.md) — Reproducible cross-compile & UBIFS build guide
- [configuration/repeater.sh](configuration/repeater.sh) — Repeater service manager
- [web-dashboard/repeater.html](web-dashboard/repeater.html) & [web-dashboard/repeater.cgi](web-dashboard/repeater.cgi) — Mobile-friendly configuration UI
- [scripts/](scripts/) — Windows 11 read-only audit & SHA-256 verification scripts

© 2027 Lovnish Verma. Open-source project.
