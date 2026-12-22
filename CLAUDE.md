# noisr

## Keep the app platform-agnostic

This app should be platform-agnostic as far as possible: its code is Dart
that runs the same on every platform. Platform-specific behaviour belongs in
a library, not in the app:

- Use an existing package when one does the job.
- Audio playback concerns (the audio device, and what has to happen while
  audio plays) belong in flutter_pcm, which is ours.
- Leave the runner folders (`android/`, `ios/`, `macos/`, `linux/`,
  `windows/`) as `flutter create` generates them. The exception is
  configuration that only the app can declare, such as `Info.plist` keys,
  manifest entries and entitlements that a package documents as required.

Before adding native code or `Platform.isX` branches to the app, look for a
package or a flutter_pcm feature that would cover it, and propose that
instead.
