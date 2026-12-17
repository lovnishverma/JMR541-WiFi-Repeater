# JioFi JMR541 Hardware Database (Phase 1)

> **Status:** Initial OSINT & Partition Dump Analysis Complete — Awaiting Live Device Audit

## 1. Device Identity (Verified from Physical Label & Community Dumps)

| Attribute | Value | Evidence / Source | Confidence |
| :--- | :--- | :--- | :--- |
| **Marketing Name** | JioFi 3 | Physical label (`SSID: JioFi3_435318`) | High |
| **Model** | JMR541 (Black) | Physical label (`JMR541(Black)`) | High |
| **ODM / Manufacturer** | Foxconn | Partition names (`foxnv`, `foxusr`, `foxcal`, `foximg`) & firmware prefix `FXN_JMR541_*` | High |
| **Origin** | Designed in India / Made in Vietnam | Physical label | High |
| **MAC Address (WLAN)** | `2C:6F:C9:43:53:18` | Physical label (`MAC ID: 2C6FC9435318`) | High |
| **Web UI URL** | `http://jiofi.local.html` | Physical label | High |

## 2. Core Platform & Storage (Verified from `mount.txt` & Public Specs)

| Component | Specification | Evidence / Source | Confidence | Remaining Uncertainty |
| :--- | :--- | :--- | :--- | :--- |
| **SoC** | Qualcomm MDM9207 | Qualcomm platform specs / community JMR541 dumps | Medium-High | Exact revision (`MDM9207-0` vs `MDM9207-1`) to be confirmed via `cat /proc/cpuinfo` or firmware inspection |
| **CPU Architecture** | ARMv7-A (ARM Cortex-A7) | MDM9207 datasheet / reference platform | Medium-High | Clock speed & core count on JMR541 to be verified from kernel/firmware |
| **RAM** | TBD (typically 128 MB–256 MB LPDDR2/3 on MDM9207 MiFi) | — | Low | Must be verified via `/proc/meminfo` or `system.img`/boot logs |
| **Flash Storage** | 256 MiB SLC NAND (`mtd0`–`mtd23`, 128 KiB eraseblock `0x00020000`) | `sheikhshahnawaz41299/JIOFI-3-JMR541-Firmware/mount.txt` | High | Exact NAND chip vendor/model |
| **Removable Storage** | microSD slot (`mmcblk0`) | Physical label/slot + `mount.txt` | High | — |
| **Wi-Fi Subsystem** | 2.4 GHz 802.11b/g/n (up to 150 Mbps, 1x1) | Public JMR541 specs | Medium-High | **Exact Wi-Fi chipset (e.g., WCN3610/WCN3615/QCA) & kernel driver (`.ko`) must be verified** from `system.img` / `lsmod` |
| **Bootloader** | Qualcomm `sbl` + `aboot` (Little Kernel / Fastboot) | `mount.txt` (`mtd0`, `mtd6`, `mtd7`) + `GUIDE.md` | High | Exact bootloader lock state / OEM unlock restrictions |
| **Operating System** | Embedded Linux (`LE.BR.1.3.1-05110-9x50`, Kernel `3.18.20 preempt mod_unload ARMv7 p2v8`) | Live `/cgi-bin/en-jio/mStatus.html` + `build.prop` + `rtl8189es.ko` | High | RAM capacity to be verified via `/proc/meminfo` |
| **Stock Firmware** | `FXN_JMR541_R3.10` (`Aug 22 01:28:27 CST 2017`) | Live `/cgi-bin/en-jio/mStatus.html` | High | — |
| **Hardware Revision** | `FXN_JMR541_V015` | Live `/cgi-bin/en-jio/mStatus.html` | High | — |
| **USB Interface (Stock)** | `USB\VID_0489&PID_E0A6&MI_00` (Foxconn RNDIS, `192.168.225.1`, 426 Mbps) | Live `usb-audit.ps1` (`Ethernet 3`) | High | `adb` is not exposed in stock USB composition |

## 3. NAND Partition Map (from `sheikhshahnawaz41299/JIOFI-3-JMR541-Firmware/mount.txt`)

| MTD | Size (Hex) | Size (KiB) | Name | Purpose / Notes | Safety Rule |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `mtd0` | `0x00140000` | 1,280 | `sbl` | Secondary Bootloader | **DO NOT MODIFY** |
| `mtd1` | `0x00140000` | 1,280 | `mibib` | Partition table (`--Can't Dump` in normal mode) | **DO NOT MODIFY** |
| `mtd2` | `0x00b40000` | 11,520 | `efs2` | Modem EFS / IMEI / NV (`--Can't Dump` in normal mode) | **DO NOT MODIFY** |
| `mtd3` | `0x00240000` | 2,304 | `foxnv` | Foxconn NV calibration/identity | **DO NOT MODIFY** |
| `mtd4` | `0x00100000` | 1,024 | `tz` | TrustZone | **DO NOT MODIFY** |
| `mtd5` | `0x00080000` | 512 | `rpm` | Resource Power Manager | **DO NOT MODIFY** |
| `mtd6` | `0x000c0000` | 768 | `aboot` | LK Bootloader (Fastboot) | **DO NOT MODIFY** |
| `mtd7` | `0x000c0000` | 768 | `aboot_bak` | Backup LK Bootloader | **DO NOT MODIFY** |
| `mtd8` | `0x00720000` | 7,296 | `boot` | Linux Kernel + ramdisk | Preserve if possible |
| `mtd9` | `0x00420000` | 4,224 | `scrub` | Scrub partition | **DO NOT MODIFY** |
| `mtd10` | `0x02600000` | 38,912 | `modem` | LTE Modem DSP firmware | **DO NOT MODIFY** |
| `mtd11` | `0x02600000` | 38,912 | `modem_bak` | Backup LTE Modem firmware | **DO NOT MODIFY** |
| `mtd12` | `0x00080000` | 512 | `sec` | Security / fuses | **DO NOT MODIFY** |
| `mtd13` | `0x00120000` | 1,152 | `misc` | Boot control / BCB | Caution |
| `mtd14` | `0x00720000` | 7,296 | `recovery` | Recovery kernel + ramdisk | Preserve |
| `mtd15` | `0x00060000` | 384 | `fota` | FOTA metadata | — |
| `mtd16` | `0x000a0000` | 640 | `fwinfo` | Firmware version info | Read-only reference |
| `mtd17` | `0x02700000` | 39,936 | `recoveryfs` | Recovery root filesystem | Preserve |
| `mtd18` | `0x00060000` | 384 | `cache` | Cache | — |
| `mtd19` | `0x00120000` | 1,152 | `nvram` | NVRAM | **DO NOT MODIFY** |
| `mtd20` | `0x00a20000` | 10,368 | `foxusr` | Foxconn user config/data | Backup before changes |
| `mtd21` | `0x008e0000` | 9,088 | `foxcal` | Foxconn RF calibration | **DO NOT MODIFY** |
| `mtd22` | `0x02980000` | 42,496 | `foximg` | Foxconn OEM image | **DO NOT MODIFY** |
| `mtd23` | `0x02700000` | 39,936 | `system` | Main root filesystem | Primary target if modification is feasible |
