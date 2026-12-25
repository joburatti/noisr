# Installs the Linux release build into a folder, for the package scripts:
#
#   source packaging/linux/stage.sh
#   stage <prefix>
#
# <prefix> is what becomes /usr in a .deb and /app in a Flatpak. Run it from
# the root of the repository, after `flutter build linux --release`.

app_id=io.github.joburatti.noisr
# Only the characters of a version, since pubspec.yaml has CRLF line endings
version=$(sed -n 's/^version: *\([0-9A-Za-z.+-]*\).*/\1/p' pubspec.yaml)

stage() {
  local prefix=$1 flutter_arch bundle lib plugin script
  case $(uname -m) in
    x86_64) flutter_arch=x64 ;;
    aarch64) flutter_arch=arm64 ;;
    *) echo "Flutter doesn't support Linux on $(uname -m)" >&2; return 1 ;;
  esac

  bundle=build/linux/$flutter_arch/release/bundle
  if [[ ! -x $bundle/noisr ]]; then
    echo "No build in $bundle: run 'flutter build linux --release' first" >&2
    return 1
  fi

  # The app finds its data and libraries next to the executable, also when it
  # is started through the symlink
  mkdir -p "$prefix/bin" "$prefix/lib"
  cp -r "$bundle" "$prefix/lib/noisr"
  ln -s ../lib/noisr/noisr "$prefix/bin/noisr"
  lib=$prefix/lib/noisr/lib

  # Comes with path_provider_android, isn't used on Linux, and needs a JVM
  rm -f "$lib/libdartjni.so"

  # Flutter leaves plugins looking for libraries in the source folder
  script=$(mktemp)
  for plugin in "$lib"/*_plugin.so; do
    echo "file(RPATH_SET FILE \"$PWD/$plugin\" NEW_RPATH \"\\\$ORIGIN\")"
  done > "$script"
  cmake -P "$script"
  rm "$script"

  install -Dm644 "packaging/linux/$app_id.desktop" \
    "$prefix/share/applications/$app_id.desktop"
  install -Dm644 "packaging/linux/$app_id.svg" \
    "$prefix/share/icons/hicolor/scalable/apps/$app_id.svg"

  # The licenses that Flutter collects from all packages, and from a LICENSE
  # file in this repository if there is one
  mkdir -p "$prefix/share/doc/noisr"
  gzip -dc < "$lib/../data/flutter_assets/NOTICES.Z" \
    > "$prefix/share/doc/noisr/copyright"

  chmod -R u=rwX,go=rX "$prefix"
  find "$lib" -type f -exec chmod 644 {} +
}
