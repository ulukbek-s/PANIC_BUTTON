import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Large red SOS button. Requires 3-second hold; shows progress; optional vibration.
class SosButton extends StatefulWidget {
  final VoidCallback onActivated;

  const SosButton({super.key, required this.onActivated});

  @override
  State<SosButton> createState() => _SosButtonState();
}

class _SosButtonState extends State<SosButton> {
  static const _holdDuration = Duration(seconds: 2);
  static const _holdDurationMs = 2000;

  Timer? _progressTimer;
  Timer? _triggerTimer;
  bool _isHolding = false;
  double _progress = 0.0;
  DateTime? _holdStartTime;

  void _onTapDown(TapDownDetails _) {
    if (_isHolding) return;
    _holdStartTime = DateTime.now();
    setState(() {
      _isHolding = true;
      _progress = 0.0;
    });

    // Trigger exactly after 3 seconds (does not depend on tick count)
    _triggerTimer = Timer(_holdDuration, () {
      if (!mounted) return;
      _progressTimer?.cancel();
      _progressTimer = null;
      _triggerTimer = null;
      setState(() => _progress = 1.0);
      _triggerVibration();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onActivated();
      });
      setState(() => _isHolding = false);
    });

    // Progress: based on elapsed time so it fills reliably on slow emulators
    _progressTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!mounted || _holdStartTime == null) return;
      final elapsed = DateTime.now().difference(_holdStartTime!).inMilliseconds;
      final p = (elapsed / _holdDurationMs).clamp(0.0, 1.0);
      if (p >= 1.0) _progressTimer?.cancel();
      setState(() => _progress = p);
    });
  }

  void _cancelHold() {
    _progressTimer?.cancel();
    _progressTimer = null;
    _triggerTimer?.cancel();
    _triggerTimer = null;
    _holdStartTime = null;
    setState(() {
      _isHolding = false;
      _progress = 0.0;
    });
  }

  void _onTapUp(TapUpDetails _) {
    if (!_isHolding) return;
    _cancelHold();
  }

  void _onTapCancel() {
    _cancelHold();
  }

  /// Strong haptic on success: double pulse so the user clearly feels the trigger.
  void _triggerVibration() {
    HapticFeedback.mediumImpact();
    Future.delayed(const Duration(milliseconds: 80), () {
      HapticFeedback.heavyImpact();
    });
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    _triggerTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final progressColor = isLight ? Colors.red.shade800 : Colors.white;
    final trackColor = isLight ? Colors.red.withValues(alpha: 0.2) : Colors.red.withValues(alpha: 0.25);
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: SizedBox(
        width: 160,
        height: 160,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (_isHolding && _progress > 0)
              SizedBox(
                width: 168,
                height: 168,
                child: CircularProgressIndicator(
                  value: _progress,
                  strokeWidth: 5,
                  backgroundColor: trackColor,
                  valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                ),
              ),
            Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _isHolding ? Colors.red.shade700 : Colors.red,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 12,
                    spreadRadius: 1,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: const Text(
                'SOS',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
