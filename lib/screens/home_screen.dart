import 'package:flutter/material.dart';
import 'package:hearport/constants/app_constants.dart';
import 'package:hearport/services/audio_service.dart';
import 'package:hearport/services/permission_service.dart';
import 'package:hearport/services/video_service.dart';
import 'package:hearport/widgets/control_button.dart';
import 'package:hearport/widgets/status_card.dart';
import 'package:camera/camera.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  AudioRouteState audioState = AudioRouteState.initial();
  final VideoService _videoService = VideoService();
  bool isBusy = false;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _prepareAudio();
    _videoService.initialize().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _videoService.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Keep recording in background is handled by Foreground Service on Android.
    // On iOS, we might need to handle session pauses here if not using background modes.
  }

  Future<void> _prepareAudio() async {
    await PermissionService.requestPermissions();
    await _runAudioAction(AudioService.getState, showError: false);
  }

  Future<void> _runAudioAction(
    Future<AudioRouteState> Function() action, {
    bool showError = true,
  }) async {
    if (isBusy) return;

    setState(() => isBusy = true);

    try {
      final nextState = await action();
      if (!mounted) return;
      setState(() => audioState = nextState);
    } catch (error) {
      if (!mounted || !showError) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Audio control failed: $error')));
    } finally {
      if (mounted) {
        setState(() => isBusy = false);
      }
    }
  }

  Future<void> startListening() {
    return _runAudioAction(AudioService.start);
  }

  Future<void> stopListening() {
    return _runAudioAction(AudioService.stop);
  }

  Future<void> _setInputSource(MicInputSource source) {
    if (source == MicInputSource.earbud && !audioState.earbudMicAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Connect earbuds with a microphone first.'),
        ),
      );
      return Future.value();
    }

    return _runAudioAction(() => AudioService.setInputSource(source));
  }

  @override
  Widget build(BuildContext context) {
    final isRunning = audioState.isRunning;
    final isRecording = _videoService.isRecording;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hearport'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
            child: _LivePill(
              isRunning: _currentIndex == 0 ? isRunning : isRecording,
              isBusy: isBusy,
              label: _currentIndex == 0 ? null : (isRecording ? 'Recording' : 'Standby'),
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _buildAudioTab(),
          _buildVideoTab(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.line, width: 1)),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) => setState(() => _currentIndex = index),
          backgroundColor: AppColors.panel,
          indicatorColor: AppColors.active.withValues(alpha: 0.2),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.graphic_eq_rounded),
              selectedIcon: Icon(Icons.graphic_eq_rounded, color: AppColors.activeDark),
              label: 'Monitor',
            ),
            NavigationDestination(
              icon: Icon(Icons.videocam_rounded),
              selectedIcon: Icon(Icons.videocam_rounded, color: AppColors.activeDark),
              label: 'Record',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAudioTab() {
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 720;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 920),
                child: isWide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 5, child: _buildPrimaryPanel()),
                          const SizedBox(width: AppSpacing.lg),
                          Expanded(flex: 4, child: _buildSettingsPanel()),
                        ],
                      )
                    : Column(
                        children: [
                          _buildPrimaryPanel(),
                          const SizedBox(height: AppSpacing.lg),
                          _buildSettingsPanel(),
                        ],
                      ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildVideoTab() {
    final isInitialized = _videoService.isInitialized;
    final isRecording = _videoService.isRecording;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.ink,
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: isInitialized
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          CameraPreview(_videoService.controller!),
                          if (isRecording)
                            Positioned(
                              top: 20,
                              right: 20,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.red.withValues(alpha: 0.8),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.circle, color: Colors.white, size: 10),
                                    const SizedBox(width: 6),
                                    const Text(
                                      'REC',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      )
                    : const Center(
                        child: CircularProgressIndicator(color: AppColors.active),
                      ),
              ),
            ),
            const SizedBox(height: 30),
            GestureDetector(
              onTap: isBusy ? null : () async {
                setState(() => isBusy = true);
                try {
                  if (isRecording) {
                    await _videoService.stopAndSave();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Video saved to Gallery')),
                      );
                    }
                  } else {
                    await _videoService.startRecording();
                  }
                } finally {
                  if (mounted) setState(() => isBusy = false);
                }
              },
              child: Container(
                height: 84,
                width: 84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.line, width: 4),
                  color: AppColors.panel,
                ),
                padding: const EdgeInsets.all(6),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isRecording ? Colors.red : AppColors.active,
                  ),
                  child: Center(
                    child: Icon(
                      isRecording ? Icons.stop_rounded : Icons.videocam_rounded,
                      color: Colors.white,
                      size: 38,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              isRecording ? 'Stop Recording' : 'Start Recording',
              style: const TextStyle(
                color: AppColors.mutedInk,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildPrimaryPanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _HeroPanel(
          audioState: audioState,
          onLevelChanged: (value) {
            setState(() {
              audioState = AudioRouteState(
                isRunning: audioState.isRunning,
                inputSource: audioState.inputSource,
                actualInput: audioState.actualInput,
                outputRoute: audioState.outputRoute,
                bluetoothOutputEnabled: audioState.bluetoothOutputEnabled,
                bluetoothOutputAvailable: audioState.bluetoothOutputAvailable,
                earbudMicAvailable: audioState.earbudMicAvailable,
                echoCancellationEnabled: audioState.echoCancellationEnabled,
                monitorVolume: value,
              );
            });
            AudioService.setMonitorVolume(value).then((nextState) {
              if (mounted) setState(() => audioState = nextState);
            });
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        ControlButton(
          isRunning: audioState.isRunning,
          onPressed: isBusy
              ? () {}
              : audioState.isRunning
              ? stopListening
              : startListening,
        ),
      ],
    );
  }

  Widget _buildSettingsPanel() {
    final cards = [
      StatusCard(
        title: 'Audio loop',
        value: audioState.isRunning ? 'Running' : 'Ready',
        icon: Icons.graphic_eq_rounded,
        color: audioState.isRunning ? AppColors.active : AppColors.blue,
        isActive: audioState.isRunning,
      ),
      StatusCard(
        title: 'Input mic',
        value: audioState.actualInput,
        icon: audioState.inputSource == MicInputSource.phone
            ? Icons.phone_android_rounded
            : Icons.headset_mic_rounded,
        color: AppColors.violet,
        isActive: audioState.isRunning,
      ),
      StatusCard(
        title: 'Output',
        value: audioState.outputRoute,
        icon: audioState.outputRoute == 'Bluetooth'
            ? Icons.bluetooth_audio_rounded
            : Icons.speaker_rounded,
        color: AppColors.warning,
        isActive: audioState.outputRoute == 'Bluetooth',
      ),
      StatusCard(
        title: 'Echo control',
        value: audioState.echoCancellationEnabled ? 'AEC on' : 'AEC off',
        icon: Icons.hearing_rounded,
        color: AppColors.activeDark,
        isActive: audioState.echoCancellationEnabled,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Signal chain',
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: AppSpacing.md,
          mainAxisSpacing: AppSpacing.md,
          childAspectRatio: 1.08,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: cards,
        ),
        const SizedBox(height: AppSpacing.lg),
        _MicSourceSelector(
          selected: audioState.inputSource,
          earbudAvailable: audioState.earbudMicAvailable,
          onSelected: _setInputSource,
        ),
        const SizedBox(height: AppSpacing.sm),
        _SwitchTile(
          title: 'Bluetooth output',
          subtitle: audioState.bluetoothOutputEnabled
              ? (audioState.bluetoothOutputAvailable
                    ? 'Transmit sound to earbuds'
                    : 'No Bluetooth audio device detected')
              : 'Listen through phone speaker',
          icon: Icons.bluetooth_connected_rounded,
          value: !audioState.bluetoothOutputEnabled,
          onChanged: isBusy
              ? null
              : (value) {
                  _runAudioAction(
                    () => AudioService.setBluetoothOutput(!value),
                  );
                },
        ),
        const SizedBox(height: AppSpacing.sm),
        _SwitchTile(
          title: 'Echo cancellation',
          subtitle: audioState.echoCancellationEnabled
              ? 'Suppress loopback feedback'
              : 'Raw microphone monitoring',
          icon: Icons.noise_control_off_rounded,
          value: audioState.echoCancellationEnabled,
          onChanged: isBusy
              ? null
              : (value) {
                  _runAudioAction(
                    () => AudioService.setEchoCancellation(value),
                  );
                },
        ),
      ],
    );
  }
}

