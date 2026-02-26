import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/services/storage_service.dart';
import 'sos_history_screen.dart';

class SettingsThemeSection extends StatefulWidget {
  final StorageService storage;
  final String locale;
  final VoidCallback onChanged;

  const SettingsThemeSection({required this.storage, required this.locale, required this.onChanged});

  @override
  State<SettingsThemeSection> createState() => _SettingsThemeSectionState();
}

class _SettingsThemeSectionState extends State<SettingsThemeSection> {
  late String _value;

  @override
  void initState() {
    super.initState();
    _value = widget.storage.themeMode;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppStrings.t(widget.locale, AppStrings.keyTheme), style: TextStyle(color: colorScheme.onSurface.withValues(alpha: 0.7), fontSize: 12)),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          segments: [
            ButtonSegment(value: 'light', label: Text(AppStrings.t(widget.locale, AppStrings.keyThemeLight))),
            ButtonSegment(value: 'dark', label: Text(AppStrings.t(widget.locale, AppStrings.keyThemeDark))),
            ButtonSegment(value: 'system', label: Text(AppStrings.t(widget.locale, AppStrings.keyThemeSystem))),
          ],
          selected: {_value},
          onSelectionChanged: (s) async {
            final v = s.first;
            await widget.storage.setThemeMode(v);
            setState(() => _value = v);
            widget.onChanged();
          },
        ),
      ],
    );
  }
}

class SettingsLanguageSection extends StatefulWidget {
  final StorageService storage;
  final String locale;
  final VoidCallback onChanged;

  const SettingsLanguageSection({required this.storage, required this.locale, required this.onChanged});

  @override
  State<SettingsLanguageSection> createState() => _SettingsLanguageSectionState();
}

class _SettingsLanguageSectionState extends State<SettingsLanguageSection> {
  late String _value;

  @override
  void initState() {
    super.initState();
    _value = widget.storage.locale;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppStrings.t(widget.locale, AppStrings.keyLanguage), style: TextStyle(color: colorScheme.onSurface.withValues(alpha: 0.7), fontSize: 12)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: _value,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderSide: BorderSide(color: colorScheme.outline)),
          ),
          dropdownColor: colorScheme.surface,
          items: AppStrings.supportedLocales
              .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
              .toList(),
          onChanged: (v) async {
            if (v == null) return;
            await widget.storage.setLocale(v);
            setState(() => _value = v);
            widget.onChanged();
          },
        ),
      ],
    );
  }
}

class SettingsDefaultMessageSection extends StatefulWidget {
  final StorageService storage;
  final String locale;
  final String defaultMessage;
  final VoidCallback onChanged;

  const SettingsDefaultMessageSection({
    required this.storage,
    required this.locale,
    required this.defaultMessage,
    required this.onChanged,
  });

  @override
  State<SettingsDefaultMessageSection> createState() => _SettingsDefaultMessageSectionState();
}

class _SettingsDefaultMessageSectionState extends State<SettingsDefaultMessageSection> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.defaultMessage);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppStrings.t(widget.locale, AppStrings.keyDefaultMessage), style: TextStyle(color: colorScheme.onSurface.withValues(alpha: 0.7), fontSize: 12)),
        const SizedBox(height: 8),
        TextField(
          controller: _controller,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderSide: BorderSide(color: colorScheme.outline)),
            hintText: 'I need help! My location:',
          ),
          style: TextStyle(color: colorScheme.onSurface),
          maxLines: 2,
          onSubmitted: (_) async {
            await widget.storage.setDefaultMessage(_controller.text.trim());
            widget.onChanged();
          },
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: () async {
              await widget.storage.setDefaultMessage(_controller.text.trim());
              if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppStrings.t(widget.locale, AppStrings.keySave)), behavior: SnackBarBehavior.floating));
              widget.onChanged();
            },
            icon: const Icon(Icons.save, size: 20),
            label: Text(AppStrings.t(widget.locale, AppStrings.keySave)),
            style: FilledButton.styleFrom(backgroundColor: colorScheme.primary, foregroundColor: colorScheme.onPrimary, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12)),
          ),
        ),
      ],
    );
  }
}

