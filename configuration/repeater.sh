#!/bin/sh
# JMR541 Wireless Repeater Control Script (/usr/sbin/repeater.sh)
# Routes downstream AP (wlan1) -> upstream STA (wlan0) via NAT; LTE excluded.

CONF_FILE="/foxusr/repeater/repeater.conf"
WPA_CONF="/tmp/repeater_wpa.conf"
HOSTAPD_CONF="/tmp/repeater_hostapd.conf"
DNSMASQ_CONF="/tmp/repeater_dnsmasq.conf"
DNSMASQ_LEASES="/tmp/repeater_dnsmasq.leases"

load_conf() {
    if [ ! -f "$CONF_FILE" ]; then
        echo "Missing $CONF_FILE" >&2
        exit 1
    fi
    . "$CONF_FILE"
}

stop_services() {
    killall wpa_supplicant 2>/dev/null || true
    killall hostapd 2>/dev/null || true
    killall dnsmasq 2>/dev/null || true
    killall udhcpc 2>/dev/null || true
    iptables -t nat -D POSTROUTING -o "$UPSTREAM_IFACE" -j MASQUERADE 2>/dev/null || true
    iptables -D FORWARD -i bridge0 -o "$UPSTREAM_IFACE" -j ACCEPT 2>/dev/null || true
    iptables -D FORWARD -i "$UPSTREAM_IFACE" -o bridge0 -m state --state RELATED,ESTABLISHED -j ACCEPT 2>/dev/null || true
    ifconfig "$UPSTREAM_IFACE" down 2>/dev/null || true
    ifconfig "$AP_IFACE" down 2>/dev/null || true
    rm -f "$WPA_CONF" "$HOSTAPD_CONF" "$DNSMASQ_CONF"
}

start_services() {
    load_conf
    if [ "$REPEATER_ENABLED" != "1" ]; then
        echo "Repeater disabled in config."
        exit 0
    fi

    # Ensure concurrent driver is loaded
    if ! lsmod | grep -q "^8189es"; then
        rmmod rtl8189es 2>/dev/null || true
        insmod /usr/lib/modules/3.18.20/kernel/drivers/net/wireless/rtl8189es/rtl8189es-concurrent.ko
        sleep 2
    fi

    # Bring up upstream STA
    ifconfig "$UPSTREAM_IFACE" up
    cat > "$WPA_CONF" <<EOF
ctrl_interface=/var/run/wpa_supplicant
ap_scan=1
network={
    ssid="$UPSTREAM_SSID"
    psk="$UPSTREAM_PSK"
    key_mgmt=WPA-PSK
}
EOF
    chmod 600 "$WPA_CONF"
    wpa_supplicant -B -i "$UPSTREAM_IFACE" -c "$WPA_CONF"

    # Wait up to 15s for upstream association, then request DHCP with full gateway+DNS script
    i=0
    while [ $i -lt 15 ]; do
        if iwconfig "$UPSTREAM_IFACE" 2>/dev/null | grep -q "Access Point: [0-9A-Fa-f:]"; then
            break
        fi
        sleep 1
        i=$((i + 1))
    done

    cat > /tmp/repeater_udhcpc.sh << 'DHCPC_EOF'
#!/bin/sh
case "$1" in
  deconfig)
    ifconfig "$interface" 0.0.0.0
    ;;
  bound|renew)
    ifconfig "$interface" "$ip" ${subnet:+netmask "$subnet"} up
    if [ -n "$router" ]; then
      while route del default 2>/dev/null; do :; done
      for r in $router; do
        route add default gw "$r" dev "$interface"
        break
      done
    fi
    if [ -n "$dns" ]; then
      : > /etc/resolv.conf
      for d in $dns; do
        echo "nameserver $d" >> /etc/resolv.conf
      done
    fi
    ;;
