import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_pcm/flutter_pcm.dart';
import 'package:noisr/generator.dart';

/// Plays and pauses the noise, and shows it to the system through
/// audio_service: the media notification and foreground service that keep
/// it playing in the background on Android, the Now Playing controls on iOS
/// and macOS, the media controls on Linux (audio_service_mpris) and Windows
/// (audio_service_win), and headset buttons and media keys.
///
/// It sets up flutter_pcm itself, since the system can start the app without
/// a screen to play (a headset button, a car), and then no widget is built.
///
/// While paused, Android's notification stays, but the service leaves the
/// foreground, so that the user can swipe the notification away. Stopping
/// removes it.
///
/// A pause by the system (a phone call, another app taking the audio,
/// unplugged headphones) is shown like any pause. On Android 12 and later,
/// flutter_pcm resuming by itself after an interruption, while the app is in
/// the background, then can't bring the service back to the foreground.
/// Telling a pause from an interruption that will end needs flutter_pcm to
/// report it.
class NoiseHandler extends BaseAudioHandler {
  NoiseHandler() {
    mediaItem.add(const MediaItem(id: 'noise', title: 'Noise'));
    format = _setUp();
  }

  static const config = AudioServiceConfig(
    // Also part of the player's D-Bus name on Linux, where Flatpak only allows
    // names that start with the app ID
    androidNotificationChannelId: 'io.github.joburatti.noisr.channel.playback',
    // Also the player's name in the media controls on Linux
    androidNotificationChannelName: 'noisr',
    androidNotificationIcon: 'drawable/ic_notification',
  );

  /// Creates the handler and connects it to the system's media controls.
  ///
  /// If that fails, as on Linux without a D-Bus session, the error is
  /// reported and the noise plays without them.
  static Future<NoiseHandler> start() async {
    try {
      return await AudioService.init(builder: NoiseHandler.new, config: config);
    } catch (exception, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: exception,
          stack: stack,
          library: 'noisr',
          context: ErrorDescription('while connecting to the media controls'),
        ),
      );
      return NoiseHandler();
    }
  }

  /// The audio format, once flutter_pcm is set up.
  late final Future<AudioFormat> format;

  /// The volume, which the system can change on Windows and Linux.
  final volume = ValueNotifier<double>(1);

  Generator? _generator;
  int _frequency = 0;
  double _beta = 2;

  /// The noise colour: the exponent of the 1/f^beta spectrum.
  double get beta => _beta;

  set beta(double beta) {
    _beta = beta;
    _generator?.updateSpectrum(_frequency, beta);
  }

  Future<AudioFormat> _setUp() async {
    final format = await FlutterPcm.setup(
      _nextSamples,
      volumeCallback: (volume) => this.volume.value = volume,
      playingCallback: onSystemPlayingChanged,
    );
    _frequency = format.frequency;
    _generator = Generator(format.frequency, format.channels, _beta);
    volume.value = await FlutterPcm.getVolume();
    return format;
  }

  Float32List _nextSamples(int maxFrames) {
    // Until the generator exists, plays nothing; flutter_pcm asks again
    // after a short delay
    return _generator?.generate(maxFrames) ?? Float32List(0);
  }

  void setVolume(double volume) {
    this.volume.value = volume;
    FlutterPcm.setVolume(volume);
  }

  bool get playing => playbackState.value.playing;

  @override
  Future<void> play() => _requestPlaying(true);

  @override
  Future<void> pause() => _requestPlaying(false);

  // Shows the request at once, and takes it back if flutter_pcm fails.
  // flutter_pcm reports a refusal through the playing callback instead.
  Future<void> _requestPlaying(bool playing) async {
    _setPlaying(playing);
    try {
      await FlutterPcm.setPlaying(playing);
    } catch (_) {
      _setPlaying(!playing);
      rethrow;
    }
  }

  @override
  Future<void> stop() async {
    playbackState.add(
      _state(playing: false, processingState: AudioProcessingState.idle),
    );
    await FlutterPcm.setPlaying(false);
  }

  /// For flutter_pcm's playing callback: the system paused or resumed
  /// playback on its own, or refused to play.
  void onSystemPlayingChanged(bool playing) {
    if (playing != this.playing) {
      _setPlaying(playing);
    }
  }

  void _setPlaying(bool playing) {
    playbackState.add(
      _state(playing: playing, processingState: AudioProcessingState.ready),
    );
  }

  static PlaybackState _state({
    required bool playing,
    required AudioProcessingState processingState,
  }) => PlaybackState(
    controls: playing
        ? [MediaControl.pause]
        : [MediaControl.play, MediaControl.stop],
    androidCompactActionIndices: const [0],
    processingState: processingState,
    playing: playing,
  );
}
