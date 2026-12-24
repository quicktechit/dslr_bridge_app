import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';

/// Owns the SQLite connection and schema.
class DatabaseHelper {
  DatabaseHelper();

  static const String photosTable = 'photos';

  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    final path = p.join(dir, AppConstants.dbName);
    return openDatabase(
      path,
      version: 5,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE albums (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            date INTEGER NOT NULL,
            description TEXT,
            label TEXT,
            created_at INTEGER NOT NULL,
            code TEXT,
            remote_id TEXT,
            slug TEXT,
            venue TEXT,
            cover_thumbnail_url TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE $photosTable (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            file_name TEXT NOT NULL,
            local_path TEXT NOT NULL,
            thumbnail_path TEXT,
            file_size INTEGER NOT NULL,
            date_taken INTEGER NOT NULL,
            source TEXT NOT NULL,
            status TEXT NOT NULL,
            dedup_key TEXT NOT NULL,
            error_message TEXT,
            created_at INTEGER NOT NULL,
            album_id INTEGER,
            remote_id TEXT,
            remote_thumbnail_url TEXT,
            remote_preview_url TEXT,
            width INTEGER,
            height INTEGER,
            is_cover INTEGER,
            face_index_status TEXT,
            faces_detected INTEGER
          )
        ''');
        await db.execute(
          'CREATE UNIQUE INDEX idx_photos_dedup ON $photosTable(dedup_key)',
        );
        await db.execute(
          'CREATE INDEX idx_photos_status ON $photosTable(status)',
        );
        await db.execute(
          'CREATE INDEX idx_photos_album ON $photosTable(album_id)',
        );
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS albums (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL,
              date INTEGER NOT NULL,
              description TEXT,
              label TEXT,
              created_at INTEGER NOT NULL
            )
          ''');
          try {
            await db.execute('ALTER TABLE $photosTable ADD COLUMN album_id INTEGER');
          } catch (_) {}
          await db.execute(
            'CREATE INDEX IF NOT EXISTS idx_photos_album ON $photosTable(album_id)',
          );
        }
        if (oldVersion < 3) {
          try {
            await db.execute('ALTER TABLE albums ADD COLUMN code TEXT');
          } catch (_) {}
          try {
            await db.execute('ALTER TABLE albums ADD COLUMN remote_id TEXT');
          } catch (_) {}
          try {
            await db.execute('ALTER TABLE albums ADD COLUMN venue TEXT');
          } catch (_) {}
          try {
            await db.execute('ALTER TABLE albums ADD COLUMN cover_thumbnail_url TEXT');
          } catch (_) {}
        }
        if (oldVersion < 4) {
          try {
            await db.execute('ALTER TABLE $photosTable ADD COLUMN remote_id TEXT');
          } catch (_) {}
          try {
            await db.execute('ALTER TABLE $photosTable ADD COLUMN remote_thumbnail_url TEXT');
          } catch (_) {}
          try {
            await db.execute('ALTER TABLE $photosTable ADD COLUMN remote_preview_url TEXT');
          } catch (_) {}
          try {
            await db.execute('ALTER TABLE $photosTable ADD COLUMN width INTEGER');
          } catch (_) {}
          try {
            await db.execute('ALTER TABLE $photosTable ADD COLUMN height INTEGER');
          } catch (_) {}
          try {
            await db.execute('ALTER TABLE $photosTable ADD COLUMN is_cover INTEGER');
          } catch (_) {}
          try {
            await db.execute('ALTER TABLE $photosTable ADD COLUMN face_index_status TEXT');
          } catch (_) {}
          try {
            await db.execute('ALTER TABLE $photosTable ADD COLUMN faces_detected INTEGER');
          } catch (_) {}
        }
        if (oldVersion < 5) {
          try {
            await db.execute('ALTER TABLE albums ADD COLUMN slug TEXT');
          } catch (_) {}
        }
      },
    );
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
