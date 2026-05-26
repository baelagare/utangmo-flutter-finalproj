import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../models/debt.dart';
import '../models/payment_record.dart';

class DebtStorageService {
  DebtStorageService({String databaseName = 'utangmo.db'})
    : _databaseName = databaseName,
      _useMemoryStore = false;

  DebtStorageService.inMemory({List<Debt> seedDebts = const <Debt>[]})
    : _databaseName = 'memory',
      _useMemoryStore = true,
      _memoryDebts = List<Debt>.from(seedDebts);

  final String _databaseName;
  final bool _useMemoryStore;
  Database? _database;
  List<Debt> _memoryDebts = <Debt>[];

  Future<List<Debt>> loadDebts() async {
    if (_useMemoryStore) {
      return _sortDebts(_memoryDebts);
    }

    final database = await _openDatabase();
    final debtRows = await database.query('debts');
    final paymentRows = await database.query('payments', orderBy: 'date DESC');
    final paymentsByDebtId = _groupPaymentsByDebtId(paymentRows);

    final debts = debtRows.map((row) {
      final id = row['id'] as String;

      return Debt(
        id: id,
        personName: row['person_name'] as String,
        amount: (row['amount'] as num).toDouble(),
        date: DateTime.parse(row['due_date'] as String),
        payments: paymentsByDebtId[id] ?? <PaymentRecord>[],
        notes: row['notes'] as String? ?? '',
      );
    }).toList();

    return _sortDebts(debts);
  }

  Future<List<Debt>> addDebt(Debt debt) async {
    if (_useMemoryStore) {
      _memoryDebts.add(debt);
      _memoryDebts = _sortDebts(_memoryDebts);
      return List<Debt>.from(_memoryDebts);
    }

    final database = await _openDatabase();
    await database.transaction((transaction) async {
      await _insertDebt(transaction, debt);
      await _replacePayments(transaction, debt);
    });

    return loadDebts();
  }

  Future<List<Debt>> updateDebt(Debt updatedDebt) async {
    if (_useMemoryStore) {
      final index = _memoryDebts.indexWhere(
        (debt) => debt.id == updatedDebt.id,
      );

      if (index != -1) {
        _memoryDebts[index] = updatedDebt;
      }

      _memoryDebts = _sortDebts(_memoryDebts);
      return List<Debt>.from(_memoryDebts);
    }

    final database = await _openDatabase();
    await database.transaction((transaction) async {
      await transaction.update(
        'debts',
        _debtToMap(updatedDebt),
        where: 'id = ?',
        whereArgs: <Object?>[updatedDebt.id],
      );
      await _replacePayments(transaction, updatedDebt);
    });

    return loadDebts();
  }

  Future<List<Debt>> deleteDebt(String id) async {
    if (_useMemoryStore) {
      _memoryDebts.removeWhere((debt) => debt.id == id);
      return List<Debt>.from(_memoryDebts);
    }

    final database = await _openDatabase();
    await database.delete('debts', where: 'id = ?', whereArgs: <Object?>[id]);

    return loadDebts();
  }

  Future<Database> _openDatabase() async {
    if (_database != null) {
      return _database!;
    }

    final databasePath = await getDatabasesPath();
    final fullPath = path.join(databasePath, _databaseName);

    _database = await openDatabase(
      fullPath,
      version: 1,
      onConfigure: (database) async {
        await database.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE debts (
            id TEXT PRIMARY KEY,
            person_name TEXT NOT NULL,
            amount REAL NOT NULL,
            due_date TEXT NOT NULL,
            notes TEXT NOT NULL
          )
        ''');

        await database.execute('''
          CREATE TABLE payments (
            id TEXT PRIMARY KEY,
            debt_id TEXT NOT NULL,
            amount REAL NOT NULL,
            date TEXT NOT NULL,
            notes TEXT NOT NULL,
            FOREIGN KEY (debt_id) REFERENCES debts (id) ON DELETE CASCADE
          )
        ''');
      },
    );

    return _database!;
  }

  Future<void> _insertDebt(Transaction transaction, Debt debt) async {
    await transaction.insert(
      'debts',
      _debtToMap(debt),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _replacePayments(Transaction transaction, Debt debt) async {
    await transaction.delete(
      'payments',
      where: 'debt_id = ?',
      whereArgs: <Object?>[debt.id],
    );

    for (final payment in debt.payments) {
      await transaction.insert('payments', _paymentToMap(debt.id, payment));
    }
  }

  Map<String, Object?> _debtToMap(Debt debt) {
    return <String, Object?>{
      'id': debt.id,
      'person_name': debt.personName,
      'amount': debt.amount,
      'due_date': debt.date.toIso8601String(),
      'notes': debt.notes,
    };
  }

  Map<String, Object?> _paymentToMap(String debtId, PaymentRecord payment) {
    return <String, Object?>{
      'id': payment.id,
      'debt_id': debtId,
      'amount': payment.amount,
      'date': payment.date.toIso8601String(),
      'notes': payment.notes,
    };
  }

  Map<String, List<PaymentRecord>> _groupPaymentsByDebtId(
    List<Map<String, Object?>> rows,
  ) {
    final groupedPayments = <String, List<PaymentRecord>>{};

    for (final row in rows) {
      final debtId = row['debt_id'] as String;
      final payment = PaymentRecord(
        id: row['id'] as String,
        amount: (row['amount'] as num).toDouble(),
        date: DateTime.parse(row['date'] as String),
        notes: row['notes'] as String? ?? '',
      );

      groupedPayments.putIfAbsent(debtId, () => <PaymentRecord>[]).add(payment);
    }

    return groupedPayments;
  }

  List<Debt> _sortDebts(List<Debt> debts) {
    final sortedDebts = List<Debt>.from(debts);

    // Unpaid records are more urgent, then the nearest due dates appear first.
    sortedDebts.sort((first, second) {
      if (first.isPaid != second.isPaid) {
        return first.isPaid ? 1 : -1;
      }

      return first.date.compareTo(second.date);
    });

    return sortedDebts;
  }
}
