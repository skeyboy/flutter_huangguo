/// hg_database：SQLite 本地影视互动数据库与匿名账号仓储。
library hg_database;

export 'src/database.dart' show AppDatabase;
export 'src/database_storage.dart'
    show
        LibraryDatabaseLocation,
        LibraryDatabaseLocationKind,
        externalHiddenDatabaseDirectory,
        externalHiddenDatabasePath,
        libraryDatabaseDocumentsDirectoryName,
        libraryDatabaseFileName,
        libraryDatabaseHiddenDirectoryName,
        resolveLibraryDatabaseLocation;
export 'src/di.dart' show configureDatabaseDependencies;
export 'src/models.dart' show LibraryItem, LibraryKind, PendingMutation;
export 'src/repository.dart' show LocalLibraryRepository;
