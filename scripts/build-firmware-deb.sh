#!/usr/bin/env bash
set -euo pipefail

# Builds firmware-xiaomi-pipa_<ver>_all.deb from pipa-mainline/xiaomi-pipa-firmware
# (exact commit pinned in maakiopus/PKGBUILDs-pipa).

OUT_DIR="${OUT_DIR:-out}"
WORK_DIR="${WORK_DIR:-work/firmware}"
COMMIT="${FW_COMMIT:-842d35beffeda8c6d1b0e611b335543bf0e6b41e}"
PKGVER="${FW_PKGVER:-20241230-1}"
PKG_ROOT="$WORK_DIR/pkg"

rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR" "$OUT_DIR" "$PKG_ROOT/DEBIAN"

echo "==> Downloading xiaomi-pipa-firmware ($COMMIT)"
curl -fL -o "$WORK_DIR/fw.tar.gz" \
  "https://github.com/pipa-mainline/xiaomi-pipa-firmware/archive/${COMMIT}.tar.gz"
tar -xzf "$WORK_DIR/fw.tar.gz" -C "$WORK_DIR"
SRC="$WORK_DIR/xiaomi-pipa-firmware-${COMMIT}/lib/firmware"

mkdir -p "$PKG_ROOT/lib/firmware/qcom/sm8250/xiaomi/pipa"
mkdir -p "$PKG_ROOT/lib/firmware/awinic"

# Install pipa-specific signed firmware blobs
for pat in a650_zap.mbn adsp* cdsp* slpi* venus* hexagon*; do
  shopt -s nullglob
  for f in "$SRC/sm8250/xiaomi/pipa/"$pat; do
    cp -a "$f" "$PKG_ROOT/lib/firmware/qcom/sm8250/xiaomi/pipa/"
  done
  shopt -u nullglob
done

# Copy remaining top-level pipa firmware subdirectories if present (novatek, nuvolta, awinic)
for d in awinic novatek nuvolta; do
  if [[ -d "$SRC/$d" ]]; then
    mkdir -p "$PKG_ROOT/lib/firmware/$d"
    cp -a "$SRC/$d/." "$PKG_ROOT/lib/firmware/$d/"
  fi
done
# Also ensure aw88230_2113_pipa.bin lands cleanly
[[ -f "$SRC/awinic/aw88230_2113_pipa.bin" ]] && cp -a "$SRC/awinic/aw88230_2113_pipa.bin" "$PKG_ROOT/lib/firmware/awinic/"

cat > "$PKG_ROOT/DEBIAN/control" <<EOF
Package: firmware-xiaomi-pipa
Version: ${PKGVER}
Section: non-free-firmware/kernel
Priority: optional
Architecture: all
Maintainer: elytraVIII <elytraviii@gmail.com>
Description: Signed firmware files for Xiaomi Pad 6 (pipa / SM8250)
 Built from pipa-mainline/xiaomi-pipa-firmware (${COMMIT}).
EOF

DEB="$OUT_DIR/firmware-xiaomi-pipa_${PKGVER}_all.deb"
dpkg-deb --build --root-owner-group "$PKG_ROOT" "$DEB"
ls -lh "$DEB"
