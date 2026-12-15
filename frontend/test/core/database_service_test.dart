import 'package:flutter_test/flutter_test.dart';
import 'package:hex_erp/core/services/database_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Database db;
  late DatabaseService dbService;

  setUp(() async {
    db = await databaseFactory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE ${DatabaseService.tableUsers} (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              email TEXT UNIQUE NOT NULL,
              password TEXT NOT NULL,
              token TEXT,
              created_at TEXT NOT NULL
            )
          ''');

          await db.execute('''
            CREATE TABLE ${DatabaseService.tableEntities} (
              id TEXT PRIMARY KEY,
              title TEXT NOT NULL,
              description TEXT,
              category TEXT,
              status TEXT,
              file_path TEXT,
              created_at TEXT NOT NULL
            )
          ''');
        },
      ),
    );

    dbService = DatabaseService.withDatabase(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('DatabaseService SQLite Tests', () {
    test('Insert and query user record', () async {
      await dbService.insert(DatabaseService.tableUsers, {
        'id': 'user-100',
        'name': 'Test User',
        'email': 'user100@example.com',
        'password': 'Password123!',
        'token': 'tok-100',
        'created_at': DateTime.now().toIso8601String(),
      });

      final rows = await dbService.query(
        DatabaseService.tableUsers,
        where: 'id = ?',
        whereArgs: ['user-100'],
      );

      expect(rows.length, equals(1));
      expect(rows.first['name'], equals('Test User'));
      expect(rows.first['email'], equals('user100@example.com'));
    });

    test('Insert, update, and delete entity record', () async {
      final now = DateTime.now().toIso8601String();

      // 1. Insert
      await dbService.insert(DatabaseService.tableEntities, {
        'id': 'ent-1',
        'title': 'Initial Title',
        'description': 'Initial Desc',
        'category': 'Architecture',
        'status': 'Active',
        'file_path': null,
        'created_at': now,
      });

      var rows = await dbService.query(DatabaseService.tableEntities, where: 'id = ?', whereArgs: ['ent-1']);
      expect(rows.length, equals(1));
      expect(rows.first['title'], equals('Initial Title'));

      // 2. Update
      await dbService.update(
        DatabaseService.tableEntities,
        {'title': 'Updated Title', 'status': 'Archived'},
        where: 'id = ?',
        whereArgs: ['ent-1'],
      );

      rows = await dbService.query(DatabaseService.tableEntities, where: 'id = ?', whereArgs: ['ent-1']);
      expect(rows.first['title'], equals('Updated Title'));
      expect(rows.first['status'], equals('Archived'));

      // 3. Delete
      await dbService.delete(DatabaseService.tableEntities, where: 'id = ?', whereArgs: ['ent-1']);
      rows = await dbService.query(DatabaseService.tableEntities, where: 'id = ?', whereArgs: ['ent-1']);
      expect(rows.isEmpty, isTrue);
    });

    test('Raw query count execution', () async {
      final now = DateTime.now().toIso8601String();
      await dbService.insert(DatabaseService.tableEntities, {
        'id': 'e1',
        'title': 'E1',
        'created_at': now,
      });
      await dbService.insert(DatabaseService.tableEntities, {
        'id': 'e2',
        'title': 'E2',
        'created_at': now,
      });

      final result = await dbService.rawQuery('SELECT COUNT(*) as count FROM ${DatabaseService.tableEntities}');
      expect(result.first['count'], equals(2));
    });
  });
}
