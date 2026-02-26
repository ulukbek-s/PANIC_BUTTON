/// A single emergency contact. Can be assigned to a group.
class EmergencyContact {
  final String id;
  final String name;
  final String? phoneNumber;
  final String? whatsappNumber;
  final String? telegramUsername;
  final String? email;
  final CommunicationMethod preferredMethod;
  final String groupId;

  const EmergencyContact({
    required this.id,
    required this.name,
    this.phoneNumber,
    this.whatsappNumber,
    this.telegramUsername,
    this.email,
    this.preferredMethod = CommunicationMethod.sms,
    required this.groupId,
  });

  EmergencyContact copyWith({
    String? id,
    String? name,
    String? phoneNumber,
    String? whatsappNumber,
    String? telegramUsername,
    String? email,
    CommunicationMethod? preferredMethod,
    String? groupId,
  }) {
    return EmergencyContact(
      id: id ?? this.id,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      whatsappNumber: whatsappNumber ?? this.whatsappNumber,
      telegramUsername: telegramUsername ?? this.telegramUsername,
      email: email ?? this.email,
      preferredMethod: preferredMethod ?? this.preferredMethod,
      groupId: groupId ?? this.groupId,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phoneNumber': phoneNumber,
        'whatsappNumber': whatsappNumber,
        'telegramUsername': telegramUsername,
        'email': email,
        'preferredMethod': preferredMethod.name,
        'groupId': groupId,
      };

  factory EmergencyContact.fromJson(Map<String, dynamic> json) {
    return EmergencyContact(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      phoneNumber: json['phoneNumber'] as String?,
      whatsappNumber: json['whatsappNumber'] as String?,
      telegramUsername: json['telegramUsername'] as String?,
      email: json['email'] as String?,
      preferredMethod: _methodFromString(json['preferredMethod'] as String?),
      groupId: json['groupId'] as String? ?? '',
    );
  }

  static CommunicationMethod _methodFromString(String? value) {
    if (value == null) return CommunicationMethod.sms;
    return CommunicationMethod.values.firstWhere(
      (e) => e.name == value,
      orElse: () => CommunicationMethod.sms,
    );
  }
}

enum CommunicationMethod {
  sms,
  whatsapp,
  telegram,
  email,
}

extension CommunicationMethodX on CommunicationMethod {
  String get displayName {
    switch (this) {
      case CommunicationMethod.sms:
        return 'SMS';
      case CommunicationMethod.whatsapp:
        return 'WhatsApp';
      case CommunicationMethod.telegram:
        return 'Telegram';
      case CommunicationMethod.email:
        return 'Email';
    }
  }
}
