# Components

Framework: Flutter
Component library: Material 3 with custom widgets
Styling: Dart `ThemeData`, local constants, custom reusable widgets

## `lib/widgets/control_button.dart`

Primary start/stop action for the audio loop.

```dart
import 'package:flutter/material.dart';
import 'package:hearport/constants/app_constants.dart';

class ControlButton extends StatelessWidget {
  const ControlButton({
    required this.isRunning,
    required this.onPressed,
    super.key,
  });

  final bool isRunning;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final backgroundColor = isRunning ? AppColors.danger : AppColors.active;
    final foregroundColor = Colors.white;

    return SizedBox(
      width: double.infinity,
      height: 58,
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(isRunning ? Icons.stop_rounded : Icons.play_arrow_rounded),
        label: Text(isRunning ? 'Stop audio loop' : 'Start audio loop'),
        style: FilledButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: foregroundColor,
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}
```

## `lib/widgets/status_card.dart`

Reusable status card for audio loop, routing, service, and echo-control state.

```dart
See source file for the complete latest implementation.
```
