#!/usr/bin/env bash
set -euo pipefail

# Builds mesa-pipa_<ver>_arm64.deb tuned for Xiaomi Pad 6 (SM8250 / Adreno 650 / Cortex-A77)
# using exact patches and meson options from PKGBUILDs-pipa.

OUT_DIR="$(realpath -m "${OUT_DIR:-out}")"
WORK_DIR="$(realpath -m "${WORK_DIR:-work/mesa-pipa}")"
PKGBUILDS_REPO="${PKGBUILDS_REPO:-https://github.com/elytraVIII/PKGBUILDs-pipa.git}"
MESA_VER="${MESA_VER:-26.3.3}"
PKGREL="${MESA_PKGREL:-1}"
PKG_ROOT="$WORK_DIR/pkg"

rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR" "$OUT_DIR" "$PKG_ROOT/DEBIAN"

echo "==> Cloning PKGBUILDs-pipa for mesa-pipa patches"
git clone --depth 1 "$PKGBUILDS_REPO" "$WORK_DIR/pkgbuilds"
MMETA="$WORK_DIR/pkgbuilds/mesa"

echo "==> Downloading Mesa ${MESA_VER}"
curl -fL -o "$WORK_DIR/mesa-${MESA_VER}.tar.xz" \
  "https://archive.mesa3d.org/mesa-${MESA_VER}.tar.xz"
tar -xJf "$WORK_DIR/mesa-${MESA_VER}.tar.xz" -C "$WORK_DIR"

SRC="$WORK_DIR/mesa-${MESA_VER}"
cd "$SRC"
for p in "$MMETA"/*.patch; do
  [[ -f "$p" ]] && patch -p1 < "$p"
done
echo "${MESA_VER}-pipa${PKGREL}" > VERSION

export CFLAGS="${CFLAGS:-} -march=armv8.2-a+crypto+crc -mtune=cortex-a77 -mno-outline-atomics"
export CXXFLAGS="${CXXFLAGS:-} -march=armv8.2-a+crypto+crc -mtune=cortex-a77 -mno-outline-atomics"

# Debian Trixie's wayland-scanner 1.23.1 rejects newer DTD attributes (e.g. frozen="...")
# in Mesa's bundled wayland-protocols subproject when invoked with --strict.
# Fetch the subproject BEFORE patching because only the .wrap file exists beforehand.
meson subprojects download wayland-protocols || true
if [[ -d subprojects ]]; then
  echo "==> Patching bundled wayland-protocols for wayland-scanner 1.23 DTD compatibility"
  find subprojects -path '*wayland-protocols*/meson.build' -print -exec sed -i "s/'--strict', //g; s/'--strict'//g; s/\"--strict\", //g; s/\"--strict\"//g" {} +
  find subprojects -path '*wayland-protocols*/*.xml' -exec sed -i 's/ frozen="[^"]*"//g' {} +
fi

meson setup build . --prefix=/usr --buildtype=plain \
  -Db_ndebug=true \
  -Dplatforms=x11,wayland \
  -Dglx=dri \
  -Degl=enabled \
  -Dgbm=enabled \
  -Dglvnd=enabled \
  -Dopengl=true \
  -Dgles1=disabled \
  -Dgles2=enabled \
  -Dgallium-drivers=freedreno,zink,softpipe \
  -Dvulkan-drivers=freedreno \
  -Dfreedreno-kmds=msm \
  -Dvulkan-layers= \
  -Dllvm=disabled \
  -Ddraw-use-llvm=false \
  -Dgallium-rusticl=false \
  -Dgallium-va=disabled \
  -Dgallium-extra-hud=false \
  -Dshader-cache=enabled \
  -Dandroid-libbacktrace=disabled \
  -Dlibunwind=disabled \
  -Dlmsensors=disabled \
  -Dvalgrind=disabled \
  -Dmicrosoft-clc=disabled \
  -Dbuild-tests=false

meson compile -C build
meson install -C build --destdir "$PKG_ROOT" --no-rebuild

cat > "$PKG_ROOT/DEBIAN/control" <<EOF
Package: mesa-pipa
Version: ${MESA_VER}-${PKGREL}
Section: libs
Priority: optional
Architecture: arm64
Provides: mesa-vulkan-drivers
Conflicts: mesa-vulkan-drivers
Replaces: mesa-vulkan-drivers
Maintainer: elytraVIII <elytraviii@gmail.com>
Description: SoC-tuned Mesa (Freedreno GL + Turnip Vulkan) for Xiaomi Pad 6 (SM8250)
 Built with Cortex-A77 tuning and patches from PKGBUILDs-pipa.
EOF

DEB="$OUT_DIR/mesa-pipa_${MESA_VER}-${PKGREL}_arm64.deb"
dpkg-deb --build --root-owner-group "$PKG_ROOT" "$DEB"
ls -lh "$DEB"
