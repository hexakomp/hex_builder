import 'package:flutter_test/flutter_test.dart';
import 'package:hex_erp/core/services/database_service.dart';
import 'package:hex_erp/features/entity/entity.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Database db;
  late DatabaseService dbService;
  late EntityRepository repository;

  setUp(() async {
    db = await databaseFactory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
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
    repository = EntityRepository(dbService: dbService);
  });

  tearDown(() async {
    await db.close();
  });

  group('EntityRepository SQLite Tests', () {
    test('Create and getById entity', () async {
      final entity = EntityModel(
        id: 'e-1',
        title: 'Clean Architecture Guide',
        description: 'Comprehensive overview of layered design',
        category: 'Architecture',
        entityStatus: EntityStatus.active,
        filePath: '/storage/guide.pdf',
        createdAt: DateTime.now(),
      );

      final saved = await repository.create(entity);
      expect(saved.id, equals('e-1'));

      final retrieved = await repository.getById('e-1');
      expect(retrieved.title, equals('Clean Architecture Guide'));
      expect(retrieved.category, equals('Architecture'));
      expect(retrieved.filePath, equals('/storage/guide.pdf'));
    });

    test('Fetch list with category and search query filtering', () async {
      final now = DateTime.now();

      await repository.create(EntityModel(
        id: '1',
        title: 'Flutter Widgets 101',
        description: 'Buttons and Text inputs',
        category: 'Technology',
        createdAt: now,
      ));

      await repository.create(EntityModel(
        id: '2',
        title: 'SQLite Database Mastery',
        description: 'Local persistence and schema management',
        category: 'Technology',
        createdAt: now,
      ));

      await repository.create(EntityModel(
        id: '3',
        title: 'Design System in Figma',
        description: 'Color tokens and typography',
        category: 'Design',
        createdAt: now,
      ));

      // 1. All items
      final all = await repository.fetchList();
      expect(all.length, equals(3));

      // 2. Filter by Category
      final designItems = await repository.fetchList(category: 'Design');
      expect(designItems.length, equals(1));
      expect(designItems.first.title, equals('Design System in Figma'));

      // 3. Filter by Search Query
      final searchResults = await repository.fetchList(searchQuery: 'persistence');
      expect(searchResults.length, equals(1));
      expect(searchResults.first.title, equals('SQLite Database Mastery'));
    });

    test('Update and Delete entity', () async {
      final original = await repository.create(EntityModel(
        id: 'up-1',
        title: 'Old Title',
        description: 'Old Desc',
        entityStatus: EntityStatus.draft,
        createdAt: DateTime.now(),
      ));

      // Update
      final updated = original.copyWith(title: 'New Title', entityStatus: EntityStatus.active);
      await repository.update(updated);

      final fetched = await repository.getById('up-1');
      expect(fetched.title, equals('New Title'));
      expect(fetched.status, equals('Active'));
      expect(fetched.entityStatus, equals(EntityStatus.active));

      // Delete
      await repository.delete('up-1');
      expect(() => repository.getById('up-1'), throwsException);
    });


    test('Count total entities', () async {
      expect(await repository.count(), equals(0));

      await repository.create(EntityModel(id: 'c1', title: 'C1', createdAt: DateTime.now()));
      await repository.create(EntityModel(id: 'c2', title: 'C2', createdAt: DateTime.now()));

      expect(await repository.count(), equals(2));
    });
  });
}
