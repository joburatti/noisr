# noisr

A new Flutter project.

## Install on Linux

Download a package from the
[latest release](https://github.com/joburatti/noisr/releases/latest). Neither
package updates itself: to update, install the one from a newer release.

### Flatpak, for any distribution

[Set up Flatpak](https://flatpak.org/setup/) if your distribution doesn't come
with it, and install the `.flatpak` file:

```sh
flatpak install --user ./noisr_*.flatpak
```

The first time, this also downloads the GNOME runtime from Flathub, which is
several hundred MB. Then start noisr from the app menu (you may have to log
out and in first), or with `flatpak run io.github.joburatti.noisr`. To
uninstall it, run `flatpak uninstall io.github.joburatti.noisr`.

### Debian 13, Ubuntu 24.04 and later

Install the `.deb` file:

```sh
sudo apt install ./noisr_*.deb
```

Then start noisr from the app menu or with `noisr`. To uninstall it, run
`sudo apt remove noisr`.

### Building the packages

This puts them in `build/linux/deb/` and `build/linux/flatpak/`:

```sh
flutter build linux --release
packaging/linux/build-deb.sh
packaging/linux/build-flatpak.sh
```

## Releasing

Set the version in `pubspec.yaml`, and once that is on main, push a tag for it
without the build number: `v1.2.3` for `1.2.3+4`. The release workflow then
runs CI and publishes the packages as a GitHub release.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
