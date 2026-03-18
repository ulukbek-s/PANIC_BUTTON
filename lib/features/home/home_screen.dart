import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/services/api_service.dart';
import '../../core/services/launcher_service.dart';
import '../../core/services/location_service.dart' show LocationFailure, LocationFailureResult, LocationResult, LocationService, LocationSuccess;
import '../../core/services/notification_service.dart';
import '../../core/services/storage_service.dart';
import '../../models/contact_group.dart';
import '../../models/emergency_contact.dart';
import '../help/help_screen.dart';
import '../settings/settings_screen.dart';
import '../timer/timer_screen.dart';
import 'sos_button.dart';

class HomeScreen extends StatefulWidget {
  final StorageService storage;
  final NotificationService notificationService;
  final LocationService location;
  final LauncherService launcher;
  final String locale;
  final VoidCallback onSettingsChanged;
  final String? initialNotificationPayload;

  const HomeScreen({
    super.key,
    required this.storage,
    required this.notificationService,
    required this.location,
    required this.launcher,
    required this.locale,
    required this.onSettingsChanged,
    this.initialNotificationPayload,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  List<ContactGroup> _groups = [];
  List<EmergencyContact> _contacts = [];
  String _activeGroupId = StorageService.defaultGroupId;
  String _defaultMessage = 'I need help! My location:';
  bool _loading = true;
  Timer? _homeTimer;
  final ApiService _api = const ApiService(baseUrl: 'http://10.0.2.2:4000');

  List<EmergencyContact> get _contactsInActiveGroup {
    if (_activeGroupId == StorageService.defaultGroupId) return List.from(_contacts);
    return _contacts.where((c) => c.groupId == _activeGroupId).toList();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadData();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      widget.location.requestPermissionIfNeeded();
      await _checkExpiredTimerOrLaunchFromNotification();
      if (mounted) _ensureTimerTicker();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _homeTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _ensureTimerTicker();
  }

  void _ensureTimerTicker() {
    if (!widget.storage.timerActive) {
      _homeTimer?.cancel();
      _homeTimer = null;
      if (mounted) setState(() {});
      return;
    }
    final end = widget.storage.timerEndTimeMillis;
    if (end == null) {
      _homeTimer?.cancel();
      return;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now >= end) {
      _homeTimer?.cancel();
      _onTimerExpired();
      return;
    }
    _homeTimer?.cancel();
    _homeTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (!mounted) return;
      if (!widget.storage.timerActive || widget.storage.timerEndTimeMillis == null) {
        _homeTimer?.cancel();
        setState(() {});
        return;
      }
      final end2 = widget.storage.timerEndTimeMillis!;
      final now2 = DateTime.now().millisecondsSinceEpoch;
      if (now2 >= end2) {
        _homeTimer?.cancel();
        await _onTimerExpired();
        return;
      }
      setState(() {});
    });
    setState(() {});
  }

  Future<void> _onTimerExpired() async {
    await widget.storage.setTimer(null, false);
    if (mounted) await triggerSOS(fromTimerExpiry: true);
    await widget.notificationService.cancelSafetyTimerNotification();
  }

  /// If app was opened from safety timer notification or timer already expired, show confirm then SOS.
  Future<void> _checkExpiredTimerOrLaunchFromNotification() async {
    final openedFromTimer = widget.initialNotificationPayload == NotificationService.safetyTimerPayload;
    final end = widget.storage.timerEndTimeMillis;
    final active = widget.storage.timerActive;
    final expired = active && end != null && DateTime.now().millisecondsSinceEpoch >= end;
    if (openedFromTimer || expired) {
      await widget.storage.setTimer(null, false);
      if (mounted) await triggerSOS(fromTimerExpiry: true);
      await widget.notificationService.cancelSafetyTimerNotification();
    }
  }

  Future<void> _loadData() async {
    final groups = await widget.storage.loadGroups();
    final contacts = await widget.storage.loadContacts();
    final activeId = widget.storage.activeGroupId;
    final msg = widget.storage.defaultMessage;
    if (mounted) setState(() {
      _groups = groups;
      _contacts = contacts;
      _activeGroupId = activeId;
      _defaultMessage = msg;
      _loading = false;
    });
  }

