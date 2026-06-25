class Client {
  const Client({
    this.id,
    required this.name,
    required this.surname,
    required this.phone,
    required this.email,
  });

  final int? id;
  final String name;
  final String surname;
  final String phone;
  final String email;

  String get fullName => '$name $surname'.trim();

  Client copyWith({
    int? id,
    String? name,
    String? surname,
    String? phone,
    String? email,
  }) {
    return Client(
      id: id ?? this.id,
      name: name ?? this.name,
      surname: surname ?? this.surname,
      phone: phone ?? this.phone,
      email: email ?? this.email,
    );
  }
}
