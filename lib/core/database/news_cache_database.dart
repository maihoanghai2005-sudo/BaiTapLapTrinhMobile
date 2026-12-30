import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Dữ liệu đọc lại từ bảng SQLite khi ngoại tuyến.
class CachedNewsSnapshot {
  const CachedNewsSnapshot({
    required this.items,
    required this.updatedAt,
  });

  final List<Map<String, dynamic>> items;
  final DateTime? updatedAt;

  bool get hasData => items.isNotEmpty;
}

/// Giao diện lưu trữ cache tin tức ngoại tuyến.
abstract class NewsCacheStore {
  Future<void> saveFirstPageNews(
    List<Map<String, dynamic>> items,
    DateTime updatedAt,
  );
  Future<CachedNewsSnapshot> loadCachedNews();
  Future<void> clearAll();
  Future<void> close();
}

/// Lớp quản lý SQLite cache cho trang đầu danh sách tin tức.
class NewsCacheDatabase implements NewsCacheStore {
  NewsCacheDatabase({this.databasePathOverride});

  /// Dùng khi kiểm thử tự động (ví dụ `inMemoryDatabasePath`).
  final String? databasePathOverride;

  static const _dbName = 'ehutech_offline_cache.db';
  static const _dbVersion = 1;
  static const _newsTable = 'cached_news';
  static const _metaTable = 'cache_meta';
  static const _newsUpdatedAtKey = 'news_first_page_updated_at';

  Database? _db;

  Future<Database> _open() async {
    if (_db != null && _db!.isOpen) {
      return _db!;
    }

    final dbPath = databasePathOverride ?? p.join(await getDatabasesPath(), _dbName);
    _db = await openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_newsTable (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            summary TEXT NOT NULL,
            category TEXT NOT NULL,
            image_url TEXT NOT NULL,
            article_url TEXT NOT NULL,
            published_at TEXT NOT NULL,
            sort_order INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE $_metaTable (
            meta_key TEXT PRIMARY KEY,
            meta_value TEXT NOT NULL
          )
        ''');
      },
    );
    return _db!;
  }

  /// Lưu trang đầu tiên của danh sách tin tức vào SQLite kèm mốc thời gian cập nhật.
  @override
  Future<void> saveFirstPageNews(
    List<Map<String, dynamic>> items,
    DateTime updatedAt,
  ) async {
    final db = await _open();
    await db.transaction((txn) async {
      await txn.delete(_newsTable);
      for (var i = 0; i < items.length; i++) {
        final item = items[i];
        await txn.insert(
          _newsTable,
          {
            'id': item['id'] as String,
            'title': item['title'] as String,
            'summary': item['summary'] as String,
            'category': item['category'] as String,
            'image_url': item['imageUrl'] as String,
            'article_url': item['articleUrl'] as String,
            'published_at': item['publishedAt'] as String,
            'sort_order': i,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      await txn.insert(
        _metaTable,
        {
          'meta_key': _newsUpdatedAtKey,
          'meta_value': updatedAt.toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  /// Đọc danh sách tin đã lưu cùng thời điểm cập nhật gần nhất.
  @override
  Future<CachedNewsSnapshot> loadCachedNews() async {
    final db = await _open();
    final rows = await db.query(_newsTable, orderBy: 'sort_order ASC');
    final metaRows = await db.query(
      _metaTable,
      where: 'meta_key = ?',
      whereArgs: [_newsUpdatedAtKey],
      limit: 1,
    );

    DateTime? updatedAt;
    if (metaRows.isNotEmpty) {
      updatedAt = DateTime.tryParse(metaRows.first['meta_value'] as String);
    }

    final items = rows
        .map(
          (row) => <String, dynamic>{
            'id': row['id'] as String,
            'title': row['title'] as String,
            'summary': row['summary'] as String,
            'category': row['category'] as String,
            'imageUrl': row['image_url'] as String,
            'articleUrl': row['article_url'] as String,
            'publishedAt': row['published_at'] as String,
          },
        )
        .toList();

    return CachedNewsSnapshot(items: items, updatedAt: updatedAt);
  }

  /// Xóa sạch dữ liệu cache khi người dùng đăng xuất.
  @override
  Future<void> clearAll() async {
    final db = await _open();
    await db.transaction((txn) async {
      await txn.delete(_newsTable);
      await txn.delete(_metaTable);
    });
  }

  @override
  Future<void> close() async {
    final db = _db;
    _db = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }
}
