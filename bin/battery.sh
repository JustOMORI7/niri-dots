#!/usr/bin/env bash
set -euo pipefail

BELOW=20
TEST_MODE=0
INTERVAL=30
APP_NAME="Battery Alert"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --below)
            if [[ $# -lt 2 || ! "$2" =~ ^[0-9]+$ ]]; then
                echo "usage: $0 [--below 0-100] [--test]" >&2
                exit 1
            fi
            BELOW="$2"
            shift 2
            ;;
        --test)
            TEST_MODE=1
            shift
            ;;
        -h|--help)
            echo "usage: $0 [--below 0-100] [--test]"
            exit 0
            ;;
        *)
            echo "unknown parameter: $1" >&2
            exit 1
            ;;
    esac
done

send_alert() {
    local level="$1"
    local msg="$2"
    notify-send \
        -a "$APP_NAME" \
        -u critical \
        -i battery-caution \
        -h "string:x-canonical-private-synchronous:bat-noti" \
        "Battery Alert (${level}%)" \
        "$msg"
}

if [[ "$TEST_MODE" -eq 1 ]]; then
    sleep 5
    send_alert "TEST" "This is a test notification (threshold: <= ${BELOW}%)."
    exit 0
fi

# Find battery directory (ThinkPad is usually BAT0)
BAT_DIR=""
for d in /sys/class/power_supply/BAT*; do
    if [[ -d "$d" ]]; then
        BAT_DIR="$d"
        break
    fi
done

if [[ -z "$BAT_DIR" ]]; then
    echo "error: no battery found under /sys/class/power_supply/." >&2
    exit 1
fi

notified=0

while true; do
    cap="$(<"${BAT_DIR}/capacity")"
    status="$(<"${BAT_DIR}/status")"

    if [[ "$status" == "Discharging" && "$cap" -le "$BELOW" ]]; then
        if [[ "$notified" -eq 0 ]]; then
            send_alert "$cap" "Battery is at or below ${BELOW}%! Plug in your charger."
            notified=1
        fi
    elif [[ "$cap" -gt "$BELOW" || "$status" == "Charging" || "$status" == "Full" ]]; then
        notified=0
    fi

    sleep "$INTERVAL"
done
