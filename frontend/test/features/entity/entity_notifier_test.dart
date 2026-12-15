import 'package:flutter_riverpod/flutter_riverpod.dart';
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
  late ProviderContainer container;
  late EntityNotifier notifier;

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

    container = ProviderContainer(
      overrides: [
        entityRepositoryProvider.overrideWithValue(repository),
      ],
    );

    notifier = container.read(entityProvider.notifier);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  group('EntityNotifier State Management Tests', () {
    test('Create entity adds item to state and database', () async {
      expect(container.read(entityProvider).entities, isEmpty);

      final entity = EntityModel(
        id: 'ent-100',
        title: 'New Feature Proposal',
        category: 'Architecture',
        createdAt: DateTime.now(),
      );

      final success = await notifier.createEntity(entity);
      expect(success, isTrue);

      final state = container.read(entityProvider);
      expect(state.entities.length, equals(1));
      expect(state.entities.first.title, equals('New Feature Proposal'));
    });

    test('Update entity modifies item in provider state', () async {
      final entity = EntityModel(
        id: 'ent-200',
        title: 'Original Title',
        category: 'Business',
        createdAt: DateTime.now(),
      );

      await notifier.createEntity(entity);
      expect(container.read(entityProvider).entities.first.title, equals('Original Title'));

      final updated = entity.copyWith(title: 'Updated Title');
      final success = await notifier.updateEntity(updated);

      expect(success, isTrue);
      expect(container.read(entityProvider).entities.first.title, equals('Updated Title'));
    });

    test('Delete entity removes item from state', () async {
      final entity = EntityModel(
        id: 'ent-300',
        title: 'Temporary Item',
        createdAt: DateTime.now(),
      );

      await notifier.createEntity(entity);
      expect(container.read(entityProvider).entities.length, equals(1));

      final success = await notifier.deleteEntity('ent-300');
      expect(success, isTrue);
      expect(container.read(entityProvider).entities, isEmpty);
    });

    test('Search and category filtering updates entity list', () async {
      await notifier.createEntity(EntityModel(
        id: '1',
        title: 'Alpha Project',
        category: 'Development',
        createdAt: DateTime.now(),
      ));

      await notifier.createEntity(EntityModel(
        id: '2',
        title: 'Beta Testing',
        category: 'QA',
        createdAt: DateTime.now(),
      ));

      // 1. Search Query
      notifier.setSearchQuery('Beta');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(container.read(entityProvider).entities.length, equals(1));
      expect(container.read(entityProvider).entities.first.title, equals('Beta Testing'));

      // 2. Category Filter
      notifier.setSearchQuery('');
      notifier.setCategoryFilter('Development');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(container.read(entityProvider).entities.length, equals(1));
      expect(container.read(entityProvider).entities.first.title, equals('Alpha Project'));
    });
  });
}
