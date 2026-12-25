#!/usr/bin/env bash
# Packages the Linux release build as a single-file Flatpak, in
# build/linux/flatpak/.
#
# Run `flutter build linux --release` first. There is no flatpak-builder
# manifest, since nothing is compiled here: the package is the release build
# and the GNOME runtime, which has GTK 3 and PulseAudio's library. Needs
# flatpak, and librsvg2-common for its check of the icon.
set -euo pipefail
cd "$(dirname "$0")/../.."
source packaging/linux/stage.sh

# GNOME runtimes are supported for about a year: https://release.gnome.org/calendar/
runtime_version=51

arch=$(flatpak --default-arch)
out=build/linux/flatpak
app=$out/app
rm -rf "$out"
mkdir -p "$app/files"
stage "$app/files"

# What `flatpak build-init` does, which would need the SDK to be installed
cat > "$app/metadata" <<EOF
[Application]
name=$app_id
runtime=org.gnome.Platform/$arch/$runtime_version
sdk=org.gnome.Sdk/$arch/$runtime_version
EOF

# Access to the display, the GPU and the audio server. Flatpak itself allows
# the media controls, whose D-Bus name starts with the app ID.
flatpak build-finish "$app" \
  --command=noisr \
  --share=ipc \
  --socket=wayland \
  --socket=fallback-x11 \
  --device=dri \
  --socket=pulseaudio

file=$out/noisr_${version}_$arch.flatpak
flatpak build-export "$out/repo" "$app" stable
# With the runtime's repository, so that installing the file can download it
flatpak build-bundle "$out/repo" "$file" "$app_id" stable \
  --runtime-repo=https://dl.flathub.org/repo/flathub.flatpakrepo
echo "Built $file"
