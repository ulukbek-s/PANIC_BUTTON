/// A named group of emergency contacts (e.g. Family, Friends, Work).
class ContactGroup {
  final String id;
  final String name;

  const ContactGroup({required this.id, required this.name});

  Map<String, dynamic> toJson() => {'id': id, 'name': name};

  factory ContactGroup.fromJson(Map<String, dynamic> json) {
    return ContactGroup(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
    );
  }
}
