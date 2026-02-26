import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/services/storage_service.dart';

/// Local SOS history: date/time of last triggers (for user and for doctors/services if needed).
class SosHistoryScreen extends StatelessWidget {
  final StorageService storage;
  final String locale;

  const SosHistoryScreen({super.key, required this.storage, required this.locale});

  static String _formatTime(int timeMillis) {
    final d = DateTime.fromMillisecondsSinceEpoch(timeMillis);
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')} '
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}:${d.second.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final list = storage.getSosHistory();
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(AppStrings.t(locale, AppStrings.keySosHistory), style: TextStyle(color: colorScheme.onSurface)),
        backgroundColor: colorScheme.surface,
        iconTheme: IconThemeData(color: colorScheme.onSurface.withValues(alpha: 0.7)),
      ),
      body: list.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  AppStrings.t(locale, AppStrings.keySosHistoryEmpty),
                  style: TextStyle(color: colorScheme.onSurface.withValues(alpha: 0.7)),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              itemCount: list.length,
              itemBuilder: (context, index) {
                final timeMillis = list[index];
                final formatted = _formatTime(timeMillis);
                final label = AppStrings.t(locale, AppStrings.keySosAt, formatted);
                return ListTile(
                  leading: Icon(Icons.emergency, color: Colors.red, size: 28),
                  title: Text(label, style: TextStyle(color: colorScheme.onSurface)),
                );
              },
            ),
    );
  }
}