class _HeroPanel extends StatelessWidget {
  const _HeroPanel({required this.audioState, required this.onLevelChanged});

  final AudioRouteState audioState;
  final ValueChanged<double> onLevelChanged;

  @override
  Widget build(BuildContext context) {
    final isRunning = audioState.isRunning;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.18),
            blurRadius: 28,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _MicOrb(isRunning: isRunning),
                const Spacer(),
                Icon(
                  audioState.outputRoute == 'Bluetooth'
                      ? Icons.bluetooth_audio_rounded
                      : Icons.speaker_rounded,
                  color: Colors.white,
                  size: 26,
                ),
              ],
            ),
            const SizedBox(height: 28),
            Text(
              isRunning ? 'Live audio loop' : 'Ready to monitor',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 34,
                fontWeight: FontWeight.w900,
                height: 1.05,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              isRunning
                  ? '${audioState.actualInput} is transmitting to ${audioState.outputRoute}.'
                  : 'Choose phone mic or earbud mic, then start instant monitoring.',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.72),
                fontSize: 15,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              height: 74,
              width: double.infinity,
              child: CustomPaint(
                painter: _WaveformPainter(
                  isRunning: isRunning,
                  color: AppColors.active,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                const Icon(Icons.volume_up_rounded, color: Colors.white),
                Expanded(
                  child: Slider(
                    value: audioState.monitorVolume,
                    onChanged: onLevelChanged,
                    activeColor: AppColors.active,
                    inactiveColor: Colors.white.withValues(alpha: 0.16),
                  ),
                ),
                Text(
                  '${(audioState.monitorVolume * 100).round()}%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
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

class _MicSourceSelector extends StatelessWidget {
  const _MicSourceSelector({
    required this.selected,
    required this.earbudAvailable,
    required this.onSelected,
  });

  final MicInputSource selected;
  final bool earbudAvailable;
  final ValueChanged<MicInputSource> onSelected;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Microphone source',
              style: TextStyle(
                color: AppColors.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SegmentedButton<MicInputSource>(
              segments: [
                const ButtonSegment(
                  value: MicInputSource.phone,
                  icon: Icon(Icons.phone_android_rounded),
                  label: Text('Phone'),
                ),
                ButtonSegment(
                  value: MicInputSource.earbud,
                  enabled: earbudAvailable,
                  icon: const Icon(Icons.headset_mic_rounded),
                  label: const Text('Earbud'),
                ),
              ],
              selected: {selected},
              onSelectionChanged: (selection) => onSelected(selection.first),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              earbudAvailable
                  ? 'Use the device mic or the connected earbud mic.'
                  : 'Earbud mic appears when a Bluetooth headset is connected.',
              style: const TextStyle(
                color: AppColors.mutedInk,
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MicOrb extends StatelessWidget {
  const _MicOrb({required this.isRunning});

  final bool isRunning;

  @override
  Widget build(BuildContext context) {
    final color = isRunning ? AppColors.active : Colors.white;

    return Container(
      width: 82,
      height: 82,
      decoration: BoxDecoration(
        color: color.withValues(alpha: isRunning ? 0.18 : 0.10),
        shape: BoxShape.circle,
        border: Border.all(color: color.withValues(alpha: 0.32)),
      ),
      child: Icon(
        isRunning ? Icons.mic_rounded : Icons.mic_none_rounded,
        color: color,
        size: 38,
      ),
    );
  }
}

class _LivePill extends StatelessWidget {
  const _LivePill({
    required this.isRunning,
    required this.isBusy,
    this.label,
  });

  final bool isRunning;
  final bool isBusy;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final text = label ?? (isBusy ? 'Syncing' : (isRunning ? 'Live' : 'Idle'));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isRunning
            ? AppColors.active.withValues(alpha: 0.14)
            : AppColors.panel,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isRunning
              ? AppColors.active.withValues(alpha: 0.35)
              : AppColors.line,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.circle,
            size: 9,
            color: isRunning ? AppColors.active : AppColors.mutedInk,
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              color: isRunning ? AppColors.activeDark : AppColors.mutedInk,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: SwitchListTile(
        value: value,
        onChanged: onChanged,
        secondary: Icon(
          icon,
          color: value ? AppColors.active : AppColors.mutedInk,
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: AppColors.ink,
            fontWeight: FontWeight.w800,
          ),
        ),
        subtitle: Text(subtitle),
        activeThumbColor: AppColors.active,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  const _WaveformPainter({required this.isRunning, required this.color});

  final bool isRunning;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 5;

    const bars = 28;
    final step = size.width / bars;
    for (var index = 0; index < bars; index++) {
      final pulse = isRunning
          ? (0.22 + ((index * 37) % 11) / 13).clamp(0.22, 0.95)
          : (0.18 + (index.isEven ? 0.08 : 0.02));
      final height = size.height * pulse;
      final x = step * index + step / 2;
      final y1 = (size.height - height) / 2;
      final y2 = y1 + height;
      paint.color = color.withValues(alpha: isRunning ? 0.95 : 0.34);
      canvas.drawLine(Offset(x, y1), Offset(x, y2), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) {
    return oldDelegate.isRunning != isRunning || oldDelegate.color != color;
  }
}
