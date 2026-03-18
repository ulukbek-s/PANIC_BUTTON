import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/services/api_service.dart';
import 'core/services/launcher_service.dart';
import 'core/services/location_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/storage_service.dart';
import 'features/home/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await StorageService.create();
  final notifications = await NotificationService.create();
  final launchDetails = await notifications.getLaunchDetails();
  final initialPayload = launchDetails?.notificationResponse?.payload;

  // Initialize Firebase (needed for push notifications).
  await Firebase.initializeApp();

  // Request notification permissions (mainly for iOS, but safe on Android).
  await FirebaseMessaging.instance.requestPermission();

  // Register this device token with backend.
  try {
    final token = await FirebaseMessaging.instance.getToken();
    if (token != null) {
      const api = ApiService(baseUrl: 'http://10.0.2.2:4000');
      await api.registerDeviceToken(userId: storage.userId, token: token);
    }
  } catch (e) {
    // Ignore token registration failures for now.
  }

  runApp(PanicButtonApp(
    storage: storage,
    notificationService: notifications,
    initialNotificationPayload: initialPayload,
  ));
}

class PanicButtonApp extends StatefulWidget {
  final StorageService storage;
  final NotificationService notificationService;
  final String? initialNotificationPayload;

  const PanicButtonApp({
    super.key,
    required this.storage,
    required this.notificationService,
    this.initialNotificationPayload,
  });

  @override
  State<PanicButtonApp> createState() => _PanicButtonAppState();
}

class _PanicButtonAppState extends State<PanicButtonApp> {
  late String _themeMode;
  late String _locale;

  @override
  void initState() {
    super.initState();
    _themeMode = widget.storage.themeMode;
    _locale = widget.storage.locale;
  }

  void _onSettingsChanged() {
    setState(() {
      _themeMode = widget.storage.themeMode;
      _locale = widget.storage.locale;
    });
  }

  ThemeMode get _themeModeEnum {
    switch (_themeMode) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Panic Button',
      debugShowCheckedModeBanner: false,
      themeMode: _themeModeEnum,
      theme: ThemeData.light(useMaterial3: true).copyWith(
        colorScheme: ColorScheme.light(primary: Colors.red),
      ),
      darkTheme: ThemeData.dark(useMaterial3: true).copyWith(
        colorScheme: ColorScheme.dark(
          primary: Colors.red,
          surface: const Color(0xFF121212),
        ),
      ),
      locale: Locale(_locale),
      home: HomeScreen(
        storage: widget.storage,
        notificationService: widget.notificationService,
        location: LocationService(),
        launcher: LauncherService(),
        locale: _locale,
        onSettingsChanged: _onSettingsChanged,
        initialNotificationPayload: widget.initialNotificationPayload,
      ),
    );
  }
}
