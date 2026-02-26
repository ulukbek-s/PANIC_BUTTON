import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/storage_service.dart';

/// Safety timer: "I will reach home in X minutes". If not cancelled, triggers SOS when time is up.
/// When app is in background, a local notification is shown at the end so the user is reached without backend.
class TimerScreen extends StatefulWidget {
  final StorageService storage;
  final NotificationService notificationService;
  final String locale;
  final Future<void> Function({bool fromTimerExpiry}) onTriggerSos;

  const TimerScreen({
    super.key,
    required this.storage,
    required this.notificationService,
    required this.locale,
    required this.onTriggerSos,
  });

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> with WidgetsBindingObserver {
  Timer? _timer;
  int? _endTimeMillis;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkStoredTimer();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkStoredTimer();
  }

  Future<void> _checkStoredTimer() async {
    if (!widget.storage.timerActive) return;
    final end = widget.storage.timerEndTimeMillis;
    if (end == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now >= end) {
      await widget.storage.setTimer(null, false);
      await widget.notificationService.cancelSafetyTimerNotification();
      if (mounted) {
        Navigator.of(context).pop();
        await widget.onTriggerSos(fromTimerExpiry: true);
      }
      return;
    }
    if (mounted) setState(() {
      _endTimeMillis = end;
      _started = true;
      _startTicker();
    });
  }

  void _startTicker() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (!mounted) return;
      final now = DateTime.now().millisecondsSinceEpoch;
      if (now >= _endTimeMillis!) {
        _timer?.cancel();
        await widget.storage.setTimer(null, false);
        await widget.notificationService.cancelSafetyTimerNotification();
        if (mounted) {
          Navigator.of(context).pop();
          await widget.onTriggerSos(fromTimerExpiry: true);
        }
        return;
      }
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  void _start(int minutes) async {
    final end = DateTime.now().add(Duration(minutes: minutes)).millisecondsSinceEpoch;
    await widget.storage.setTimer(end, true);
    await widget.notificationService.scheduleSafetyTimerEnd(
      endTimeMillis: end,
      locale: widget.locale,
      soundEnabled: widget.storage.timerSoundOn,
    );
    if (mounted) setState(() {
      _endTimeMillis = end;
      _started = true;
      _startTicker();
    });
  }

  void _cancel() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).dialogBackgroundColor,
        title: Text(AppStrings.t(widget.locale, AppStrings.keyCancelTimerConfirm)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(AppStrings.t(widget.locale, AppStrings.keyCancel))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(AppStrings.t(widget.locale, AppStrings.keyYesCancel))),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    _timer?.cancel();
    await widget.storage.setTimer(null, false);
    await widget.notificationService.cancelSafetyTimerNotification();
    if (mounted) setState(() {
      _endTimeMillis = null;
      _started = false;
    });
  }

  void _showCustomMinutesDialog() {
    final controller = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(AppStrings.t(widget.locale, AppStrings.keyCustomMinutes)),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: InputDecoration(
              labelText: AppStrings.t(widget.locale, AppStrings.keyEnterMinutes),
              hintText: '15',
            ),
            onSubmitted: (v) {
              final m = int.tryParse(v.trim());
              if (m != null && m >= 1 && m <= 999) {
                Navigator.pop(ctx);
                _start(m);
              }
            },
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(AppStrings.t(widget.locale, AppStrings.keyCancel))),
            FilledButton(
              onPressed: () {
                final m = int.tryParse(controller.text.trim());
                if (m != null && m >= 1 && m <= 999) {
                  Navigator.pop(ctx);
                  _start(m);
                }
              },
              child: Text(AppStrings.t(widget.locale, AppStrings.keyOpen)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    if (!_started) {
      return Scaffold(
        appBar: AppBar(title: Text(AppStrings.t(widget.locale, AppStrings.keySafetyTimer))),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(AppStrings.t(widget.locale, AppStrings.keyDuration), style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ...[5, 10, 15, 20, 30].map((m) {
                    return ActionChip(
                      label: Text('$m ${AppStrings.t(widget.locale, AppStrings.keyMinutes)}'),
                      onPressed: () => _start(m),
                    );
                  }),
                  ActionChip(
                    label: Text(AppStrings.t(widget.locale, AppStrings.keyCustomMinutes)),
                    onPressed: _showCustomMinutesDialog,
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }
    final remaining = (_endTimeMillis! - DateTime.now().millisecondsSinceEpoch) ~/ 1000;
    final secs = remaining % 60;
    final mins = remaining ~/ 60;
    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.t(widget.locale, AppStrings.keySafetyTimer))),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Card(
              color: colorScheme.primary,
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
                child: Text(
                  '$mins:${secs.toString().padLeft(2, '0')}',
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                    color: colorScheme.onPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: _cancel,
              child: Text(AppStrings.t(widget.locale, AppStrings.keyCancel)),
            ),
          ],
        ),
      ),
    );
  }
}