class SettingsTimerSoundSection extends StatefulWidget {
  final StorageService storage;
  final String locale;
  final VoidCallback onChanged;

  const SettingsTimerSoundSection({required this.storage, required this.locale, required this.onChanged});

  @override
  State<SettingsTimerSoundSection> createState() => _SettingsTimerSoundSectionState();
}

class _SettingsTimerSoundSectionState extends State<SettingsTimerSoundSection> {
  late bool _value;

  @override
  void initState() {
    super.initState();
    _value = widget.storage.timerSoundOn;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppStrings.t(widget.locale, AppStrings.keyTimerSoundOn), style: TextStyle(color: colorScheme.onSurface.withValues(alpha: 0.7), fontSize: 12)),
        const SizedBox(height: 8),
        SwitchListTile(
          value: _value,
          onChanged: (v) async {
            await widget.storage.setTimerSoundOn(v);
            setState(() => _value = v);
            widget.onChanged();
          },
          title: Text(AppStrings.t(widget.locale, AppStrings.keyTimerSoundOnDescription), style: TextStyle(color: colorScheme.onSurface)),
        ),
      ],
    );
  }
}

class SettingsBackupRestoreSection extends StatelessWidget {
  final StorageService storage;
  final String locale;
  final VoidCallback onChanged;

  const SettingsBackupRestoreSection({required this.storage, required this.locale, required this.onChanged});

  Future<void> _export(BuildContext context) async {
    try {
      final data = await storage.exportToJson();
      final dir = await getApplicationDocumentsDirectory();
      final path = '${dir.path}/panic_button_backup_${DateTime.now().millisecondsSinceEpoch}.json';
      final file = File(path);
      await file.writeAsString(const JsonEncoder.withIndent('  ').convert(data));
      await Share.shareXFiles([XFile(file.path)], text: 'Panic Button backup');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppStrings.t(locale, AppStrings.keyBackupSuccess)), behavior: SnackBarBehavior.floating));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e'), behavior: SnackBarBehavior.floating));
      }
    }
  }

  Future<void> _import(BuildContext context) async {
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.any, allowMultiple: false);
      if (result == null || result.files.isEmpty) return;
      final path = result.files.single.path;
      if (path == null) return;
      final content = await File(path).readAsString();
      final data = jsonDecode(content) as Map<String, dynamic>;
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(AppStrings.t(locale, AppStrings.keyRestore)),
          content: Text(AppStrings.t(locale, AppStrings.keyRestoreConfirmBody)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(AppStrings.t(locale, AppStrings.keyCancel))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(AppStrings.t(locale, AppStrings.keyOk))),
          ],
        ),
      );
      if (confirm != true) return;
      await storage.importFromJson(data);
      onChanged();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppStrings.t(locale, AppStrings.keyRestoreSuccess)), behavior: SnackBarBehavior.floating));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e'), behavior: SnackBarBehavior.floating));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppStrings.t(locale, AppStrings.keyBackup), style: TextStyle(color: colorScheme.onSurface.withValues(alpha: 0.7), fontSize: 12)),
        const SizedBox(height: 8),
        Row(
          children: [
            FilledButton.icon(
              onPressed: () => _export(context),
              icon: const Icon(Icons.upload_file, size: 20),
              label: Text(AppStrings.t(locale, AppStrings.keyBackup)),
              style: FilledButton.styleFrom(backgroundColor: colorScheme.primary),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: () => _import(context),
              icon: const Icon(Icons.download, size: 20),
              label: Text(AppStrings.t(locale, AppStrings.keyRestore)),
            ),
          ],
        ),
      ],
    );
  }
}

class SettingsSosHistoryTile extends StatelessWidget {
  final StorageService storage;
  final String locale;

  const SettingsSosHistoryTile({super.key, required this.storage, required this.locale});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: Icon(Icons.history, color: colorScheme.primary),
      title: Text(AppStrings.t(locale, AppStrings.keySosHistory), style: TextStyle(color: colorScheme.onSurface)),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SosHistoryScreen(storage: storage, locale: locale),
        ),
      ),
    );
  }
}
