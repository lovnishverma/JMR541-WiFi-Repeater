# Installation & Usage Guide

## 1. Prerequisites
- JioFi 3 **JMR541** (`FXN_JMR541_R3.10`) with battery charged **> 40%**
- Windows 11 PC with `adb` / `fastboot` and WSL2 (`Ubuntu 24.04`)
- Stock `system.img` backup verified per [recovery-procedure.md](recovery-procedure.md)

## 2. Build `system-repeater.img`
Follow [build-instructions.md](file:///c:/Users/princ/Desktop/JMR541-WiFi-Repeater/firmware/build-instructions.md) to compile `rtl8189es-concurrent.ko`, static `wpa_supplicant`/`hostapd`, and pack `firmware/build/system-repeater.img` using `ubireader_extract_files -k -x`, `mkfs.ubifs -c 1073 -F`, and `ubinize`.

## 3. Flash via Fastboot (`system` Partition Only)
1. Power off JMR541, remove battery, hold Reset pinhole while plugging in USB until all LEDs turn **RED**.
2. Verify & flash:
   ```powershell
   fastboot devices
   fastboot erase system
   fastboot flash system .\firmware\build\system-repeater.img
   fastboot reboot
   ```
3. Reinsert battery and power on (~45s first boot).

## 4. Configure BSNL Fiber Repeater
1. Connect to the JMR541 via Wi-Fi or USB and open **`http://192.168.225.1:8080/`**.
2. Sign in with **`administrator`** / **`administrator`**.
3. Click **Scan Upstream Wi-Fi**, select your **BSNL Fiber** SSID, enter its password, set your **Extended Repeater SSID** (e.g., `Lovnish_Extended`) and password (8+ chars), and click **Save & Connect**.
4. Connect phones/laptops to your extended SSID. Settings persist across reboots on `/foxusr/repeater/repeater.conf`.

## 5. Revert to Stock Firmware
```powershell
fastboot erase system
fastboot flash system .\research\firmware_cache\extracted\system.img
fastboot reboot
```
