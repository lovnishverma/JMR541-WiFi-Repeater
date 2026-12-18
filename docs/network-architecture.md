# Network Architecture (Phase 4 Design)

## 1. Universal Routed Repeater Topology

```
[Any 2.4 GHz Upstream Wi-Fi Router / ISP ONT / Mobile Hotspot]
        ▲
        │ 2.4 GHz Wi-Fi (Upstream STA: wlan0, DHCP via udhcpc)
        ▼
[JioFi JMR541 (MDM9607 + RTL8189ES)]
  ├── wlan0  : Upstream STA (wpa_supplicant + custom udhcpc script, default route)
  ├── wlan1  : Downstream AP (hostapd, bridged into bridge0)
  ├── bridge0: LAN Bridge (192.168.225.1/24 — shares wlan1 + USB RNDIS)
  ├── dnsmasq: DHCP (192.168.225.20–250) + DNS forwarder (8.8.8.8 / 1.1.1.1)
  └── iptables NAT: MASQUERADE on wlan0 (LTE rmnet_data* excluded from default route)
        ▲
        │ 2.4 GHz Wi-Fi (Downstream AP: wlan1)
        ▼
[Phones / Laptops / Smart TVs / IoT Devices]
```

## 2. Why Routed NAT (`bridge0 -> wlan0`) Works With Every Router
- **No WDS / 4-Address Requirement:** Standard 802.11 routers (including ISP-locked ONTs from BSNL, JioFiber, Airtel, and consumer TP-Link/D-Link routers) drop L2-bridged frames with unknown source MACs from non-WDS clients.
- **Universal Compatibility:** Routed NAT (`MASQUERADE` on `wlan0`) makes all downstream client traffic appear from the JMR541's own `wlan0` MAC address, so **any** standard WPA2-PSK access point accepts it.
- **Kernel Support Built In:** Stock `boot.img` (`3.18.20`) already includes `CONFIG_NF_NAT_MASQUERADE_IPV4=y`, `CONFIG_IP_NF_IPTABLES=y`, `CONFIG_IP_NF_TARGET_MASQUERADE=y`, and `CONFIG_BRIDGE=y`.
- **Single-Subnet Management:** Bridging `wlan1` into `bridge0` (`hostapd` `bridge=bridge0`) avoids IP/port collisions with USB RNDIS and ensures `http://192.168.225.1:8080/` works identically over both USB and Wi-Fi.

## 3. Persistent Configuration & Security
- Upstream and downstream settings are stored persistently at `/foxusr/repeater/repeater.conf` (`chmod 600`, root-only).
- Web dashboard (`busybox httpd` on port `8080` + `/usr/www-repeater/cgi-bin/repeater.cgi`) is protected by Basic Auth (`/etc/httpd-repeater.conf`).
- Passwords are sanitized before writing config files and are never logged or returned in API responses.
- Cellular LTE (`3gcm` / `rmnet_data*`) is excluded from the default route when repeater mode is active.
