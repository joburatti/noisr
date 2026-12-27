import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_debouncer/flutter_debouncer.dart';
import 'package:flutter_pcm/flutter_pcm.dart';
import 'package:noisr/about.dart';
import 'package:noisr/noise_handler.dart';
import 'package:provider/provider.dart';

Future<void> main() async {
  final player = await NoiseHandler.start();
  runApp(ChangeNotifierProvider(create: (_) => AppState(player), child: App()));
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return MaterialApp(
      title: 'noisr',
      theme: ThemeData.dark(),
      home:
          state.initialized()
              ? const HomePage()
              : const Center(child: CircularProgressIndicator()),
    );
  }
}

class AppState extends ChangeNotifier {
  AudioFormat? audioFormat;
  late double beta = _player.beta;

  final NoiseHandler _player;
  late final StreamSubscription<bool> _playingSubscription;

  final Throttler _throttler = Throttler();

  AppState(this._player) {
    _playingSubscription = _player.playbackState
        .map((state) => state.playing)
        .distinct()
        .listen((_) => notifyListeners());
    _player.volume.addListener(notifyListeners);
    _player.format.then((format) {
      audioFormat = format;
      notifyListeners();
    });
  }

  bool initialized() {
    return audioFormat != null;
  }

  bool get playing => _player.playing;

  void togglePlaying() => playing ? _player.pause() : _player.play();

  double get volume => _player.volume.value;

  void setVolume(double volume) => _player.setVolume(volume);

  @override
  void dispose() {
    _playingSubscription.cancel();
    _player.volume.removeListener(notifyListeners);
    super.dispose();
  }

  void setBeta(double b) {
    _throttler.throttle(
      duration: Duration(milliseconds: 50),
      onThrottle: () => _player.beta = b,
    );
    beta = b;
    notifyListeners();
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});
  /*
  final List<EqualizerBand> _bands = initBands();

  void _onBandUpdated(int index, double newValue) {
    setState(() {
      _bands[index].value = newValue;
    });
  }

  static List<EqualizerBand> initBands() {
    return [
      60,
      150,
      400,
      1_000,
      2_500,
      6_500,
      16_000,
    ].map((f) => EqualizerBand(f, 1.0)).toList();
  }
*/
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline_rounded),
            tooltip: 'About noisr',
            onPressed: () => showAbout(context),
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            FloatingActionButton(
              shape: CircleBorder(),
              onPressed: state.togglePlaying,
              child: Icon(
                state.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              ),
            ),
            Row(
              children: [
                SizedBox(width: 55, child: Text("Volume:")),
                Expanded(
                  child: Slider(
                    value: state.volume,
                    onChanged: state.setVolume,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                SizedBox(width: 55, child: Text("Noise color:")),
                Expanded(
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: Slider(
                      value: state.beta,
                      onChanged: state.setBeta,
                      min: 0,
                      max: 3,
                    ),
                  ),
                ),
              ],
            ),
            /*            Row(
              children: [
                SizedBox(width: 55, child: Text("EQ:")),
                Expanded(
                  child: Equalizer(
                    bands: _bands,
                    onBandUpdated: _onBandUpdated,
                  ),
                ),
              ],
            ),*/
          ],
        ),
      ),
    );
  }
}
