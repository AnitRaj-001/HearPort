import 'package:flutter/services.dart';

enum MicInputSource {
  phone,
  earbud;

  String get channelValue => switch (this) {
    MicInputSource.phone => 'phone',
    MicInputSource.earbud => 'earbud',
  };

  String get label => switch (this) {
    MicInputSource.phone => 'Phone mic',
    MicInputSource.earbud => 'Earbud mic',
  };

  static MicInputSource fromChannel(Object? value) {
    return value == 'earbud' ? MicInputSource.earbud : MicInputSource.phone;
  }
}

class AudioRouteState {
  const AudioRouteState({
    required this.isRunning,
    required this.inputSource,
    required this.actualInput,
    required this.outputRoute,
    required this.bluetoothOutputEnabled,
    required this.bluetoothOutputAvailable,
    required this.earbudMicAvailable,
    required this.echoCancellationEnabled,
    required this.monitorVolume,
  });

  factory AudioRouteState.initial() {
    return const AudioRouteState(
      isRunning: false,
      inputSource: MicInputSource.phone,
      actualInput: 'Phone mic',
      outputRoute: 'Bluetooth',
      bluetoothOutputEnabled: true,
      bluetoothOutputAvailable: false,
      earbudMicAvailable: false,
      echoCancellationEnabled: true,
      monitorVolume: 0.72,
    );
  }

  factory AudioRouteState.fromMap(Map<Object?, Object?> map) {
    return AudioRouteState(
      isRunning: map['isRunning'] == true,
      inputSource: MicInputSource.fromChannel(map['inputSource']),
      actualInput: (map['actualInput'] as String?) ?? 'Phone mic',
      outputRoute: (map['outputRoute'] as String?) ?? 'Bluetooth',
      bluetoothOutputEnabled: map['bluetoothOutputEnabled'] != false,
      bluetoothOutputAvailable: map['bluetoothOutputAvailable'] == true,
      earbudMicAvailable: map['earbudMicAvailable'] == true,
      echoCancellationEnabled: map['echoCancellationEnabled'] != false,
      monitorVolume: ((map['monitorVolume'] as num?) ?? 0.72).toDouble().clamp(
        0,
        1,
      ),
    );
  }

  final bool isRunning;
  final MicInputSource inputSource;
  final String actualInput;
  final String outputRoute;
  final bool bluetoothOutputEnabled;
  final bool bluetoothOutputAvailable;
  final bool earbudMicAvailable;
  final bool echoCancellationEnabled;
  final double monitorVolume;
}

class AudioService {
  static const MethodChannel _channel = MethodChannel('hearport/audio');

  static Future<AudioRouteState> start() {
    return _invokeForState('startAudioLoop');
  }

  static Future<AudioRouteState> stop() {
    return _invokeForState('stopAudioLoop');
  }

  static Future<AudioRouteState> getState() {
    return _invokeForState('getAudioState');
  }

  static Future<AudioRouteState> setInputSource(MicInputSource source) {
    return _invokeForState('setInputSource', {'source': source.channelValue});
  }

  static Future<AudioRouteState> setBluetoothOutput(bool enabled) {
    return _invokeForState('setBluetoothOutput', {'enabled': enabled});
  }

  static Future<AudioRouteState> setEchoCancellation(bool enabled) {
    return _invokeForState('setEchoCancellation', {'enabled': enabled});
  }

  static Future<AudioRouteState> setMonitorVolume(double volume) {
    return _invokeForState('setMonitorVolume', {'volume': volume});
  }

  static Future<AudioRouteState> _invokeForState(
    String method, [
    Map<String, Object?>? arguments,
  ]) async {
    final response = await _channel.invokeMethod<Object?>(method, arguments);
    if (response is Map) {
      return AudioRouteState.fromMap(response);
    }
    return AudioRouteState.initial();
  }
}
