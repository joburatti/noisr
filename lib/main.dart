import 'dart:typed_data';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_pcm/flutter_pcm.dart';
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
  AudioFormat? audioFormat;
  double volume = 1;
  bool _playing = false;

  AppState() {
    FlutterPcm.setup(_sampleCallback, volumeCallback: setVolume).then((
      result,
    ) async {
      audioFormat = result;
      volume = await FlutterPcm.getVolume();
      notifyListeners();
    });
  }

  bool initialized() {
    return audioFormat != null;
  }

  Uint8List _sampleCallback(int maxSamples) {
    // Assume 2 channels and float32 format
    final r = Random();
    final samples = List<double>.generate(
      2 * maxSamples,
      (i) => r.nextDouble(),
    );
    return Float32List.fromList(samples).buffer.asUint8List();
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