esac
DHCPC_EOF
    chmod 755 /tmp/repeater_udhcpc.sh
    udhcpc -i "$UPSTREAM_IFACE" -s /tmp/repeater_udhcpc.sh -b -p /var/run/udhcpc."$UPSTREAM_IFACE".pid

    # Bring up downstream AP bridged to bridge0 (shares 192.168.225.1/24 with USB RNDIS)
    brctl addbr bridge0 2>/dev/null || true
    ifconfig bridge0 "$AP_IP" netmask "$AP_NETMASK" up
    ifconfig "$AP_IFACE" 0.0.0.0 up
    cat > "$HOSTAPD_CONF" <<EOF
interface=$AP_IFACE
bridge=bridge0
driver=nl80211
ssid=$AP_SSID
hw_mode=g
channel=$AP_CHANNEL
ieee80211n=1
wpa=2
wpa_passphrase=$AP_PSK
wpa_key_mgmt=WPA-PSK
rsn_pairwise=CCMP
EOF
    chmod 600 "$HOSTAPD_CONF"
    hostapd -B "$HOSTAPD_CONF"

    # Restart dnsmasq cleanly on bridge0 (avoids port 53/67 conflict with QCMAP dnsmasq)
    killall dnsmasq 2>/dev/null || true
    sleep 1
    cat > "$DNSMASQ_CONF" <<EOF
interface=bridge0
bind-interfaces
no-resolv
server=8.8.8.8
server=1.1.1.1
dhcp-range=$DHCP_START,$DHCP_END,12h
dhcp-option=3,$AP_IP
dhcp-option=6,$AP_IP
dhcp-leasefile=$DNSMASQ_LEASES
EOF
    dnsmasq -C "$DNSMASQ_CONF"

    # Allow DHCP/DNS/HTTP on bridge0 and enable IPv4 NAT via upstream wlan0 (never LTE)
    iptables -I INPUT -i bridge0 -p udp --dport 67:68 -j ACCEPT 2>/dev/null || true
    iptables -I INPUT -i bridge0 -p udp --dport 53 -j ACCEPT 2>/dev/null || true
    iptables -I INPUT -i bridge0 -p tcp --dport 8080 -j ACCEPT 2>/dev/null || true
    echo 1 > /proc/sys/net/ipv4/ip_forward
    iptables -t nat -I POSTROUTING -o "$UPSTREAM_IFACE" -j MASQUERADE
    iptables -I FORWARD -i bridge0 -o "$UPSTREAM_IFACE" -j ACCEPT
    iptables -I FORWARD -i "$UPSTREAM_IFACE" -o bridge0 -m state --state RELATED,ESTABLISHED -j ACCEPT
}

scan_networks() {
    ifconfig wlan0 up 2>/dev/null || true
    iw dev wlan0 scan 2>/dev/null | awk '
        /^BSS / { bss=$2; ssid=""; sig="" }
        /signal:/ { sig=$2 " " $3 }
        /SSID: / { sub(/^[ \t]*SSID: /, ""); ssid=$0; if (ssid != "") printf "%s\t%s\t%s\n", ssid, sig, bss }
    ' | head -n 30
}

show_status() {
    load_conf 2>/dev/null || true
    UP_IP=$(ifconfig "${UPSTREAM_IFACE:-wlan0}" 2>/dev/null | awk '/inet addr:/{sub(/addr:/,"",$2); print $2}' | head -n1)
    SIG=$(iw dev "${UPSTREAM_IFACE:-wlan0}" link 2>/dev/null | awk '/signal:/{print $2 " " $3}')
    CLIENTS=$(wc -l < "$DNSMASQ_LEASES" 2>/dev/null || echo 0)
    echo "upstream_ssid=${UPSTREAM_SSID:-}"
    echo "upstream_ip=${UP_IP:-disconnected}"
    echo "upstream_signal=${SIG:-N/A}"
    echo "ap_ssid=${AP_SSID:-}"
    echo "clients=${CLIENTS:-0}"
}

case "$1" in
    start)   start_services ;;
    stop)    load_conf 2>/dev/null || true; stop_services ;;
    restart) load_conf 2>/dev/null || true; stop_services; sleep 1; start_services ;;
    scan)    scan_networks ;;
    status)  show_status ;;
    *)       echo "Usage: $0 {start|stop|restart|scan|status}" >&2; exit 1 ;;
esac
