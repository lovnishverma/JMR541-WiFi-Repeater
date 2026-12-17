# Network Architecture (Phase 4 Design)

## 1. Traffic Flow

```
[BSNL Fiber Router]
        ▲
        │ 2.4 GHz Wi-Fi (Upstream STA: wlan0, DHCP via udhcpc)
        ▼
[JioFi JMR541 (MDM9607 + RTL8189ES)]
  ├── wlan0  : Upstream STA (wpa_supplicant + udhcpc, default route)
  ├── wlan1  : Downstream AP (hostapd, SSID: Lovnish_Extended, 192.168.225.1/24)
  ├── usb0   : USB RNDIS (optional management/tethering, bridged or routed)
  ├── dnsmasq: DHCP (192.168.225.20–250) + DNS forwarder on 192.168.225.1
  └── iptables NAT: MASQUERADE on wlan0 (LTE rmnet_data* excluded from default route)
        ▲
        │ 2.4 GHz Wi-Fi (Downstream AP: wlan1)
        ▼
[Phones / Laptops / IoT Devices]
```

## 2. Why Routed NAT (`wlan0` + `wlan1`) Instead of L2 Bridge (`br0`)
- Standard 802.11 APs (including BSNL Fiber ONTs) drop frames with unknown source MACs from a non-WDS client (`3-address` frame limitation).
- Routed NAT (`MASQUERADE` on `wlan0`) works universally with any BSNL Fiber ONT/router without requiring WDS/4-address support.
- Stock `boot.img` kernel (`3.18.20`) already has `CONFIG_NF_NAT_MASQUERADE_IPV4=y`, `CONFIG_IP_NF_IPTABLES=y`, and `CONFIG_IP_NF_TARGET_MASQUERADE=y` compiled in.

## 3. Persistent Configuration & Security
- Upstream and downstream settings stored in `/foxusr/repeater/repeater.conf` (`chmod 600`, root-only).
- Web dashboard (`thttpd` CGI at `/cgi-bin/en-jio/repeater.cgi`) requires authenticated `QSESSIONID` session.
- Passwords are never written to `dmesg`, `/var/log`, or returned in plaintext API responses.
- LTE data (`3gcm` / `rmnet_data*`) is not used as default route when repeater mode is active.
