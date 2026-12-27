import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_service_platform_interface/audio_service_platform_interface.dart'
    show AudioHandlerCallbacks, AudioServicePlatform, ConfigureRequest;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher_platform_interface/link.dart' show LinkDelegate;
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import 'package:noisr/about.dart';
import 'package:noisr/main.dart';
import 'package:noisr/noise_handler.dart';

const pcmChannel = MethodChannel('flutter_pcm');

// Stands in for the flutter_pcm platform side, and returns the calls it gets
List<MethodCall> mockPcm(WidgetTester tester, {bool failSetPlaying = false}) {
  final calls = <MethodCall>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(pcmChannel, (
    call,
  ) async {
    calls.add(call);
    return switch (call.method) {
      'setup' => {'frequency': 48000, 'channels': 2},
      'getVolume' => 0.5,
      'setPlaying' when failSetPlaying => throw PlatformException(
        code: 'failed',
      ),
      _ => null,
    };
  });
  return calls;
}

List<bool> setPlayingCalls(List<MethodCall> calls) => [
  for (final call in calls)
    if (call.method == 'setPlaying') call.arguments as bool,
];

// Starts the app, and returns its handler and the calls flutter_pcm gets
Future<(NoiseHandler, List<MethodCall>)> startApp(
  WidgetTester tester, {
  bool failSetPlaying = false,
}) async {
  final calls = mockPcm(tester, failSetPlaying: failSetPlaying);
  final player = NoiseHandler();

  await tester.pumpWidget(
    ChangeNotifierProvider(create: (_) => AppState(player), child: const App()),
  );
  expect(find.byType(CircularProgressIndicator), findsOneWidget);

  // Setup fills the noise buffers off the fake async zone
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pump();
  return (player, calls);
}

// flutter_pcm reporting that the system paused, resumed or interrupted
// playback
Future<void> systemCalls(
  WidgetTester tester,
  String method, [
  Object? arguments,
]) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    pcmChannel.name,
    pcmChannel.codec.encodeMethodCall(MethodCall(method, arguments)),
    (_) {},
  );
  await tester.pump();
}

Future<void> tapPlayButton(WidgetTester tester) async {
  await tester.tap(find.byType(FloatingActionButton));
  await tester.pump();
}

// Media controls that can't be reached, as on Linux without a D-Bus session
class UnreachableControls extends AudioServicePlatform {
  @override
  void setHandlerCallbacks(AudioHandlerCallbacks callbacks) {}

  @override
  Future<void> configure(ConfigureRequest request) =>
      throw StateError('No media controls');
}

// Stands in for the browser, and keeps the addresses it gets
class FakeLauncher extends UrlLauncherPlatform with MockPlatformInterfaceMixin {
  FakeLauncher({this.works = true});

  final bool works;
  final urls = <String>[];

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    urls.add(url);
    return works;
  }
}

// Opens the privacy policy from the home page
Future<void> openPrivacyPolicy(
  WidgetTester tester,
  FakeLauncher launcher,
) async {
  final platform = UrlLauncherPlatform.instance;
  UrlLauncherPlatform.instance = launcher;
  addTearDown(() => UrlLauncherPlatform.instance = platform);

  await startApp(tester);
  await tester.tap(find.byTooltip('About noisr'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Privacy policy'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Shows the controls once audio is set up', (tester) async {
    await startApp(tester);

    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    expect(find.byType(Slider), findsNWidgets(2));
  });

  testWidgets('Plays and pauses', (tester) async {
    final (player, calls) = await startApp(tester);

    await tapPlayButton(tester);
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
    expect(
      player.playbackState.value.processingState,
      AudioProcessingState.ready,
    );

    await tapPlayButton(tester);
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    final paused = player.playbackState.value;
    expect(paused.processingState, AudioProcessingState.ready);
    expect(paused.controls, [MediaControl.play, MediaControl.stop]);

    expect(setPlayingCalls(calls), [true, false]);
  });

  testWidgets('Follows the system pausing and resuming', (tester) async {
    final (player, calls) = await startApp(tester);
    await tapPlayButton(tester);

    await systemCalls(tester, 'onPlayingChanged', false);
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    final paused = player.playbackState.value;
    expect(paused.processingState, AudioProcessingState.ready);
    expect(paused.controls, [MediaControl.play, MediaControl.stop]);

    await systemCalls(tester, 'onPlayingChanged', true);
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);

    // flutter_pcm resumed by itself
    expect(setPlayingCalls(calls), [true]);
  });

  testWidgets('Shows a failed request as not playing', (tester) async {
    final (player, _) = await startApp(tester, failSetPlaying: true);

    await expectLater(player.play(), throwsA(isA<PlatformException>()));
    await tester.pump();
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    expect(player.playing, isFalse);
  });

  testWidgets('Sets up audio without the screen', (tester) async {
    // As when a headset button starts the app: no widget is built
    final calls = mockPcm(tester);
    final player = NoiseHandler();
    await tester.runAsync(() => player.format);

    await player.play();
    expect(calls.map((call) => call.method), [
      'setup',
      'getVolume',
      'setPlaying',
    ]);
  });

  testWidgets('Follows the media controls', (tester) async {
    final (player, calls) = await startApp(tester);

    // As audio_service calls them for the notification, the lock screen and
    // headset buttons
    await player.click();
    await tester.pump();
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);

    await player.stop();
    await tester.pump();
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    expect(
      player.playbackState.value.processingState,
      AudioProcessingState.idle,
    );

    expect(setPlayingCalls(calls), [true, false]);
  });

  testWidgets('Plays without the media controls', (tester) async {
    final calls = mockPcm(tester);
    // audio_service opens an artwork cache, which isn't needed here
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) => Completer<Object?>().future,
    );
    final platform = AudioServicePlatform.instance;
    AudioServicePlatform.instance = UnreachableControls();
    addTearDown(() => AudioServicePlatform.instance = platform);

    final player = await NoiseHandler.start();
    expect(tester.takeException(), isStateError);

    await tester.runAsync(() => player.format);
    await player.play();
    expect(setPlayingCalls(calls), [true]);
  });

  testWidgets('Opens the privacy policy', (tester) async {
    final launcher = FakeLauncher();
    await openPrivacyPolicy(tester, launcher);

    expect(launcher.urls, [privacyPolicy.toString()]);
    expect(find.textContaining(privacyPolicy.toString()), findsNothing);
  });

  testWidgets('Shows the address of the privacy policy without a browser', (
    tester,
  ) async {
    await openPrivacyPolicy(tester, FakeLauncher(works: false));

    expect(find.textContaining(privacyPolicy.toString()), findsOneWidget);
  });
}
