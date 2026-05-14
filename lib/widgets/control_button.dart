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
        label: Text(
          isRunning ? 'Stop audio transmission' : 'Start audio transmission',
        ),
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
