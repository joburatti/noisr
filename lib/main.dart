import 'package:flutter/material.dart';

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
              child: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
            ),
            Slider(value: _volume, onChanged: _setVolume)
          ],
        ),
      ),
    );
  }
}
