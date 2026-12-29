#!/usr/bin/env bash
set -euo pipefail

# Builds device-xiaomi-pipa_<ver>_all.deb with udev rules, ALSA UCM2, WirePlumber,
# HexagonRPCD, sensor bridge, power profiles, and sysctl configs from PKGBUILDs-pipa.

OUT_DIR="${OUT_DIR:-out}"
WORK_DIR="${WORK_DIR:-work/device-xiaomi-pipa}"
PKGBUILDS_REPO="${PKGBUILDS_REPO:-https://github.com/elytraVIII/PKGBUILDs-pipa.git}"
PKGVER="${DEVICE_PKGVER:-3-31}"
PKG_ROOT="$WORK_DIR/pkg"

rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR" "$OUT_DIR" "$PKG_ROOT/DEBIAN"

git clone --depth 1 "$PKGBUILDS_REPO" "$WORK_DIR/pkgbuilds"
DMETA="$WORK_DIR/pkgbuilds/device-xiaomi-pipa"

install_if() {
  local src="$1" dst="$2" mode="${3:-0644}"
  if [[ -f "$DMETA/$src" ]]; then
    install -Dm"$mode" "$DMETA/$src" "$PKG_ROOT/$dst"
  fi
}

install_if "81-libssc-xiaomi-pipa.rules" "lib/udev/rules.d/81-libssc-xiaomi-pipa.rules"
install_if "60-pipa-sensor-claims.rules" "lib/udev/rules.d/60-pipa-sensor-claims.rules"
install_if "xiaomi-pipa.conf" "usr/share/alsa/ucm2/Qualcomm/sm8250/Xiaomi/pipa/xiaomi-pipa.conf"
install_if "hifi.conf" "usr/share/alsa/ucm2/Qualcomm/sm8250/Xiaomi/pipa/hifi.conf"
install_if "wireplumber.conf" "etc/wireplumber/wireplumber.conf.d/51-pipa.conf"
install_if "99-pipa-panic.conf" "etc/sysctl.d/99-pipa-panic.conf"
install_if "pipa-audio.json" "etc/pipa/pipa-audio.json"
install_if "pipa-sensor-bridge" "usr/bin/pipa-sensor-bridge" 0755
install_if "pipa-sensor-restart" "usr/bin/pipa-sensor-restart" 0755
install_if "pipa-sensors-suspend.service" "lib/systemd/system/pipa-sensors-suspend.service"
install_if "pipa-sensors-resume.service" "lib/systemd/system/pipa-sensors-resume.service"
install_if "system-iio-sensor-proxy.service.d-hexagonrpcd.conf" "etc/systemd/system/iio-sensor-proxy.service.d/hexagonrpcd.conf"
install_if "hexagonrpcd.confd" "etc/default/hexagonrpcd-sdsp"
install_if "hexagonrpcd.confd" "etc/default/hexagonrpcd-adsp-rootpd"
install_if "hexagonrpcd.confd" "etc/default/hexagonrpcd-adsp-sensorpd"
install_if "pipa-wifi-performance.sh" "usr/lib/pipa/pipa-wifi-performance.sh" 0755
install_if "pipa-wifi-balanced.sh" "usr/lib/pipa/pipa-wifi-balanced.sh" 0755
install_if "pipa-wifi-powersave.sh" "usr/lib/pipa/pipa-wifi-powersave.sh" 0755

cat > "$PKG_ROOT/DEBIAN/control" <<EOF
Package: device-xiaomi-pipa
Version: ${PKGVER}
Section: admin
Priority: optional
Architecture: all
Maintainer: elytraVIII <elytraviii@gmail.com>
Description: Xiaomi Pad 6 (pipa) hardware configs (ALSA UCM2, udev, sensors, sysctl)
 Repackaged strictly from device-specific files in PKGBUILDs-pipa.
EOF

DEB="$OUT_DIR/device-xiaomi-pipa_${PKGVER}_all.deb"
dpkg-deb --build --root-owner-group "$PKG_ROOT" "$DEB"
ls -lh "$DEB"
