import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../../domain/enums/loan_status.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();
  static const _dbName = 'loan_tracker.db';
  static const _dbVersion = 4;

  Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }
    _database = await _init();
    return _database!;
  }

  Future<Database> _init() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    return openDatabase(
      path,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await _createSchema(db);
        await _seedData(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _migrateToSingularTables(db);
        }
        if (oldVersion < 3) {
          await _migrateToNewModel(db);
        }
        if (oldVersion < 4) {
          await _migrateToLoanWithClient(db);
        }
      },
    );
  }

  Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE client (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        surname TEXT NOT NULL,
        phone TEXT NOT NULL,
        email TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE loan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        client INTEGER NOT NULL,
        amount REAL NOT NULL,
        fee REAL NOT NULL,
        start_date TEXT NOT NULL,
        end_date TEXT NOT NULL,
        status TEXT NOT NULL,
        FOREIGN KEY(client) REFERENCES client(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE payment (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        loan INTEGER NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        FOREIGN KEY(loan) REFERENCES loan(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('CREATE INDEX idx_loan_end_date ON loan(end_date)');
    await db.execute('CREATE INDEX idx_loan_status ON loan(status)');
    await db.execute('CREATE INDEX idx_payment_loan ON payment(loan)');
  }

  Future<void> _migrateToNewModel(Database db) async {
    await db.execute('DROP TABLE IF EXISTS payment');
    await db.execute('DROP TABLE IF EXISTS loan');
    await db.execute('DROP TABLE IF EXISTS client');
    await _createSchema(db);
    await _seedData(db);
  }

  Future<void> _migrateToLoanWithClient(Database db) async {
    final hasLoan = await _tableExists(db, 'loan');
    if (!hasLoan) {
      return;
    }

    final loanColumns = await db.rawQuery('PRAGMA table_info(loan)');
    final hasClientColumn = loanColumns.any((c) => c['name'] == 'client');
    if (hasClientColumn) {
      return;
    }

    final clientRows = await db.query('client', columns: ['id'], limit: 1);
    final int clientId;
    if (clientRows.isEmpty) {
      clientId = await db.insert('client', {
        'name': 'Migrated',
        'surname': 'Client',
        'phone': '-',
        'email': 'migrated@example.com',
      });
    } else {
      clientId = (clientRows.first['id'] as num).toInt();
    }

    await db.execute('''
      CREATE TABLE loan_new (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        client INTEGER NOT NULL,
        amount REAL NOT NULL,
        fee REAL NOT NULL,
        start_date TEXT NOT NULL,
        end_date TEXT NOT NULL,
        status TEXT NOT NULL,
        FOREIGN KEY(client) REFERENCES client(id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
      '''
      INSERT INTO loan_new (id, client, amount, fee, start_date, end_date, status)
      SELECT id, ?, amount, fee, start_date, end_date, status FROM loan
      ''',
      [clientId],
    );

    await db.execute('DROP TABLE loan');
    await db.execute('ALTER TABLE loan_new RENAME TO loan');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_loan_end_date ON loan(end_date)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_loan_status ON loan(status)',
    );
  }

  Future<void> _migrateToSingularTables(Database db) async {
    final hasClient = await _tableExists(db, 'client');
    final hasClients = await _tableExists(db, 'clients');
    if (!hasClient && hasClients) {
      await db.execute('ALTER TABLE clients RENAME TO client');
    }

    final hasLoan = await _tableExists(db, 'loan');
    final hasLoans = await _tableExists(db, 'loans');
    if (!hasLoan && hasLoans) {
      await db.execute('ALTER TABLE loans RENAME TO loan');
    }

    final hasPayment = await _tableExists(db, 'payment');
    final hasPayments = await _tableExists(db, 'payments');
    if (!hasPayment && hasPayments) {
      await db.execute('ALTER TABLE payments RENAME TO payment');
    }

    if (!await _tableExists(db, 'client')) {
      await _createSchema(db);
      return;
    }

    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_loan_end_date ON loan(end_date)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_loan_status ON loan(status)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_payment_loan ON payment(loan)',
    );
  }

  Future<bool> _tableExists(Database db, String tableName) async {
    final rows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ? LIMIT 1",
      [tableName],
    );
    return rows.isNotEmpty;
  }

  Future<void> _seedData(Database db) async {
    final now = DateTime.now();

    final clientId = await db.insert('client', {
      'name': 'Demo',
      'surname': 'Client',
      'phone': '+1 555 123 4567',
      'email': 'demo@example.com',
    });

    final amount = 1000.0;
    final fee = 100.0;

    final loanId = await db.insert('loan', {
      'client': clientId,
      'amount': amount,
      'fee': fee,
      'start_date': now.subtract(const Duration(days: 15)).toIso8601String(),
      'end_date': now.add(const Duration(days: 20)).toIso8601String(),
      'status': LoanStatus.active.dbValue,
    });

    await db.insert('payment', {
      'loan': loanId,
      'amount': 200.0,
      'date': now.toIso8601String(),
    });
  }
}
