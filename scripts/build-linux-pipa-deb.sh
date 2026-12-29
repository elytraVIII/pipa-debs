#!/usr/bin/env bash
set -euo pipefail

# Builds linux-pipa_<ver>_arm64.deb using the exact upstream Linux 7.4 tarball,
# maakiopus/linux-pipa-patches series, and config from PKGBUILDs-pipa.

OUT_DIR="$(realpath -m "${OUT_DIR:-out}")"
WORK_DIR="$(realpath -m "${WORK_DIR:-work/linux-pipa}")"
PKGBUILDS_REPO="${PKGBUILDS_REPO:-https://github.com/elytraVIII/PKGBUILDs-pipa.git}"
KVER_SHORT="${KVER_SHORT:-7.4}"
PKGVER="${KERNEL_PKGVER:-7.4.0}"
PKGREL="${KERNEL_PKGREL:-8}"
PATCH_TAG="${PATCH_TAG:-v7.4-pipa6}"
PKG_ROOT="$WORK_DIR/pkg"

rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR" "$OUT_DIR" "$PKG_ROOT/DEBIAN"

echo "==> Cloning PKGBUILDs-pipa for kernel config, cmdline, and patch metadata"
git clone --depth 1 "$PKGBUILDS_REPO" "$WORK_DIR/pkgbuilds"
KMETA="$WORK_DIR/pkgbuilds/linux-pipa"

echo "==> Downloading Linux ${KVER_SHORT} and linux-pipa-patches ${PATCH_TAG}"
curl -fL -o "$WORK_DIR/linux-${KVER_SHORT}.tar.xz" \
  "https://mirrors.edge.kernel.org/pub/linux/kernel/v7.x/linux-${KVER_SHORT}.tar.xz"
curl -fL -o "$WORK_DIR/patches.tar.gz" \
  "https://github.com/maakiopus/linux-pipa-patches/releases/download/${PATCH_TAG}/linux-pipa-patches-${PATCH_TAG}.tar.gz"

tar -xJf "$WORK_DIR/linux-${KVER_SHORT}.tar.xz" -C "$WORK_DIR"
tar -xzf "$WORK_DIR/patches.tar.gz" -C "$WORK_DIR"

SRC="$WORK_DIR/linux-${KVER_SHORT}"
cd "$SRC"

echo "-${PKGREL}" > localversion.10-pkgrel
echo "-pipa" > localversion.20-pkgname
apply_script="$(find "$WORK_DIR" -maxdepth 3 -name apply.sh -type f | head -n1)"
[[ -n "$apply_script" ]] || { echo "ERROR: apply.sh not found in extracted patch archive" >&2; exit 1; }
sh "$apply_script" "$SRC"
cp -f "$KMETA/config-qcom-sm8250-pipa.aarch64" .config
make ARCH=arm64 olddefconfig
make ARCH=arm64 prepare
KERNVER="$(make -s ARCH=arm64 kernelrelease)"
echo "==> Building kernel release: ${KERNVER}"

make ARCH=arm64 -j"$(nproc)" Image Image.gz modules
make ARCH=arm64 DTC_FLAGS="-@" dtbs

mkdir -p "$PKG_ROOT/boot/dtbs" "$PKG_ROOT/lib/modules"
install -Dm644 arch/arm64/boot/Image "$PKG_ROOT/boot/Image-${KERNVER}"
install -Dm644 arch/arm64/boot/Image.gz "$PKG_ROOT/boot/Image.gz-${KERNVER}"
install -Dm644 "$KMETA/cmdline.txt" "$PKG_ROOT/boot/pipa-cmdline.txt"
make ARCH=arm64 INSTALL_DTBS_PATH="$PKG_ROOT/boot/dtbs" dtbs_install
make ARCH=arm64 INSTALL_MOD_PATH="$PKG_ROOT" INSTALL_MOD_STRIP=1 modules_install

cat > "$PKG_ROOT/DEBIAN/control" <<EOF
Package: linux-pipa
Version: ${PKGVER}-${PKGREL}
Section: kernel
Priority: optional
Architecture: arm64
Depends: firmware-xiaomi-pipa
Maintainer: elytraVIII <elytraviii@gmail.com>
Description: Linux ${KERNVER} kernel, modules, and DTBs for Xiaomi Pad 6 (pipa)
 Built from kernel.org Linux ${KVER_SHORT} + maakiopus/linux-pipa-patches ${PATCH_TAG}.
EOF

cat > "$PKG_ROOT/DEBIAN/postinst" <<EOF
#!/bin/sh
set -e
depmod -a ${KERNVER} || true
EOF
chmod 0755 "$PKG_ROOT/DEBIAN/postinst"

DEB="$OUT_DIR/linux-pipa_${PKGVER}-${PKGREL}_arm64.deb"
dpkg-deb --build --root-owner-group "$PKG_ROOT" "$DEB"
ls -lh "$DEB"
