import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:noisr/main.dart';

void main() {
  testWidgets('Shows the controls once audio is set up', (tester) async {
    // Stand in for the flutter_pcm platform side
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('flutter_pcm'),
      (call) async => switch (call.method) {
        'setup' => {'frequency': 48000, 'channels': 2},
        'getVolume' => 0.5,
        _ => null,
      },
    );

    await tester.pumpWidget(
      ChangeNotifierProvider(create: (_) => AppState(), child: const App()),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Setup fills the noise buffers off the fake async zone
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();

    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    expect(find.byType(Slider), findsNWidgets(2));
  });
}