  /// Shared SOS flow: get location, build message, then send to given contacts (or trigger from timer/journey).
  /// [fromTimerExpiry] shows confirm dialog first and uses longer location timeout (e.g. when app was in background).
  Future<void> triggerSOS({bool fromTimerExpiry = false}) async {
    final contactsToUse = _contactsInActiveGroup;
    if (contactsToUse.isEmpty) {
      _showErrorDialog(AppStrings.t(widget.locale, AppStrings.keyNoContacts));
      return;
    }
    final invalid = contactsToUse.where((c) => _getContactErrorForMethod(c) != null).toList();
    if (invalid.isNotEmpty) {
      _showErrorDialog('${invalid.first.name}: ${_getContactErrorForMethod(invalid.first)}');
      return;
    }

    if (fromTimerExpiry && mounted) {
      final send = await showDialog<bool>(
        context: context,
        useRootNavigator: true,
        builder: (ctx) => AlertDialog(
          backgroundColor: Theme.of(ctx).dialogBackgroundColor,
          title: Text(AppStrings.t(widget.locale, AppStrings.keyTimerEndedConfirmTitle)),
          content: Text(AppStrings.t(widget.locale, AppStrings.keyTimerEndedConfirmSend), style: TextStyle(color: Theme.of(ctx).colorScheme.onSurface)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(AppStrings.t(widget.locale, AppStrings.keyCancel))),
            FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.red), onPressed: () => Navigator.pop(ctx, true), child: Text(AppStrings.t(widget.locale, AppStrings.keySos))),
          ],
        ),
      );
      if (send != true || !mounted) return;
    }

    if (!mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      useRootNavigator: true,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).dialogBackgroundColor,
        content: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.red)),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                AppStrings.t(widget.locale, AppStrings.keyGettingLocation),
                style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                softWrap: true,
              ),
            ),
          ],
        ),
      ),
    );

    final timeoutSec = fromTimerExpiry ? 25 : 15;
    LocationResult result;
    try {
      result = await widget.location.getCurrentPosition().timeout(
        Duration(seconds: timeoutSec),
        onTimeout: () => LocationResult.failure(LocationFailure.timedOut),
      );
    } catch (_) {
      result = LocationResult.failure(LocationFailure.timedOut);
    }
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop();

    final position = switch (result) {
      LocationSuccess(:final position) => position,
      LocationFailureResult(:final reason) => null,
    };
    if (position == null) {
      _showLocationErrorDialog((result as LocationFailureResult).reason);
      return;
    }

    final mapsLink = LocationService.mapsLink(position.latitude, position.longitude);
    final body = '$_defaultMessage\n$mapsLink';

    // Fire-and-forget backend alert (push + Telegram), independent of local apps.
    try {
      await _api.sendEmergencyAlert(
        userId: widget.storage.userId,
        latitude: position.latitude,
        longitude: position.longitude,
        timestamp: DateTime.now(),
      );
    } catch (_) {
      // Ignore backend failures here; user can still use local SOS.
    }

    final confirm = await showDialog<bool>(
      context: context,
      useRootNavigator: true,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).dialogBackgroundColor,
        title: Text(AppStrings.t(widget.locale, AppStrings.keySos)),
        content: Text(AppStrings.t(widget.locale, AppStrings.keySendSosToN, '${contactsToUse.length}')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(AppStrings.t(widget.locale, AppStrings.keyCancel))),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.red), onPressed: () => Navigator.pop(context, true), child: Text(AppStrings.t(widget.locale, AppStrings.keyOpen))),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    await widget.storage.addSosEvent(DateTime.now().millisecondsSinceEpoch);

    for (int i = 0; i < contactsToUse.length; i++) {
      final c = contactsToUse[i];
      final err = await widget.launcher.openMessagingApp(
        method: c.preferredMethod,
        body: body,
        phoneNumber: c.phoneNumber,
        whatsappNumber: c.whatsappNumber,
        telegramUsername: c.telegramUsername,
        email: c.email,
      );
      if (err != null && mounted) {
        _showErrorDialog('${c.name}: $err');
      } else if (mounted) {
        final isLast = i == contactsToUse.length - 1;
        await showDialog<void>(
          context: context,
          useRootNavigator: true,
          builder: (ctx) => AlertDialog(
            backgroundColor: Theme.of(ctx).dialogBackgroundColor,
            title: Text(AppStrings.t(widget.locale, AppStrings.keySos)),
            content: Text(
              isLast
                  ? AppStrings.t(widget.locale, AppStrings.keySendThenDone, c.name)
                  : AppStrings.t(widget.locale, AppStrings.keySendThenContinue, c.name),
              style: TextStyle(color: Theme.of(ctx).colorScheme.onSurface),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(isLast ? AppStrings.t(widget.locale, AppStrings.keyDone) : AppStrings.t(widget.locale, AppStrings.keyContinue)),
              ),
            ],
          ),
        );
      }
    }

    if (!mounted) return;
    final sendAgainChoice = await showDialog<String>(
      context: context,
      useRootNavigator: true,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).dialogBackgroundColor,
        title: Text(AppStrings.t(widget.locale, AppStrings.keySendAgain)),
        content: Text(
          AppStrings.t(widget.locale, AppStrings.keySendAgainSame) + '\n\n' + AppStrings.t(widget.locale, AppStrings.keySendAgainOther),
          style: TextStyle(color: Theme.of(ctx).colorScheme.onSurface),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'done'),
            child: Text(AppStrings.t(widget.locale, AppStrings.keyDone)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'other'),
            child: Text(AppStrings.t(widget.locale, AppStrings.keySendAgainOther)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, 'same'),
            child: Text(AppStrings.t(widget.locale, AppStrings.keySendAgainSame)),
          ),
        ],
      ),
    );
    if (sendAgainChoice == 'same') {
      await triggerSOS(fromTimerExpiry: fromTimerExpiry);
      return;
    }
    if (sendAgainChoice == 'other' && mounted) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.t(widget.locale, AppStrings.keySendAgainOther))),
      );
      return;
    }
    // Done: start 30-second follow-up timer (ask/send again when it ends).
    final endMs = DateTime.now().add(const Duration(seconds: 30)).millisecondsSinceEpoch;
    await widget.storage.setTimer(endMs, true);
    await widget.notificationService.scheduleSafetyTimerEnd(
      endTimeMillis: endMs,
      locale: widget.locale,
      soundEnabled: widget.storage.timerSoundOn,
    );
    if (mounted) {
      setState(() {});
      _ensureTimerTicker();
    }
  }

  Future<void> _onSosActivated() async {
    try {
      await triggerSOS();
    } catch (e, stack) {
      if (mounted) _showErrorDialog('Something went wrong: $e');
      debugPrintStack(stackTrace: stack);
    }
  }

  String? _getContactErrorForMethod(EmergencyContact c) {
    switch (c.preferredMethod) {
      case CommunicationMethod.sms:
        if (c.phoneNumber == null || c.phoneNumber!.trim().isEmpty) return 'SMS number required.';
        break;
      case CommunicationMethod.whatsapp:
        if (c.whatsappNumber == null || c.whatsappNumber!.trim().isEmpty) return 'WhatsApp number required.';
        break;
      case CommunicationMethod.telegram:
        if (c.telegramUsername == null || c.telegramUsername!.trim().isEmpty) return 'Telegram required.';
        break;
      case CommunicationMethod.email:
        if (c.email == null || c.email!.trim().isEmpty) return 'Email required.';
        break;
    }
    return null;
  }

  void _showErrorDialog(String message) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).dialogBackgroundColor,
        title: Text(AppStrings.t(widget.locale, AppStrings.keySos), style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
        content: Text(message, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.8))),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(AppStrings.t(widget.locale, AppStrings.keyOk)))],
      ),
    );
  }

  void _showLocationErrorDialog(LocationFailure reason) {
    final (String message, bool useAppSettings) = switch (reason) {
      LocationFailure.serviceDisabled => ('Location is turned off. Turn on GPS in settings.', false),
      LocationFailure.permissionDenied => ('Location permission denied. Enable it to send your position.', true),
      LocationFailure.permissionDeniedForever => ('Location permission was permanently denied. Open app settings to allow access.', true),
      LocationFailure.timedOut => ('Could not get location in time. Enable GPS and try again.', false),
    };
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).dialogBackgroundColor,
        title: Text(AppStrings.t(widget.locale, AppStrings.keyLocationNeeded), style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
        content: Text(message, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.8))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(AppStrings.t(widget.locale, AppStrings.keyCancel))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(context);
              if (useAppSettings) widget.location.openAppSettings();
              else widget.location.openLocationSettings();
            },
            child: Text(AppStrings.t(widget.locale, AppStrings.keyOpenSettings)),
          ),
        ],
      ),
    );
  }

  String _groupName(String id) {
    final custom = _groups.where((g) => g.id == id).map((g) => g.name).firstOrNull;
    return AppStrings.groupName(widget.locale, id, custom);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: Colors.red))
            : Stack(
                children: [
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (widget.storage.timerActive && widget.storage.timerEndTimeMillis != null) ...[
                          _SafetyTimerBanner(
                            endTimeMillis: widget.storage.timerEndTimeMillis!,
                            locale: widget.locale,
                            onCancel: () async {
                              final confirm = await showDialog<bool>(
                                context: context,
                                useRootNavigator: true,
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
                              await widget.storage.setTimer(null, false);
                              await widget.notificationService.cancelSafetyTimerNotification();
                              _homeTimer?.cancel();
                              _homeTimer = null;
                              if (mounted) setState(() {});
                            },
                            onTap: () async {
                              await Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => TimerScreen(
                                    storage: widget.storage,
                                    notificationService: widget.notificationService,
                                    locale: widget.locale,
                                    onTriggerSos: triggerSOS,
                                  ),
                                ),
                              );
                              if (mounted) _ensureTimerTicker();
                            },
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (_groups.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: _groups.map((g) {
                                  final selected = _activeGroupId == g.id;
                                  final colorScheme = Theme.of(context).colorScheme;
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 4),
                                    child: FilterChip(
                                      label: Text(_groupName(g.id)),
                                      selected: selected,
                                      side: BorderSide(width: 1, color: colorScheme.outline.withValues(alpha: 0.8)),
                                      onSelected: (v) async {
                                        await widget.storage.setActiveGroupId(g.id);
                                        setState(() => _activeGroupId = g.id);
                                      },
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                        ],
                        SosButton(onActivated: _onSosActivated),
                        const SizedBox(height: 24),
                        Text(
                          AppStrings.t(widget.locale, AppStrings.keyHoldHint),
                          style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.8), fontSize: 16),
                        ),
                        const SizedBox(height: 32),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                            side: BorderSide(width: 1, color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.8)),
                          ),
                          onPressed: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => TimerScreen(
                                  storage: widget.storage,
                                  notificationService: widget.notificationService,
                                  locale: widget.locale,
                                  onTriggerSos: triggerSOS,
                                ),
                              ),
                            );
                            if (mounted) _ensureTimerTicker();
                          },
                          icon: const Icon(Icons.timer_outlined, size: 22),
                          label: Text(
                            AppStrings.t(widget.locale, AppStrings.keyStartSafetyTimer),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(Icons.help_outline, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                          tooltip: AppStrings.t(widget.locale, AppStrings.keyHelp),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => HelpScreen(locale: widget.locale, storage: widget.storage, locationService: widget.location),
                              ),
                            );
                          },
                        ),
                        IconButton(
                          icon: Icon(
                            widget.storage.themeMode == 'dark' ? Icons.light_mode : Icons.dark_mode,
                            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                          ),
                          tooltip: widget.storage.themeMode == 'dark'
                              ? AppStrings.t(widget.locale, AppStrings.keyThemeSwitchLight)
                              : AppStrings.t(widget.locale, AppStrings.keyThemeSwitchDark),
                          onPressed: () async {
                            final next = widget.storage.themeMode == 'dark' ? 'light' : 'dark';
                            await widget.storage.setThemeMode(next);
                            widget.onSettingsChanged();
                          },
                        ),
                        IconButton(
                          icon: Icon(Icons.settings, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                          tooltip: AppStrings.t(widget.locale, AppStrings.keySettings),
                          onPressed: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => SettingsScreen(
                                  storage: widget.storage,
                                  locale: widget.locale,
                                  onSettingsChanged: widget.onSettingsChanged,
                                ),
                              ),
                            );
                            _loadData();
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Banner on home showing safety timer countdown. High contrast in light/dark mode.
class _SafetyTimerBanner extends StatelessWidget {
  final int endTimeMillis;
  final String locale;
  final VoidCallback onCancel;
  final VoidCallback onTap;

  const _SafetyTimerBanner({
    required this.endTimeMillis,
    required this.locale,
    required this.onCancel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final remaining = (endTimeMillis - now) ~/ 1000;
    if (remaining <= 0) return const SizedBox.shrink();
    final mins = remaining ~/ 60;
    final secs = remaining % 60;
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: colorScheme.primary,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.timer, color: colorScheme.onPrimary, size: 24),
              const SizedBox(width: 12),
              Text(
                AppStrings.t(locale, AppStrings.keySafetyTimer),
                style: TextStyle(color: colorScheme.onPrimary, fontWeight: FontWeight.w600, fontSize: 14),
              ),
              const SizedBox(width: 8),
              Text(
                '$mins:${secs.toString().padLeft(2, '0')}',
                style: TextStyle(color: colorScheme.onPrimary, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              TextButton(
                onPressed: onCancel,
                child: Text(AppStrings.t(locale, AppStrings.keyCancel), style: TextStyle(color: colorScheme.onPrimary)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
