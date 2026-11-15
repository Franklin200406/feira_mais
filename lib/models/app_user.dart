class AppUser {
  final String uid;
  final String name;
  final String email;
  final String phone;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
  });

  factory AppUser.fromMap(String id, Map<String, dynamic> map) {
    return AppUser(
      uid: id,
      name: (map['name'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
      phone: (map['phone'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'email': email,
        'phone': phone,
      };

  AppUser copyWith({String? name, String? email, String? phone}) {
    return AppUser(
      uid: uid,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
    );
  }
}
