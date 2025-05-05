import 'package:flutter/material.dart';
import 'package:noisr/equalizer.dart';

void main() {
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'noisr',
      theme: ThemeData.dark(),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<HomePage> {
  bool _playing = false;
  double _volume = 1.0;
  final List<EqualizerBand> _bands = initBands();

  void _togglePlaying() {
    setState(() {
      _playing = !_playing;
    });
  }

  void _setVolume(double newVolume) {
    setState(() {
      _volume = newVolume;
    });
  }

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            FloatingActionButton(
              shape: CircleBorder(),
              onPressed: _togglePlaying,
              child: Icon(
                _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              ),
            ),
            Row(
              children: [
                SizedBox(width: 55, child: Text("Volume:")),
                Expanded(child: Slider(value: _volume, onChanged: _setVolume)),
              ],
            ),
            Row(
              children: [
                SizedBox(width: 55, child: Text("EQ:")),
                Expanded(
                  child: Equalizer(
                    bands: _bands,
                    onBandUpdated: _onBandUpdated,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
