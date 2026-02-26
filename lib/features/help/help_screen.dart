import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/services/location_service.dart';
import '../../core/services/storage_service.dart';

/// Instructions and how-to page, opened from the question mark on the home screen.
class HelpScreen extends StatelessWidget {
  final String locale;
  final StorageService? storage;
  final LocationService? locationService;

  const HelpScreen({super.key, required this.locale, this.storage, this.locationService});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final canCheckReadiness = storage != null && locationService != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.t(locale, AppStrings.keyHelpTitle)),
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _Section(
            locale: locale,
            titleKey: AppStrings.keySectionWhatIs,
            bodyKey: AppStrings.keySectionWhatIsBody,
            icon: Icons.info_outline,
          ),
          const SizedBox(height: 24),
          _Section(
            locale: locale,
            titleKey: AppStrings.keySectionSos,
            bodyKey: AppStrings.keySectionSosBody,
            icon: Icons.emergency,
          ),
          const SizedBox(height: 24),
          _Section(
            locale: locale,
            titleKey: AppStrings.keySectionTimer,
            bodyKey: AppStrings.keySectionTimerBody,
            icon: Icons.timer_outlined,
          ),
          const SizedBox(height: 24),
          _Section(
            locale: locale,
            titleKey: AppStrings.keySectionContacts,
            bodyKey: AppStrings.keySectionContactsBody,
            icon: Icons.contacts_outlined,
          ),
          const SizedBox(height: 24),
          _ReadinessSection(
            locale: locale,
            storage: storage,
            locationService: locationService,
            canCheckReadiness: canCheckReadiness,
          ),
        ],
      ),
    );
  }
}

class _ReadinessSection extends StatelessWidget {
  final String locale;
  final StorageService? storage;
  final LocationService? locationService;
  final bool canCheckReadiness;

  const _ReadinessSection({
    required this.locale,
    required this.storage,
    required this.locationService,
    required this.canCheckReadiness,
  });

  Future<void> _checkReadiness(BuildContext context) async {
    if (storage == null || locationService == null) return;
    final contacts = await storage!.loadContacts();
    final hasContacts = contacts.isNotEmpty;
    final hasLocation = await locationService!.hasLocationPermission();
    if (!context.mounted) return;
    String message;
    if (hasContacts && hasLocation) {
      message = AppStrings.t(locale, AppStrings.keyReadinessOk);
    } else if (!hasContacts) {
      message = AppStrings.t(locale, AppStrings.keyReadinessMissingContacts);
    } else {
      message = AppStrings.t(locale, AppStrings.keyReadinessMissingLocation);
    }
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppStrings.t(locale, AppStrings.keyReadinessCheck)),
        content: Text(message),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(AppStrings.t(locale, AppStrings.keyOk)))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.check_circle_outline, color: colorScheme.primary, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    AppStrings.t(locale, AppStrings.keyReadinessCheck),
                    style: textTheme.titleMedium?.copyWith(color: colorScheme.onSurface, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              AppStrings.t(locale, AppStrings.keyReadinessBody),
              style: textTheme.bodyMedium?.copyWith(color: colorScheme.onSurface.withValues(alpha: 0.85), height: 1.4),
            ),
            if (canCheckReadiness) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _checkReadiness(context),
                icon: const Icon(Icons.checklist, size: 20),
                label: Text(AppStrings.t(locale, AppStrings.keyCheckReadiness)),
                style: FilledButton.styleFrom(backgroundColor: colorScheme.primary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String locale;
  final String titleKey;
  final String bodyKey;
  final IconData icon;

  const _Section({
    required this.locale,
    required this.titleKey,
    required this.bodyKey,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: colorScheme.primary, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    AppStrings.t(locale, titleKey),
                    style: textTheme.titleMedium?.copyWith(color: colorScheme.onSurface, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              AppStrings.t(locale, bodyKey),
              style: textTheme.bodyMedium?.copyWith(color: colorScheme.onSurface.withValues(alpha: 0.85), height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}
