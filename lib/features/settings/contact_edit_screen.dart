import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/services/storage_service.dart';
import '../../models/contact_group.dart';
import '../../models/emergency_contact.dart';

class ContactEditScreen extends StatefulWidget {
  final StorageService storage;
  final String locale;
  final List<ContactGroup> groups;
  final EmergencyContact? contact;

  const ContactEditScreen({
    super.key,
    required this.storage,
    required this.locale,
    required this.groups,
    this.contact,
  });

  @override
  State<ContactEditScreen> createState() => _ContactEditScreenState();
}

class _ContactEditScreenState extends State<ContactEditScreen> {
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _whatsappController;
  late TextEditingController _telegramController;
  late TextEditingController _emailController;
  late String _groupId;
  late CommunicationMethod _method;

  @override
  void initState() {
    super.initState();
    final c = widget.contact;
    _nameController = TextEditingController(text: c?.name ?? '');
    _phoneController = TextEditingController(text: c?.phoneNumber ?? '');
    _whatsappController = TextEditingController(text: c?.whatsappNumber ?? '');
    _telegramController = TextEditingController(text: c?.telegramUsername ?? '');
    _emailController = TextEditingController(text: c?.email ?? '');
    _groupId = c?.groupId ?? StorageService.defaultGroupId;
    _method = c?.preferredMethod ?? CommunicationMethod.sms;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _whatsappController.dispose();
    _telegramController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  String? _validate() {
    if (_nameController.text.trim().isEmpty) return 'Name is required.';
    switch (_method) {
      case CommunicationMethod.sms:
        if (_phoneController.text.trim().isEmpty) return 'SMS number is required.';
        break;
      case CommunicationMethod.whatsapp:
        if (_whatsappController.text.trim().isEmpty) return 'WhatsApp number is required.';
        break;
      case CommunicationMethod.telegram:
        if (_telegramController.text.trim().isEmpty) return 'Telegram username is required.';
        break;
      case CommunicationMethod.email:
        if (_emailController.text.trim().isEmpty) return 'Email is required.';
        if (!RegExp(r'^[\w\.-]+@[\w\.-]+\.\w+$').hasMatch(_emailController.text.trim())) return 'Valid email required.';
        break;
    }
    return null;
  }

  Future<void> _save() async {
    final err = _validate();
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err), backgroundColor: Colors.red.shade800, behavior: SnackBarBehavior.floating));
      return;
    }
    final contacts = await widget.storage.loadContacts();
    final id = widget.contact?.id ?? DateTime.now().millisecondsSinceEpoch.toString();
    final updated = EmergencyContact(
      id: id,
      name: _nameController.text.trim(),
      phoneNumber: _phoneController.text.trim().isEmpty ? null : _phoneController.text.trim(),
      whatsappNumber: _whatsappController.text.trim().isEmpty ? null : _whatsappController.text.trim(),
      telegramUsername: _telegramController.text.trim().isEmpty ? null : _telegramController.text.trim(),
      email: _emailController.text.trim().isEmpty ? null : _emailController.text.trim(),
      preferredMethod: _method,
      groupId: _groupId,
    );
    final index = contacts.indexWhere((e) => e.id == id);
    final newList = List<EmergencyContact>.from(contacts);
    if (index >= 0) {
      newList[index] = updated;
    } else {
      newList.add(updated);
    }
    await widget.storage.saveContacts(newList);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppStrings.t(widget.locale, AppStrings.keySave)), behavior: SnackBarBehavior.floating));
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final border = OutlineInputBorder(borderSide: BorderSide(color: colorScheme.outline));
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.contact == null ? AppStrings.t(widget.locale, AppStrings.keyAddContact) : AppStrings.t(widget.locale, AppStrings.keyEdit)),
        actions: [TextButton(onPressed: _save, child: Text(AppStrings.t(widget.locale, AppStrings.keySave)))],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: AppStrings.t(widget.locale, AppStrings.keyContactName),
                border: border,
              ),
              style: TextStyle(color: colorScheme.onSurface),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _groupId,
              decoration: InputDecoration(labelText: AppStrings.t(widget.locale, AppStrings.keyGroup), border: border),
              dropdownColor: colorScheme.surface,
              items: widget.groups.map((g) => DropdownMenuItem(value: g.id, child: Text(AppStrings.groupName(widget.locale, g.id, g.name)))).toList(),
              onChanged: (v) => setState(() => _groupId = v ?? StorageService.defaultGroupId),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _phoneController,
              decoration: InputDecoration(labelText: AppStrings.t(widget.locale, AppStrings.keySmsNumber), hintText: '+1234567890', border: border),
              style: TextStyle(color: colorScheme.onSurface),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _whatsappController,
              decoration: InputDecoration(labelText: AppStrings.t(widget.locale, AppStrings.keyWhatsappNumber), hintText: '+1234567890', border: border),
              style: TextStyle(color: colorScheme.onSurface),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _telegramController,
              decoration: InputDecoration(labelText: AppStrings.t(widget.locale, AppStrings.keyTelegramUsername), hintText: '@username', border: border),
              style: TextStyle(color: colorScheme.onSurface),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _emailController,
              decoration: InputDecoration(labelText: AppStrings.t(widget.locale, AppStrings.keyEmail), hintText: 'you@example.com', border: border),
              style: TextStyle(color: colorScheme.onSurface),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<CommunicationMethod>(
              value: _method,
              decoration: InputDecoration(labelText: AppStrings.t(widget.locale, AppStrings.keyCommunicationMethod), border: border),
              dropdownColor: colorScheme.surface,
              style: TextStyle(color: colorScheme.onSurface),
              items: CommunicationMethod.values.map((m) => DropdownMenuItem(value: m, child: Text(m.displayName))).toList(),
              onChanged: (v) => setState(() => _method = v ?? CommunicationMethod.sms),
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(backgroundColor: Colors.red, padding: const EdgeInsets.symmetric(vertical: 16)),
              child: Text(AppStrings.t(widget.locale, AppStrings.keySave)),
            ),
          ],
        ),
      ),
    );
  }
}
