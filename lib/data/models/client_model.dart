import '../../domain/entities/client.dart';

class ClientModel extends Client {
  const ClientModel({
    super.id,
    required super.name,
    required super.surname,
    required super.phone,
    required super.email,
  });

  factory ClientModel.fromMap(Map<String, Object?> map) {
    return ClientModel(
      id: map['id'] as int,
      name: (map['name'] as String?) ?? '',
      surname: (map['surname'] as String?) ?? '',
      phone: (map['phone'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'surname': surname,
      'phone': phone,
      'email': email,
    };
  }

  factory ClientModel.fromEntity(Client client) {
    return ClientModel(
      id: client.id,
      name: client.name,
      surname: client.surname,
      phone: client.phone,
      email: client.email,
    );
  }
}
