import 'dart:async';

import 'package:sqflite/sqflite.dart';

import '../../core/database/app_database.dart';
import '../../domain/entities/client.dart';
import '../../domain/repositories/client_repository.dart';
import '../models/client_model.dart';

class SqliteClientRepository implements ClientRepository {
  SqliteClientRepository(this._database);

  final AppDatabase _database;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  @override
  Stream<List<Client>> watchClients() async* {
    yield await getClients();
    yield* _changes.stream.asyncMap((_) => getClients());
  }

  @override
  Future<List<Client>> getClients() async {
    final db = await _database.database;
    final rows = await db.query('client', orderBy: 'id DESC');
    return rows.map(ClientModel.fromMap).toList();
  }

  @override
  Future<Client?> getClientById(int id) async {
    final db = await _database.database;
    final rows = await db.query(
      'client',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return ClientModel.fromMap(rows.first);
  }

  @override
  Future<int> createClient(Client client) async {
    final db = await _database.database;
    final model = ClientModel.fromEntity(client);
    final id = await db.insert('client', model.toMap()..remove('id'));
    _changes.add(null);
    return id;
  }

  @override
  Future<void> updateClient(Client client) async {
    final db = await _database.database;
    final model = ClientModel.fromEntity(client);
    await db.update(
      'client',
      model.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [client.id],
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    _changes.add(null);
  }

  @override
  Future<void> deleteClient(int clientId) async {
    final db = await _database.database;
    await db.delete('client', where: 'id = ?', whereArgs: [clientId]);
    _changes.add(null);
  }
}
