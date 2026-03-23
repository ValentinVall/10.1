import 'package:flutter/material.dart';
import '../models/book.dart';
import '../repositories/book_repository.dart';
import 'add_book_screen.dart';
import 'book_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final BookRepository _repository = BookRepository();
  late Future<List<Book>> _books;
  String _filterType = 'all'; // all, read, unread
  String _searchQuery = '';
  String? _selectedGenre;
  List<String> _genres = [];

  @override
  void initState() {
    super.initState();
    _loadBooks();
    _loadGenres();
  }

  void _loadBooks() {
    setState(() {
      if (_searchQuery.isNotEmpty) {
        _books = _repository.searchByAuthor(_searchQuery);
      } else if (_filterType == 'read') {
        _books = _repository.getByReadStatus(true);
      } else if (_filterType == 'unread') {
        _books = _repository.getByReadStatus(false);
      } else if (_selectedGenre != null) {
        _books = _repository.getByGenre(_selectedGenre!);
      } else {
        _books = _repository.getAll();
      }
    });
  }

  void _loadGenres() async {
    final genres = await _repository.getAllGenres();
    setState(() {
      _genres = genres;
    });
  }

  void _onAddBookPressed() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AddBookScreen()),
    );

    if (result == true) {
      _loadBooks();
    }
  }

  void _onBookTap(Book book) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BookDetailScreen(book: book),
      ),
    );

    if (result == true) {
      _loadBooks();
    }
  }

  void _toggleReadStatus(Book book) async {
    await _repository.updateReadStatus(book.id!, !book.isRead);
    _loadBooks();
  }

  void _deleteBook(int id) async {
    await _repository.delete(id);
    _loadBooks();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Book deleted')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Book Library'),
        centerTitle: true,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Search and Filter Section
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              children: [
                // Search field
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Search by author...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                  ),
                  onChanged: (value) {
                    _searchQuery = value;
                    _loadBooks();
                  },
                ),
                const SizedBox(height: 8),
                // Filter chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        label: const Text('All'),
                        selected: _filterType == 'all' && _selectedGenre == null,
                        onSelected: (selected) {
                          setState(() {
                            _filterType = 'all';
                            _selectedGenre = null;
                          });
                          _loadBooks();
                        },
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: const Text('Read'),
                        selected: _filterType == 'read',
                        onSelected: (selected) {
                          setState(() {
                            _filterType = 'read';
                            _selectedGenre = null;
                          });
                          _loadBooks();
                        },
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: const Text('Unread'),
                        selected: _filterType == 'unread',
                        onSelected: (selected) {
                          setState(() {
                            _filterType = 'unread';
                            _selectedGenre = null;
                          });
                          _loadBooks();
                        },
                      ),
                      const SizedBox(width: 8),
                      if (_genres.isNotEmpty)
                        DropdownButton<String?>(
                          value: _selectedGenre,
                          hint: const Text('Genre'),
                          items: [
                            const DropdownMenuItem(
                              value: null,
                              child: Text('All Genres'),
                            ),
                            ..._genres.map((genre) {
                              return DropdownMenuItem(
                                value: genre,
                                child: Text(genre),
                              );
                            }),
                          ],
                          onChanged: (value) {
                            setState(() {
                              _selectedGenre = value;
                              _filterType = 'all';
                            });
                            _loadBooks();
                          },
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Statistics Section
          FutureBuilder<Map<String, int>>(
            future: _repository.getStatistics(),
            builder: (context, snapshot) {
              if (snapshot.hasData) {
                final stats = snapshot.data!;
                return Container(
                  color: Colors.blue.shade50,
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _StatisticItem(
                        label: 'Total',
                        value: stats['total'].toString(),
                        color: Colors.blue,
                      ),
                      _StatisticItem(
                        label: 'Read',
                        value: stats['read'].toString(),
                        color: Colors.green,
                      ),
                      _StatisticItem(
                        label: 'Unread',
                        value: stats['unread'].toString(),
                        color: Colors.orange,
                      ),
                    ],
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
          // Books List
          Expanded(
            child: FutureBuilder<List<Book>>(
              future: _books,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(
                    child: Text('No books found'),
                  );
                }

                final books = snapshot.data!;

                return ListView.builder(
                  itemCount: books.length,
                  itemBuilder: (context, index) {
                    final book = books[index];
                    return BookListItem(
                      book: book,
                      onTap: () => _onBookTap(book),
                      onToggleRead: () => _toggleReadStatus(book),
                      onDelete: () => _deleteBook(book.id!),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _onAddBookPressed,
        tooltip: 'Add Book',
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _StatisticItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatisticItem({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }
}

class BookListItem extends StatelessWidget {
  final Book book;
  final VoidCallback onTap;
  final VoidCallback onToggleRead;
  final VoidCallback onDelete;

  const BookListItem({
    Key? key,
    required this.book,
    required this.onTap,
    required this.onToggleRead,
    required this.onDelete,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        title: Text(book.title),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('By ${book.author}'),
            const SizedBox(height: 4),
            Text(
              '${book.pages} pages • ${book.genre}',
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(
              book.isRead ? '✓ Read' : 'Unread',
              style: TextStyle(
                fontSize: 12,
                color: book.isRead ? Colors.green : Colors.orange,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        trailing: PopupMenuButton(
          itemBuilder: (context) => [
            PopupMenuItem(
              child: const Text('Toggle Read Status'),
              onTap: onToggleRead,
            ),
            PopupMenuItem(
              child: const Text('Edit'),
              onTap: onTap,
            ),
            PopupMenuItem(
              child: const Text('Delete'),
              onTap: onDelete,
            ),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
