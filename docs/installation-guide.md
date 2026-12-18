# Installation & Usage Guide

This guide covers flashing `system-repeater.img` onto your **JioFi 3 (JMR541)** and configuring it as a wireless repeater for **any 2.4 GHz Wi-Fi router** (BSNL Fiber, JioFiber, Airtel Xstream, TP-Link, D-Link, ASUS, or a mobile hotspot).

## 1. Prerequisites
- **Device:** JioFi 3 **JMR541** (`FXN_JMR541_R3.10`) with battery charged **> 40%**
- **PC Tools:** Windows 11 with `adb` / `fastboot` (Android Platform Tools)
- **Safety Backup:** Verify stock `system.img` is present at `firmware/stock/system.img` per [recovery-procedure.md](recovery-procedure.md)

## 2. Obtain or Build `system-repeater.img`
- **Option A (Prebuilt):** Download `system-repeater.img` from the [GitHub Releases page](https://github.com/lovnishverma/JMR541-WiFi-Repeater/releases/tag/v1.0.0) (or use `firmware/build/system-repeater.img` in this repo) and verify its SHA-256:
  ```powershell
  .\scripts\firmware-verification.ps1 -TargetPath .\firmware\build\system-repeater.img -ExpectedSha256 815751621e14f20a2088ea7be496c079cd2a54b98cca22dba506bf49bba33f38
  ```
- **Option B (Build from Source):** Follow [build-instructions.md](../firmware/build-instructions.md) in WSL2 (`Ubuntu 24.04`).

## 3. Flash via Fastboot (`system` Partition Only)
1. Power off the JMR541 and unplug USB.
2. **Remove the battery.**
3. Press and hold the **Reset** pinhole button with a paperclip/SIM ejector while plugging in the micro-USB cable.
4. Release the Reset button as soon as all display LEDs turn **RED** (Fastboot mode).
5. Verify connection and flash **only** the `system` partition:
   ```powershell
   fastboot devices
   fastboot erase system
   fastboot flash system .\firmware\build\system-repeater.img
   fastboot reboot
   ```
6. **Reinsert the battery** and power on the JMR541 (~45 seconds on first boot).

## 4. Configure Any Upstream Wi-Fi Router
1. Connect your phone or laptop to the JMR541 (via USB RNDIS or its Wi-Fi network).
2. Open **`http://192.168.225.1:8080/`** in any browser.
3. Sign in with the default credentials: **`administrator`** / **`administrator`**.
4. Tap **Scan Upstream Wi-Fi**, select your **2.4 GHz router SSID** from the dropdown (or type it manually), and enter its Wi-Fi password.
5. Enter your desired **Extended Repeater SSID** (e.g., `MyHome_Extended`) and a WPA2 password (at least 8 characters).
6. Tap **Save & Connect** and wait ~20–30 seconds.
7. Connect your phones, laptops, or IoT devices to your new extended SSID. Settings persist across reboots in `/foxusr/repeater/repeater.conf`.

## 5. Tips for Best Speed & Security
- **Placement:** Place the JMR541 halfway between your main router and the dead zone (aim for `-45` to `-65 dBm` upstream signal).
- **2.4 GHz ASCII SSIDs:** Use standard ASCII characters for your upstream SSID (non-ASCII Unicode symbols or trailing spaces are hex-escaped by `iw scan`).
- **Change Default Admin Password:** If untrusted guests will connect to your extended Wi-Fi, update `/etc/httpd-repeater.conf` (`/:administrator:<new_password>`) before flashing or via shell.

## 6. Revert to Stock Firmware Anytime
Enter Fastboot mode (LEDs **RED**) and run:
```powershell
fastboot erase system
fastboot flash system .\firmware\stock\system.img
fastboot reboot
```
