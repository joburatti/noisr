import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_debouncer/flutter_debouncer.dart';
import 'package:flutter_pcm/flutter_pcm.dart';
import 'package:noisr/generator.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(ChangeNotifierProvider(create: (_) => AppState(), child: App()));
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
  Generator? _generator;

  AudioFormat? audioFormat;
  double volume = 1;
  double beta = 2;
  bool _playing = false;

  final Throttler _throttler = Throttler();

  AppState() {
    FlutterPcm.setup(_sampleCallback, volumeCallback: setVolume).then((
      result,
    ) async {
      audioFormat = result;
      if (audioFormat != null) {
        _generator = Generator(
          audioFormat!.frequency,
          audioFormat!.channels,
          beta,
        );
      }
      volume = await FlutterPcm.getVolume();
      notifyListeners();
    });
  }

  bool initialized() {
    return audioFormat != null;
  }

  Float32List _sampleCallback(int maxFrames) {
    if (_generator != null) {
      return _generator!.generate(maxFrames);
    } else {
      // Plays nothing; the plugin asks again after a short delay
      return Float32List(0);
    }
  }

  void togglePlaying() {
    _playing = !_playing;

    FlutterPcm.setPlaying(_playing);
    notifyListeners();
  }

  void setVolume(double volume) {
    this.volume = volume;
    FlutterPcm.setVolume(volume);
    notifyListeners();
  }

  void setBeta(double b) {
    _throttler.throttle(
      duration: Duration(milliseconds: 50),
      onThrottle: () {
        if (_generator != null) {
          _generator!.updateSpectrum(audioFormat!.frequency, b);
        }
      },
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
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            FloatingActionButton(
              shape: CircleBorder(),
              onPressed: state.togglePlaying,
              child: Icon(
                state._playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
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
