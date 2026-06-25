import '../entities/client.dart';

abstract class ClientRepository {
  Stream<List<Client>> watchClients();
  Future<List<Client>> getClients();
  Future<Client?> getClientById(int id);
  Future<int> createClient(Client client);
  Future<void> updateClient(Client client);
  Future<void> deleteClient(int clientId);
}
