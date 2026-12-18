# Recovery and Safety Procedure (Phase 5)

## 1. Partition Safety Rules (Strict)

Per `sheikhshahnawaz41299/JIOFI-3-JMR541-Firmware/mount.txt`, the JMR541 uses a **256 MiB SLC NAND** (`mtd0`–`mtd23`, 128 KiB eraseblock).

- **NEVER erase, overwrite, or modify:**
  - Bootloaders & TrustZone: `sbl` (`mtd0`), `mibib` (`mtd1`), `tz` (`mtd4`), `rpm` (`mtd5`), `aboot` (`mtd6`), `aboot_bak` (`mtd7`), `sec` (`mtd12`)
  - Radio, IMEI, Calibration & Identity: `efs2` (`mtd2`), `foxnv` (`mtd3`), `modem` (`mtd10`), `modem_bak` (`mtd11`), `nvram` (`mtd19`), `foxcal` (`mtd21`), `foximg` (`mtd22`)
- **Preserve untouched:** `boot` (`mtd8`), `recovery` (`mtd14`), `recoveryfs` (`mtd17`), `foxusr` (`mtd20`)
- **Only target modified:** `system` (`mtd23`)

## 2. Verified Stock & Repeater Image Checksums (`FXN_JMR541_R3.10`)

| File | Size (Bytes) | SHA-256 | Location |
| :--- | :--- | :--- | :--- |
| `system.img` (Stock) | `40,894,464` | Matches `JMR_541_original_system.zip` (`DB5136B6690B8B6A402494CC8D8ABED7A62920B8B2D890DFD9C03670DB1434A2`) | [firmware/stock/system.img](../firmware/stock/system.img) |
| `boot.img` (Stock) | `7,471,104` | `95e817176f49c5a8717969831c099f846ae95dd549751e2fe6cd4f8f3df12b3c` | [firmware/stock/boot.img](../firmware/stock/boot.img) |
| `system-repeater.img` (v4) | `28,835,840` | `815751621e14f20a2088ea7be496c079cd2a54b98cca22dba506bf49bba33f38` | [firmware/build/system-repeater.img](../firmware/build/system-repeater.img) |

## 3. Bootloader Recovery Mechanism (Fastboot via `aboot`)

1. Ensure battery is **> 40%** charged (do not flash on a low/marginal battery).
2. Power off the JMR541 and **remove the battery**.
3. Locate the **Reset** pinhole button.
4. Hold the Reset button with a SIM ejector/paperclip while plugging the micro-USB cable into the Windows 11 PC.
5. Release the button as soon as all display LEDs turn **RED** (Little Kernel `aboot` Fastboot mode).
6. Verified live Fastboot connection:
   - Device ID: `9a994110` (`USB\VID_18D1&PID_D00D`, `Android Bootloader Interface`)
   - Bootloader: `V065` (`kernel: lk`, `product: JioFi3.1`, `max-download-size: 0x4500000`)
7. To restore stock `system.img` anytime:
   ```powershell
   fastboot erase system
   fastboot flash system .\firmware\stock\system.img
   fastboot reboot
   ```

## 4. CrashDump (`05C6:900E`) & Fallback Notes
- If a bad `system` image triggers Qualcomm CrashDump (`QHSUSB__BULK`, `USB\VID_05C6&PID_900E`), unplug USB and **remove the battery for 10 seconds** to clear RAM, then re-enter Fastboot via the Reset pinhole and restore `firmware/stock/system.img`.
- **Battery brownout during NAND write:** Mitigated by requiring >40% battery before any Fastboot write and keeping `boot`, `recovery`, and `aboot` untouched.
- **UART:** `boot.img` cmdline confirms serial console at `ttyHSL0,115200,n8` (`0x78b3000`) on PCB test pads if low-level console debugging is ever needed.
