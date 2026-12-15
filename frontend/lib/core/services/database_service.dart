import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import '../config/app_config.dart';

/// SQLite Database Service managing local schema, tables, and CRUD operations across Mobile, Desktop, and Web.
class DatabaseService {
  static DatabaseService? _instance;
  Database? _db;

  static const String databaseName = AppConfig.databaseName;
  static const int databaseVersion = 1;

  // Table names
  static const String tableUsers = 'users';
  static const String tableEntities = 'entities';

  /// Hashes a password with a deterministic per-user salt using SHA-256.
  /// In production, prefer bcrypt or Argon2 with a random salt stored alongside the hash.
  static String hashPassword(String password, String email) {
    final saltedInput = '$email:$password:${AppConfig.authSalt}';
    final bytes = utf8.encode(saltedInput);
    return sha256.convert(bytes).toString();
  }

  DatabaseService._([Database? db]) : _db = db;

  /// Singleton instance
  static DatabaseService get instance {
    _instance ??= DatabaseService._();
    return _instance!;
  }

  /// Initializer with custom database instance (used for testing or in-memory DB)
  factory DatabaseService.withDatabase(Database db) {
    _instance = DatabaseService._(db);
    return _instance!;
  }

  /// Get the active database instance, initializing if needed
  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDatabase();
    return _db!;
  }

  /// Resolves the proper persistent database storage path based on target platform
  Future<String> getDatabasePath() async {
    if (kIsWeb) {
      return databaseName;
    }

    String directoryPath;
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      final appDocDir = await getApplicationDocumentsDirectory();
      directoryPath = p.join(appDocDir.path, 'hex_flutter_template', 'databases');
    } else {
      directoryPath = await getDatabasesPath();
    }

    final directory = Directory(directoryPath);
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    return p.join(directoryPath, databaseName);
  }

  /// Initializes SQLite database across platforms (Mobile, Desktop, Web)
  Future<Database> _initDatabase() async {
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
      return await databaseFactory.openDatabase(
        databaseName,
        options: OpenDatabaseOptions(
          version: databaseVersion,
          onCreate: _onCreate,
          onUpgrade: _onUpgrade,
        ),
      );
    }

    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final path = await getDatabasePath();

    return await openDatabase(
      path,
      version: databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Creates default schema and seeds initial demo records upon database creation
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableUsers (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        email TEXT UNIQUE NOT NULL,
        password TEXT NOT NULL,
        token TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableEntities (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT,
        category TEXT,
        status TEXT,
        file_path TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    // Seed default admin user for out-of-the-box demo functionality.
    // Password is stored as SHA-256 hash (never plaintext).
    // Demo credentials: admin@example.com / Password123!
    const demoEmail = 'admin@example.com';
    await db.insert(tableUsers, {
      'id': 'user-1',
      'name': 'Demo User',
      'email': demoEmail,
      'password': hashPassword('Password123!', demoEmail),
      'token': 'mock-jwt-token-admin-12345',
      'created_at': DateTime.now().toIso8601String(),
    });

    // Seed initial sample entity
    await db.insert(tableEntities, {
      'id': 'entity-1',
      'title': 'Welcome to Hex Flutter Template',
      'description': 'This is a sample entity demonstrating clean architecture and SQLite persistence.',
      'category': 'Architecture',
      'status': 'Active',
      'file_path': null,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Handle database migrations if version is incremented
  }

  /// Helper CRUD methods
  Future<int> insert(String table, Map<String, dynamic> values) async {
    final db = await database;
    return await db.insert(
      table,
      values,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) async {
    final db = await database;
    return await db.query(
      table,
      distinct: distinct,
      columns: columns,
      where: where,
      whereArgs: whereArgs,
      groupBy: groupBy,
      having: having,
      orderBy: orderBy,
      limit: limit,
      offset: offset,
    );
  }

  Future<int> update(
    String table,
    Map<String, dynamic> values, {
    String? where,
    List<Object?>? whereArgs,
  }) async {
    final db = await database;
    return await db.update(
      table,
      values,
      where: where,
      whereArgs: whereArgs,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> delete(
    String table, {
    String? where,
    List<Object?>? whereArgs,
  }) async {
    final db = await database;
    return await db.delete(
      table,
      where: where,
      whereArgs: whereArgs,
    );
  }

  Future<List<Map<String, dynamic>>> rawQuery(String sql, [List<Object?>? arguments]) async {
    final db = await database;
    return await db.rawQuery(sql, arguments);
  }

  Future<void> close() async {
    if (_db != null) {
      await _db!.close();
      _db = null;
    }
  }
}
