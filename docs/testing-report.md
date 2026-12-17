# Testing Report (Phase 6)

## 1. Test Environment
- **Device:** JioFi 3 `JMR541` (`FXN_JMR541_V015`, `FXN_JMR541_R3.10`, kernel `3.18.20 preempt mod_unload ARMv7 p2v8`)
- **Firmware:** `system-repeater.img` v4 (SHA-256 `815751621e14f20a2088ea7be496c079cd2a54b98cca22dba506bf49bba33f38`), stock `boot.img` & `aboot` preserved
- **Upstream AP (Bench Test):** `Device 360` (2.4 GHz, `-47 dBm`)
- **Extended AP:** `test` (Channel 6, 802.11n WPA2-Personal)
- **Downstream Client:** Windows 11 (`Intel Wi-Fi 6E AX211`, IP `192.168.225.161`, Gateway `192.168.225.1`)

## 2. Observed Results

| Check | Result | Observed Evidence |
| :--- | :--- | :--- |
| **Concurrent Driver Load** | **PASS** | `rtl8189es-concurrent.ko` loaded on stock `3.18.20` kernel with zero oops/panic |
| **Upstream Wi-Fi Scan** | **PASS** | `http://192.168.225.1:8080/cgi-bin/repeater.cgi?action=scan` returned 4 nearby 2.4 GHz SSIDs |
| **Upstream STA Association + DHCP** | **PASS** | `upstream_ssid: "Device 360"`, `upstream_ip: "10.182.115.162"`, `upstream_signal: "-47 dBm"` |
| **Downstream AP + DHCP** | **PASS** | Client `192.168.225.161` received DHCP lease & default route `192.168.225.1` (metric `55`) |
| **DNS Resolution** | **PASS** | `nslookup google.com 192.168.225.1` resolved `google.com` (`142.250.122.139`, etc.) |
| **ICMP Ping (`8.8.8.8`)** | **PASS** | 3/3 packets received, 0% loss, min 77 ms / avg 85 ms / max 97 ms |
| **HTTPS End-to-End** | **PASS** | `https://www.google.com` returned `HTTP 200` routed solely via `192.168.225.1` |

## 3. Known Limitations & Items for Home BSNL Soak Test
- **Special-character SSIDs:** SSIDs containing non-ASCII Unicode characters (e.g., curly apostrophe `’`) or trailing spaces are hex-escaped by `iw scan`; use standard ASCII SSIDs for upstream configuration.
- **Pending Home Verification:** Long-duration soak test, throughput benchmark vs direct BSNL Fiber, and BSNL router reboot recovery should be validated once connected to the target `BSNL_HOME` router.
