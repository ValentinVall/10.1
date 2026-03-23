import '../models/book.dart';
import '../database/database_helper.dart';

class BookRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  // Insert a new book
  Future<int> insert(Book book) async {
    final db = await _dbHelper.database;
    return await db.insert('books', book.toMap());
  }

  // Get all books ordered by added date (newest first)
  Future<List<Book>> getAll() async {
    final db = await _dbHelper.database;
    final maps = await db.query('books', orderBy: 'addedDate DESC');
    return List.generate(maps.length, (i) => Book.fromMap(maps[i]));
  }

  // Search books by author
  Future<List<Book>> searchByAuthor(String author) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'books',
      where: 'author LIKE ?',
      whereArgs: ['%$author%'],
      orderBy: 'addedDate DESC',
    );
    return List.generate(maps.length, (i) => Book.fromMap(maps[i]));
  }

  // Get books by read status
  Future<List<Book>> getByReadStatus(bool isRead) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'books',
      where: 'isRead = ?',
      whereArgs: [isRead ? 1 : 0],
      orderBy: 'addedDate DESC',
    );
    return List.generate(maps.length, (i) => Book.fromMap(maps[i]));
  }

  // Get books by genre
  Future<List<Book>> getByGenre(String genre) async {
    final db = await _dbHelper.database;
    final maps = await db.query(
      'books',
      where: 'genre = ?',
      whereArgs: [genre],
      orderBy: 'addedDate DESC',
    );
    return List.generate(maps.length, (i) => Book.fromMap(maps[i]));
  }

  // Update book read status
  Future<int> updateReadStatus(int id, bool isRead) async {
    final db = await _dbHelper.database;
    return await db.update(
      'books',
      {'isRead': isRead ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Update entire book
  Future<int> update(Book book) async {
    final db = await _dbHelper.database;
    return await db.update(
      'books',
      book.toMap(),
      where: 'id = ?',
      whereArgs: [book.id],
    );
  }

  // Delete a book
  Future<int> delete(int id) async {
    final db = await _dbHelper.database;
    return await db.delete(
      'books',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Get statistics
  Future<Map<String, int>> getStatistics() async {
    final db = await _dbHelper.database;

    final totalResult = await db.rawQuery('SELECT COUNT(*) as count FROM books');
    final total = (totalResult.isNotEmpty) ? totalResult[0]['count'] as int : 0;

    final readResult = await db
        .rawQuery('SELECT COUNT(*) as count FROM books WHERE isRead = 1');
    final read = (readResult.isNotEmpty) ? readResult[0]['count'] as int : 0;

    final unread = total - read;

    return {
      'total': total,
      'read': read,
      'unread': unread,
    };
  }

  // Get all unique genres
  Future<List<String>> getAllGenres() async {
    final db = await _dbHelper.database;
    final results = await db.rawQuery(
      'SELECT DISTINCT genre FROM books ORDER BY genre',
    );
    return results.map((map) => map['genre'] as String).toList();
  }
}
