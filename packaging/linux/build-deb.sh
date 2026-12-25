#!/usr/bin/env bash
# Packages the Linux release build as a .deb, in build/linux/deb/.
#
# Run `flutter build linux --release` first. The package needs at least the
# library versions of the system it is built on, so build it on the oldest
# distribution it should support; CI builds it on Ubuntu 24.04.
set -euo pipefail
cd "$(dirname "$0")/../.."
source packaging/linux/stage.sh

arch=$(dpkg --print-architecture)
out=build/linux/deb
root=$out/root
rm -rf "$out"
mkdir -p "$out/debian" "$root/DEBIAN"
stage "$root/usr"

# dpkg-shlibdeps finds the packages of the linked libraries. It only runs
# next to a debian/control file.
printf 'Source: noisr\n\nPackage: noisr\nArchitecture: %s\n' "$arch" \
  > "$out/debian/control"
depends=$(cd "$out" && dpkg-shlibdeps -O --warnings=1 -lroot/usr/lib/noisr/lib \
  root/usr/lib/noisr/noisr root/usr/lib/noisr/lib/*.so |
  sed -n 's/^shlibs:Depends=//p')

# The OpenGL libraries are loaded at run time, so dpkg-shlibdeps can't see them
cat > "$root/DEBIAN/control" <<EOF
Package: noisr
Version: $version
Architecture: $arch
Maintainer: Johan Buratti <joburatti@users.noreply.github.com>
Installed-Size: $(du -sk --exclude=DEBIAN "$root" | cut -f1)
Depends: $depends, libegl1, libgl1, libgles2
Section: sound
Priority: optional
Homepage: https://github.com/joburatti/noisr
Description: Making premium quality noise
 Plays noise of any color, from white through pink to brown and beyond, with
 media controls on the desktop.
EOF

deb=$out/noisr_${version}_$arch.deb
dpkg-deb --build --root-owner-group "$root" "$deb"
echo "Built $deb"
