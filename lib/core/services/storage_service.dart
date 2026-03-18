import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../models/contact_group.dart';
import '../../models/emergency_contact.dart';

/// Local-only storage. No cloud, no backend.
class StorageService {
  static const _keyContacts = 'panic_contacts';
  static const _keyGroups = 'panic_groups';
  static const _keyActiveGroup = 'panic_active_group';
  static const _keyDefaultMessage = 'panic_default_message';
  static const _keyTheme = 'panic_theme';
  static const _keyLocale = 'panic_locale';
  static const _keyTimerEnd = 'panic_timer_end';
  static const _keyTimerActive = 'panic_timer_active';
  static const _keyJourneyEnd = 'panic_journey_end';
  static const _keyJourneyActive = 'panic_journey_active';
  static const _keySosHistory = 'panic_sos_history';
  static const _keyTimerSoundOn = 'panic_timer_sound_on';
  static const _keyUserId = 'panic_user_id';

  static const defaultGroupId = 'all';
  static const _backupVersion = 1;
  static const defaultGroupName = 'All Contacts';

  final SharedPreferences _prefs;

  StorageService(this._prefs);

  static Future<StorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService(prefs);
  }

  Future<List<ContactGroup>> loadGroups() async {
    final json = _prefs.getString(_keyGroups);
    if (json == null || json.isEmpty) {
      final def = _defaultGroups();
      await saveGroups(def);
      return def;
    }
    try {
      final list = jsonDecode(json) as List<dynamic>?;
      if (list == null || list.isEmpty) return _defaultGroups();
      return list.map((e) => ContactGroup.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return _defaultGroups();
    }
  }

  List<ContactGroup> _defaultGroups() => [
        const ContactGroup(id: defaultGroupId, name: defaultGroupName),
        const ContactGroup(id: 'family', name: 'Family'),
        const ContactGroup(id: 'friends', name: 'Friends'),
        const ContactGroup(id: 'work', name: 'Work'),
      ];

  Future<void> saveGroups(List<ContactGroup> groups) async {
    await _prefs.setString(_keyGroups, jsonEncode(groups.map((e) => e.toJson()).toList()));
  }

  Future<List<EmergencyContact>> loadContacts() async {
    final json = _prefs.getString(_keyContacts);
    if (json == null || json.isEmpty) return [];
    try {
      final list = jsonDecode(json) as List<dynamic>?;
      if (list == null) return [];
      return list.map((e) => EmergencyContact.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveContacts(List<EmergencyContact> contacts) async {
    await _prefs.setString(_keyContacts, jsonEncode(contacts.map((e) => e.toJson()).toList()));
  }

  Future<void> saveGroupsAndContacts(List<ContactGroup> groups, List<EmergencyContact> contacts) async {
    await _prefs.setString(_keyGroups, jsonEncode(groups.map((e) => e.toJson()).toList()));
    await _prefs.setString(_keyContacts, jsonEncode(contacts.map((e) => e.toJson()).toList()));
  }

  String get activeGroupId => _prefs.getString(_keyActiveGroup) ?? defaultGroupId;
  Future<void> setActiveGroupId(String id) async {
    await _prefs.setString(_keyActiveGroup, id);
  }

  String get defaultMessage => _prefs.getString(_keyDefaultMessage) ?? 'I need help! My location:';
  Future<void> setDefaultMessage(String value) async {
    await _prefs.setString(_keyDefaultMessage, value);
  }

  String get themeMode => _prefs.getString(_keyTheme) ?? 'system';
  Future<void> setThemeMode(String value) async {
    await _prefs.setString(_keyTheme, value);
  }

  String get locale => _prefs.getString(_keyLocale) ?? 'en';
  Future<void> setLocale(String languageCode) async {
    await _prefs.setString(_keyLocale, languageCode);
  }

  /// Stable anonymous identifier used for backend user_id.
  String get userId {
    final existing = _prefs.getString(_keyUserId);
    if (existing != null && existing.isNotEmpty) return existing;
    final id = const Uuid().v4();
    _prefs.setString(_keyUserId, id);
    return id;
  }

  int? get timerEndTimeMillis => _prefs.getInt(_keyTimerEnd);
  bool get timerActive => _prefs.getBool(_keyTimerActive) ?? false;
  Future<void> setTimer(int? endTimeMillis, bool active) async {
    if (endTimeMillis != null) {
      await _prefs.setInt(_keyTimerEnd, endTimeMillis);
    } else {
      await _prefs.remove(_keyTimerEnd);
    }
    await _prefs.setBool(_keyTimerActive, active);
  }

  int? get journeyEndTimeMillis => _prefs.getInt(_keyJourneyEnd);
  bool get journeyActive => _prefs.getBool(_keyJourneyActive) ?? false;
  Future<void> setJourney(int? endTimeMillis, bool active) async {
    if (endTimeMillis != null) {
      await _prefs.setInt(_keyJourneyEnd, endTimeMillis);
    } else {
      await _prefs.remove(_keyJourneyEnd);
    }
    await _prefs.setBool(_keyJourneyActive, active);
  }

  bool get timerSoundOn => _prefs.getBool(_keyTimerSoundOn) ?? true;
  Future<void> setTimerSoundOn(bool value) async {
    await _prefs.setBool(_keyTimerSoundOn, value);
  }

  Future<void> addSosEvent(int timeMillis) async {
    final list = getSosHistory();
    list.insert(0, timeMillis);
    while (list.length > 200) list.removeLast();
    await _prefs.setString(_keySosHistory, jsonEncode(list));
  }

  List<int> getSosHistory() {
    final json = _prefs.getString(_keySosHistory);
    if (json == null || json.isEmpty) return [];
    try {
      final list = jsonDecode(json) as List<dynamic>?;
      if (list == null) return [];
      return list.map((e) => e is int ? e : (e as num).toInt()).toList();
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>> exportToJson() async {
    final groups = await loadGroups();
    final contacts = await loadContacts();
    return {
      'version': _backupVersion,
      'groups': groups.map((e) => e.toJson()).toList(),
      'contacts': contacts.map((e) => e.toJson()).toList(),
      'defaultMessage': defaultMessage,
      'themeMode': themeMode,
      'locale': locale,
    };
  }

  Future<void> importFromJson(Map<String, dynamic> data) async {
    final version = data['version'] as int? ?? 0;
    if (version > _backupVersion) return;
    final groupsList = data['groups'] as List<dynamic>?;
    final contactsList = data['contacts'] as List<dynamic>?;
    if (groupsList != null && groupsList.isNotEmpty) {
      final groups = groupsList.map((e) => ContactGroup.fromJson(e as Map<String, dynamic>)).toList();
      await saveGroups(groups);
    }
    if (contactsList != null) {
      final contacts = contactsList.map((e) => EmergencyContact.fromJson(e as Map<String, dynamic>)).toList();
      await saveContacts(contacts);
    }
    final msg = data['defaultMessage'] as String?;
    if (msg != null) await setDefaultMessage(msg);
    final theme = data['themeMode'] as String?;
    if (theme != null) await setThemeMode(theme);
    final loc = data['locale'] as String?;
    if (loc != null) await setLocale(loc);
  }
}
