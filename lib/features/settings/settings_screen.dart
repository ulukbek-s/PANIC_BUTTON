import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/services/storage_service.dart';
import '../../models/contact_group.dart';
import '../../models/emergency_contact.dart';
import 'contact_edit_screen.dart';
import 'settings_sections.dart';

class SettingsScreen extends StatefulWidget {
  final StorageService storage;
  final String locale;
  final VoidCallback onSettingsChanged;

  const SettingsScreen({
    super.key,
    required this.storage,
    required this.locale,
    required this.onSettingsChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Object? _refreshKey;

  Future<Map<String, dynamic>> _loadData() async {
    final groups = await widget.storage.loadGroups();
    final contacts = await widget.storage.loadContacts();
    final defaultMessage = widget.storage.defaultMessage;
    return {'groups': groups, 'contacts': contacts, 'defaultMessage': defaultMessage};
  }

  void _onContactsChanged() {
    setState(() => _refreshKey = Object());
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(AppStrings.t(widget.locale, AppStrings.keySettings), style: TextStyle(color: colorScheme.onSurface)),
        backgroundColor: colorScheme.surface,
        iconTheme: IconThemeData(color: colorScheme.onSurface.withValues(alpha: 0.7)),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        key: ValueKey(_refreshKey),
        future: _loadData(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator(color: Colors.red));
          }
          final data = snapshot.data!;
          final groups = data['groups'] as List<ContactGroup>;
          final contacts = data['contacts'] as List<EmergencyContact>;
          final defaultMessage = data['defaultMessage'] as String;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SettingsThemeSection(storage: widget.storage, locale: widget.locale, onChanged: widget.onSettingsChanged),
                const SizedBox(height: 24),
                SettingsLanguageSection(storage: widget.storage, locale: widget.locale, onChanged: widget.onSettingsChanged),
                const SizedBox(height: 24),
                SettingsDefaultMessageSection(storage: widget.storage, locale: widget.locale, defaultMessage: defaultMessage, onChanged: widget.onSettingsChanged),
                const SizedBox(height: 24),
                _HighlightSection(
                  child: SettingsContactsSection(
                    storage: widget.storage,
                    locale: widget.locale,
                    groups: groups,
                    contacts: contacts,
                    onChanged: () {
                      _onContactsChanged();
                      widget.onSettingsChanged();
                    },
                  ),
                ),
                const SizedBox(height: 24),
                SettingsTimerSoundSection(storage: widget.storage, locale: widget.locale, onChanged: widget.onSettingsChanged),
                const SizedBox(height: 24),
                _HighlightSection(
                  child: SettingsSosHistoryTile(storage: widget.storage, locale: widget.locale),
                ),
                const SizedBox(height: 24),
                SettingsBackupRestoreSection(storage: widget.storage, locale: widget.locale, onChanged: widget.onSettingsChanged),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Wraps a section in a bordered, slightly tinted container so it reads as a distinct block.
class _HighlightSection extends StatelessWidget {
  final Widget child;

  const _HighlightSection({required this.child});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: (isDark ? colorScheme.surfaceContainerHighest : colorScheme.surfaceContainerLow).withValues(alpha: 0.6),
        border: Border.all(color: colorScheme.outline.withValues(alpha: 0.5), width: 1.5),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(16),
      child: child,
    );
  }
}

/// Contacts list + FAB add. Navigate to ContactEditScreen for add/edit.
class SettingsContactsSection extends StatelessWidget {
  final StorageService storage;
  final String locale;
  final List<ContactGroup> groups;
  final List<EmergencyContact> contacts;
  final VoidCallback onChanged;

  const SettingsContactsSection({
    super.key,
    required this.storage,
    required this.locale,
    required this.groups,
    required this.contacts,
    required this.onChanged,
  });

  String _groupName(String groupId) {
    final custom = groups.where((g) => g.id == groupId).map((g) => g.name).firstOrNull;
    return AppStrings.groupName(locale, groupId, custom);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(AppStrings.t(locale, AppStrings.keyContacts), style: Theme.of(context).textTheme.titleMedium?.copyWith(color: colorScheme.onSurface)),
            TextButton.icon(
              onPressed: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ContactEditScreen(
                      storage: storage,
                      locale: locale,
                      groups: groups,
                      contact: null,
                    ),
                  ),
                );
                onChanged();
              },
              icon: const Icon(Icons.add, size: 20),
              label: Text(AppStrings.t(locale, AppStrings.keyAddContact)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (contacts.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(child: Text(AppStrings.t(locale, AppStrings.keyNoContacts), style: TextStyle(color: colorScheme.onSurface.withValues(alpha: 0.6)))),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: contacts.length,
            itemBuilder: (context, i) {
              final c = contacts[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    title: Text(c.name, style: TextStyle(color: colorScheme.onSurface)),
                    subtitle: Text('${_groupName(c.groupId)} · ${c.preferredMethod.displayName}', style: TextStyle(color: colorScheme.onSurface.withValues(alpha: 0.6), fontSize: 12)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(Icons.edit, size: 20, color: colorScheme.primary),
                          onPressed: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ContactEditScreen(
                                  storage: storage,
                                  locale: locale,
                                  groups: groups,
                                  contact: c,
                                ),
                              ),
                            );
                            onChanged();
                          },
                        ),
                        IconButton(
                          icon: Icon(Icons.delete_outline, size: 20, color: colorScheme.error),
                          onPressed: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: Text(AppStrings.t(locale, AppStrings.keyDelete)),
                                content: Text('${c.name}?'),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(AppStrings.t(locale, AppStrings.keyCancel))),
                                  FilledButton(onPressed: () => Navigator.pop(ctx, true), style: FilledButton.styleFrom(backgroundColor: colorScheme.error), child: Text(AppStrings.t(locale, AppStrings.keyDelete))),
                                ],
                              ),
                            );
                            if (confirm == true && context.mounted) {
                              final list = List<EmergencyContact>.from(contacts)..removeAt(i);
                              await storage.saveContacts(list);
                              onChanged();
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
