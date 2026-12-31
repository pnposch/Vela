#!/usr/bin/env bash
# Install locally or start the simulator.
set -euo pipefail
cd "$(dirname "$0")/../.."
pkg=de.pnposch.vela.lokal
: "${ANDROID_HOME:?Set ANDROID_HOME first}"
export PATH="$ANDROID_HOME/platform-tools:$ANDROID_HOME/build-tools/36.0.0:$PATH"
mode=${1:-status}
case "$mode" in
    status|install|dhu) ;;
    *) echo "Use status, install or dhu." >&2; exit 2 ;;
esac
serial=$(adb get-serialno)
[[ -n $serial && $serial != unknown ]] || exit 1
export ANDROID_SERIAL="$serial"
profile=$(adb shell am get-current-user | tr -d '\r')
[[ $profile =~ ^[0-9]+$ ]]
installed() {
    adb shell pm list packages --user "$profile" "$1" | tr -d '\r' | grep -Fx "package:$1" >/dev/null
}
case "$mode" in
    status)
        adb shell getprop ro.product.model
        for app in app.vela "$pkg" com.google.android.projection.gearhead com.aspiro.tidal; do
            if installed "$app"; then echo "$app installed"; else echo "$app absent"; fi
        done
        ;;
    install)
        cd build/vela-local
        sha256sum -c SHA256SUMS
        apk=vela-lokal.apk
        apksigner verify "$apk"
        metadata=$(aapt2 dump badging "$apk")
        grep -F "package: name='$pkg'" <<< "$metadata"
        if ! installed "$pkg"; then
            adb install -R --user "$profile" "$apk"
        else
            echo "Already installed. Keeping the current version."
        fi
        adb shell am start -W --user "$profile" -n "$pkg/app.vela.MainActivity"
        sleep 4
        adb shell pidof "$pkg"
        adb shell cmd package query-services --brief --user "$profile" \
            -a androidx.car.app.CarAppService -c androidx.car.app.category.NAVIGATION \
            -p "$pkg" | grep -F "$pkg/app.vela.car.VelaCarAppService"
        ;;
    dhu)
        installed "$pkg" || { echo "Install Vela Lokal first." >&2; exit 1; }
        cd "$ANDROID_HOME/extras/google/auto"
        port=$(adb forward tcp:0 tcp:5277)
        [[ $port =~ ^[0-9]+$ ]]
        trap 'adb forward --remove "tcp:$port" || true' EXIT
        ./desktop-head-unit --adb="localhost:$port" -c config/default_720p.ini
        ;;
esac
