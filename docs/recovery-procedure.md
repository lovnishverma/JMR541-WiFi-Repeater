# Recovery and Safety Procedure (Phase 5)

## 1. Partition Safety Rules (Strict)

Per `sheikhshahnawaz41299/JIOFI-3-JMR541-Firmware/mount.txt`, the JMR541 uses a **256 MiB SLC NAND** (`mtd0`–`mtd23`, 128 KiB eraseblock).

- **NEVER erase, overwrite, or modify:**
  - Bootloaders & TrustZone: `sbl` (`mtd0`), `mibib` (`mtd1`), `tz` (`mtd4`), `rpm` (`mtd5`), `aboot` (`mtd6`), `aboot_bak` (`mtd7`), `sec` (`mtd12`)
  - Radio, IMEI, Calibration & Identity: `efs2` (`mtd2`), `foxnv` (`mtd3`), `modem` (`mtd10`), `modem_bak` (`mtd11`), `nvram` (`mtd19`), `foxcal` (`mtd21`), `foximg` (`mtd22`)
- **Preserve untouched:** `boot` (`mtd8`), `recovery` (`mtd14`), `recoveryfs` (`mtd17`), `foxusr` (`mtd20`)
- **Only target for repeater overlay (if/when Phase 4 is ready and approved):** `system` (`mtd23`)

## 2. Verified Stock Image Checksums (`FXN_JMR541_R3.10`)

| File | Size (Bytes) | SHA-256 | Source |
| :--- | :--- | :--- | :--- |
| `JMR_541_original_system.zip` | — | `DB5136B6690B8B6A402494CC8D8ABED7A62920B8B2D890DFD9C03670DB1434A2` | `uc-priyadmm/jiofiunlocked` |
| `boot.img` | `7,471,104` | `95e817176f49c5a8717969831c099f846ae95dd549751e2fe6cd4f8f3df12b3c` | `sheikhshahnawaz41299/JIOFI-3-JMR541-Firmware` |

*(Unpacked `system.img` size: `40,894,464` bytes — exact match between both repositories.)*

## 3. Bootloader Recovery Mechanism (Fastboot via `aboot`)

1. Ensure battery is **> 40%** charged (do not flash on a low/marginal battery).
2. Power off the JMR541 and **remove the battery**.
3. Locate the **Reset** pinhole button.
4. Hold the Reset button with a SIM ejector/paperclip while plugging the micro-USB cable into the Windows 11 PC.
5. Release the button as soon as all display LEDs turn **RED** (Little Kernel `aboot` Fastboot mode).
6. Verified live Fastboot connection (read-only):
   - Device ID: `9a994110` (`USB\VID_18D1&PID_D00D`, `Android Bootloader Interface`)
   - Bootloader: `V065` (`kernel: lk`, `product: JioFi3.1`, `max-download-size: 0x4500000`)
   - Reboot verified via `fastboot reboot`.
7. To restore stock `system.img` if any future `system` modification fails to boot:
   ```powershell
   fastboot erase system
   fastboot flash system .\research\firmware_cache\extracted\system.img
   fastboot reboot
   ```
   *(If the device falls back to `recoveryfs`, `uc-priyadmm/jiofiunlocked/FAQs.md` notes booting normally or restoring `recoveryfs` only if needed; we will keep `recovery` and `recoveryfs` untouched.)*

## 4. Risks & Fallbacks
- **Battery brownout during NAND write:** Can corrupt `system` UBIFS; mitigated by requiring >40% battery before any Fastboot write and keeping `boot`, `recovery`, and `aboot` untouched.
- **EDL (9008) / UART:** `boot.img` cmdline confirms UART console at `ttyHSL0,115200,n8` (`0x78b3000`) on PCB test pads if `aboot` were ever damaged (which will not happen as long as `aboot`/`sbl`/`mibib` are never touched).
