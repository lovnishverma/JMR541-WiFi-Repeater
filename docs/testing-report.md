# Testing Report (Phase 6)

## 1. Test Environment
- **Device:** JioFi 3 `JMR541` (`FXN_JMR541_V015`, `FXN_JMR541_R3.10`, kernel `3.18.20 preempt mod_unload ARMv7 p2v8`)
- **Firmware:** `system-repeater.img` v4 (SHA-256 `815751621e14f20a2088ea7be496c079cd2a54b98cca22dba506bf49bba33f38`), stock `boot.img` & `aboot` preserved
- **Upstream AP (Bench Test):** `Device 360` (2.4 GHz, `-47 dBm`)
- **Extended AP:** `test` (Channel 6, 802.11n WPA2-Personal)
- **Downstream Client:** Windows 11 (`Intel Wi-Fi 6E AX211`, IP `192.168.225.161`, Gateway `192.168.225.1`)

## 2. Observed Connectivity Results

| Check | Result | Observed Evidence |
| :--- | :--- | :--- |
| **Concurrent Driver Load** | **PASS** | `rtl8189es-concurrent.ko` loaded on stock `3.18.20` kernel with zero oops/panic |
| **Upstream Wi-Fi Scan** | **PASS** | `http://192.168.225.1:8080/cgi-bin/repeater.cgi?action=scan` returned 4 nearby 2.4 GHz SSIDs |
| **Upstream STA Association + DHCP** | **PASS** | `upstream_ssid: "Device 360"`, `upstream_ip: "10.182.115.162"`, `upstream_signal: "-47 dBm"` |
| **Downstream AP + DHCP** | **PASS** | Client `192.168.225.161` received DHCP lease & default route `192.168.225.1` (metric `55`) |
| **DNS Resolution** | **PASS** | `nslookup google.com 192.168.225.1` resolved `google.com` (`142.250.122.139`, etc.) |
| **ICMP Ping (`8.8.8.8`)** | **PASS** | 3/3 packets received, 0% loss, min 77 ms / avg 85 ms / max 97 ms |
| **HTTPS End-to-End** | **PASS** | `https://www.google.com` returned `HTTP 200` routed solely via `192.168.225.1` |

## 3. Throughput Benchmark (Fast.com)

| Connection Path | Measured Speed | Notes |
| :--- | :--- | :--- |
| **Direct Wi-Fi (to upstream router)** | **53 Mbps** | Single hop |
| **Via JMR541 Repeater (`wlan0` STA + `wlan1` AP)** | **19 Mbps** | Two-hop single-radio 2.4 GHz 1x1 802.11n |

**Why 53 Mbps → 19 Mbps is expected on this hardware:**
1. **Single-radio half-duplex penalty (~50% ceiling):** `wlan0` and `wlan1` share one 2.4 GHz 1x1 `RTL8189ES` radio; every packet is received and re-transmitted on the same radio.
2. **20 MHz 802.11n PHY rate (`72/65 Mbps`):** With 802.11 framing, ACKs, and two-hop contention, 19–22 Mbps is near the practical limit.
3. **Channel matching tip:** `repeater.sh` defaults to `AP_CHANNEL=6`; matching `AP_CHANNEL` to your upstream router's channel avoids single-radio channel-hopping overhead.

## 4. Known Limitations & Recommendations
- **Special-character SSIDs:** SSIDs containing non-ASCII Unicode characters (e.g., curly apostrophe `’`) or trailing spaces are hex-escaped by `iw scan`; use standard ASCII SSIDs for upstream configuration.
- **2.4 GHz Only:** The JMR541's `RTL8189ES` radio supports 2.4 GHz (`802.11b/g/n`) only, so ensure your upstream router's 2.4 GHz band is enabled.
- **Long-Duration Soak:** Validate multi-hour stability, thermal behavior, and automatic reconnection after an upstream router reboot in your target deployment.
