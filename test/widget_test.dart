import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hearport/app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const audioChannel = MethodChannel('hearport/audio');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(audioChannel, (methodCall) async {
          final isRunning = methodCall.method == 'startAudioLoop';
          return {
            'isRunning': isRunning,
            'inputSource': 'phone',
            'actualInput': 'Phone mic',
            'outputRoute': 'Bluetooth',
            'bluetoothOutputEnabled': true,
            'bluetoothOutputAvailable': true,
            'earbudMicAvailable': true,
            'echoCancellationEnabled': true,
            'monitorVolume': 0.72,
          };
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(audioChannel, null);
  });

  testWidgets('renders the Hearport MVP dashboard', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const HearportApp());

    expect(find.text('Hearport'), findsOneWidget);
    expect(find.text('Ready to monitor'), findsOneWidget);
    expect(find.text('Audio loop'), findsOneWidget);
    expect(find.text('Bluetooth output'), findsOneWidget);
    expect(find.text('Echo cancellation'), findsOneWidget);
  });

  testWidgets('starts the audio loop from the primary control', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const HearportApp());

    await tester.tap(find.text('Start audio loop'));
    await tester.pump();

    expect(find.text('Live audio loop'), findsOneWidget);
    expect(find.text('Stop audio loop'), findsOneWidget);
  });
}
