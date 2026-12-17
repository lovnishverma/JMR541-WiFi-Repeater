#!/bin/sh
# JMR541 Repeater Web CGI (/usr/www-repeater/cgi-bin/repeater.cgi)
# Protected by busybox httpd Basic Auth (/etc/httpd-repeater.conf); never logs or returns passwords.

printf "Content-Type: application/json\r\nCache-Control: no-store\r\n\r\n"

CONF_DIR="/foxusr/repeater"
CONF_FILE="$CONF_DIR/repeater.conf"
REPEATER_BIN="/usr/sbin/repeater.sh"

# Parse query action
ACTION=$(echo "$QUERY_STRING" | sed -n 's/.*action=\([a-z]*\).*/\1/p')

sanitize() {
    # Strip quotes, newlines, backticks, and shell metacharacters
    printf '%s' "$1" | tr -d '"\r\n`$\\;'
}

urldecode() {
    printf '%b' "$(echo "$1" | sed 's/+/ /g; s/%\([0-9A-Fa-f][0-9A-Fa-f]\)/\\x\1/g')"
}

case "$ACTION" in
    status)
        STATUS_OUT=$($REPEATER_BIN status 2>/dev/null)
        UP_SSID=$(echo "$STATUS_OUT" | sed -n 's/^upstream_ssid=//p')
        UP_IP=$(echo "$STATUS_OUT" | sed -n 's/^upstream_ip=//p')
        UP_SIG=$(echo "$STATUS_OUT" | sed -n 's/^upstream_signal=//p')
        AP_SSID=$(echo "$STATUS_OUT" | sed -n 's/^ap_ssid=//p')
        CLIENTS=$(echo "$STATUS_OUT" | sed -n 's/^clients=//p')
        printf '{"ok":true,"upstream_ssid":"%s","upstream_ip":"%s","upstream_signal":"%s","ap_ssid":"%s","clients":%s}\n' \
            "$(sanitize "$UP_SSID")" "$(sanitize "$UP_IP")" "$(sanitize "$UP_SIG")" "$(sanitize "$AP_SSID")" "${CLIENTS:-0}"
        ;;
    scan)
        echo '{"ok":true,"networks":['
        FIRST=1
        $REPEATER_BIN scan | while IFS='	' read -r ssid sig bss; do
            [ "$FIRST" = "1" ] || printf ','
            FIRST=0
            printf '{"ssid":"%s","signal":"%s","bssid":"%s"}' "$(sanitize "$ssid")" "$(sanitize "$sig")" "$(sanitize "$bss")"
        done
        echo ']}'
        ;;
    apply)
        read -r POST_BODY
        UP_SSID=$(sanitize "$(urldecode "$(echo "$POST_BODY" | sed -n 's/.*up_ssid=\([^&]*\).*/\1/p')")")
        UP_PSK=$(sanitize "$(urldecode "$(echo "$POST_BODY" | sed -n 's/.*up_psk=\([^&]*\).*/\1/p')")")
        AP_SSID=$(sanitize "$(urldecode "$(echo "$POST_BODY" | sed -n 's/.*ap_ssid=\([^&]*\).*/\1/p')")")
        AP_PSK=$(sanitize "$(urldecode "$(echo "$POST_BODY" | sed -n 's/.*ap_psk=\([^&]*\).*/\1/p')")")

        if [ -z "$UP_SSID" ] || [ -z "$AP_SSID" ] || [ ${#AP_PSK} -lt 8 ]; then
            echo '{"ok":false,"error":"invalid_parameters"}'
            exit 0
        fi

        mkdir -p "$CONF_DIR"
        cat > "$CONF_FILE" <<EOF
REPEATER_ENABLED=1
UPSTREAM_IFACE=wlan0
AP_IFACE=wlan1
UPSTREAM_SSID="$UP_SSID"
UPSTREAM_PSK="$UP_PSK"
AP_SSID="$AP_SSID"
AP_PSK="$AP_PSK"
AP_CHANNEL=6
AP_IP="192.168.225.1"
AP_NETMASK="255.255.255.0"
DHCP_START="192.168.225.20"
DHCP_END="192.168.225.250"
EOF
        chmod 600 "$CONF_FILE"
        $REPEATER_BIN restart >/dev/null 2>&1 &
        echo '{"ok":true,"message":"applied"}'
        ;;
    reboot)
        echo '{"ok":true,"message":"rebooting"}'
        (sleep 1; reboot) >/dev/null 2>&1 &
        ;;
    *)
        echo '{"ok":false,"error":"unknown_action"}'
        ;;
esac
