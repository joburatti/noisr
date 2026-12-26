# noisr

A new Flutter project.

## Install on Android

On an Android phone or tablet, download the `.apk` file from the
[latest release](https://github.com/joburatti/noisr/releases/latest) and open
it. Android asks you to allow installs from your browser the first time. It
doesn't update itself: to update, install the one from a newer release.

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

## Building the packages

For Linux, this puts them in `build/linux/deb/` and `build/linux/flatpak/`:

```sh
flutter build linux --release
packaging/linux/build-deb.sh
packaging/linux/build-flatpak.sh
```

For Android, this puts an APK and an app bundle in `build/android/`:

```sh
flutter build apk --release
flutter build appbundle --release
packaging/android/package.sh
```

## Releasing

Set the version in `pubspec.yaml`, and once that is on main, push a tag for it
without the build number: `v1.2.3` for `1.2.3+4`. The release workflow then
runs CI and publishes the packages as a GitHub release.

Always raise the build number too. Android goes by it to tell which version is
newer, and Google Play refuses one it already has.

The app bundle for Google Play isn't in the release: it is the
`google-play-bundle` artifact of the workflow run.

### The Android signing key

Android only installs an update that is signed with the same key as the
installed app. **Keep a backup of the key and its password**: they can't be
recovered. Create the key once, outside the repository:

```sh
keytool -genkeypair -keystore ~/noisr.jks -storetype PKCS12 -alias noisr \
  -keyalg RSA -keysize 4096 -validity 10000 -dname "CN=noisr"
```

Then give it to CI, which signs releases and builds of main with it. The second
command asks for the password:

```sh
base64 -w0 ~/noisr.jks | gh secret set ANDROID_KEYSTORE
gh secret set ANDROID_KEYSTORE_PASSWORD
```

To sign local release builds with it as well, create `android/key.properties`,
which Git ignores. Without that file they are signed with your debug key.

```properties
storeFile=/home/you/noisr.jks
storePassword=the password
keyAlias=noisr
```

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
