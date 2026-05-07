import 'package:sqflite/sqflite.dart';
import 'package:viora/models/file_index_entry.dart';
import 'package:viora/services/file_index_database.dart';
import 'package:viora/services/file_text_normalizer.dart';

class FileIndexRepository {
  FileIndexRepository._();

  static final FileIndexRepository instance = FileIndexRepository._();

  Future<Database> get _db async => FileIndexDatabase.instance.database;

  Future<void> initialize() async {
    await _db;
    await _seedDummyDataIfEmpty();
  }

  Future<List<FileIndexEntry>> fetchAll() async {
    final db = await _db;
    final rows = await db.query('file_index');
    return rows.map(FileIndexEntry.fromMap).toList();
  }

  Future<void> upsert(FileIndexEntry entry) async {
    final db = await _db;
    await db.insert(
      'file_index',
      entry.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateLastOpened(int id, DateTime when) async {
    final db = await _db;
    await db.update(
      'file_index',
      {'last_opened': when.millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> _seedDummyDataIfEmpty() async {
    final db = await _db;
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM file_index'),
    );
    if ((count ?? 0) > 0) return;

    final dummyEntries = [
      _dummyEntry(
        originalName: 'Calculus Notes.pdf',
        path: '/storage/emulated/0/Documents/Calculus Notes.pdf',
        category: 'math',
      ),
      _dummyEntry(
        originalName: 'رياضة اساسيات.pdf',
        path: '/storage/emulated/0/Documents/رياضة اساسيات.pdf',
        category: 'math',
      ),
      _dummyEntry(
        originalName: 'Biology Summary.docx',
        path: '/storage/emulated/0/Documents/Biology Summary.docx',
        category: 'biology',
      ),
      _dummyEntry(
        originalName: 'Physics Chapter 2.txt',
        path: '/storage/emulated/0/Documents/Physics Chapter 2.txt',
        category: 'physics',
      ),
    ];

    for (final entry in dummyEntries) {
      await upsert(entry);
    }
  }

  FileIndexEntry _dummyEntry({
    required String originalName,
    required String path,
    String? category,
  }) {
    final normalizedName = FileTextNormalizer.normalize(originalName);
    final keywords = FileTextNormalizer.buildKeywords(
      originalName: originalName,
      category: category,
    );
    final extension = _extractExtension(originalName);
    return FileIndexEntry(
      originalName: originalName,
      normalizedName: normalizedName,
      path: path,
      extension: extension,
      keywords: keywords,
      category: category,
    );
  }

  String _extractExtension(String name) {
    final index = name.lastIndexOf('.');
    if (index <= 0 || index == name.length - 1) return '';
    return name.substring(index + 1).toLowerCase();
  }
}

