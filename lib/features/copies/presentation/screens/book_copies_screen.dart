import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/book_copies_repository.dart';
import '../../domain/models/book_copy_model.dart';
import '../widgets/add_copy_sheet.dart';
import '../widgets/copy_card.dart';

enum CopyFilter { all, available, borrowed, newCopy, good, fair, damaged }

class BookCopiesScreen extends StatefulWidget {
  final BookCopiesRepository? repository;
  final VoidCallback? onToggleTheme;
  final bool isDarkMode;
  final VoidCallback? onOpenScanner;

  const BookCopiesScreen({
    super.key,
    this.repository,
    this.onToggleTheme,
    this.isDarkMode = false,
    this.onOpenScanner,
  });

  @override
  State<BookCopiesScreen> createState() => _BookCopiesScreenState();
}

class _BookCopiesScreenState extends State<BookCopiesScreen> {
  late final BookCopiesRepository _repository;
  final TextEditingController _searchController = TextEditingController();

  List<BookCopyItemModel> _copies = const [];
  List<BookOptionModel> _bookOptions = const [];
  CopyFilter _filter = CopyFilter.all;
  String _query = '';
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? BookCopiesRepository();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final results = await Future.wait([
      _repository.fetchCopies(),
      _repository.fetchBookOptions(),
    ]);
    if (!mounted) return;
    setState(() {
      _copies = results[0] as List<BookCopyItemModel>;
      _bookOptions = results[1] as List<BookOptionModel>;
      _isLoading = false;
    });
  }

  List<BookCopyItemModel> get _filteredCopies {
    final q = _query.trim().toLowerCase();
    return _copies.where((copy) {
      final matchesFilter = switch (_filter) {
        CopyFilter.all => true,
        CopyFilter.available => copy.isAvailable,
        CopyFilter.borrowed => copy.isBorrowed,
        CopyFilter.newCopy => copy.condition == 'new',
        CopyFilter.good => copy.condition == 'good',
        CopyFilter.fair => copy.condition == 'fair',
        CopyFilter.damaged => copy.condition == 'damaged',
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return copy.barcode.toLowerCase().contains(q) ||
          copy.bookTitle.toLowerCase().contains(q) ||
          copy.bookAuthors.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _handleAddCopy() async {
    if (_bookOptions.isEmpty) return;
    final request = await showAddCopySheet(context, books: _bookOptions);
    if (request == null || !mounted) return;

    setState(() => _isSaving = true);

    if (request.isBulk) {
      final created = await _repository.addBulkCopies(
        book: request.book,
        quantity: request.quantity,
        condition: request.condition,
      );
      if (!mounted) return;
      setState(() {
        _copies = [...created, ..._copies];
        _isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          content: Text(
            'Created ${created.length} copies of "${request.book.title}" (${created.first.barcode} ...)',
          ),
        ),
      );
    } else {
      final created = await _repository.addSingleCopy(
        book: request.book,
        condition: request.condition,
      );
      if (!mounted) return;
      setState(() {
        _copies = [created, ..._copies];
        _isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          content: Text(
            'Added copy ${created.barcode} for "${request.book.title}"',
          ),
        ),
      );
    }
  }

  Future<void> _handleViewBarcode(BookCopyItemModel copy) async {
    final code = await _repository.fetchBarcodeValue(copy);
    if (!mounted) return;
    showBarcodePreviewSheet(context, copy, code);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filtered = _filteredCopies;
    final availableCount = _copies.where((c) => c.isAvailable).length;
    final borrowedCount = _copies.where((c) => c.isBorrowed).length;
    final damagedCount = _copies.where((c) => c.isDamaged).length;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Book Copies',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            Text(
              'Manage physical copies & LIB barcodes',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: isDark
                    ? const Color(0xFF94A3B8)
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Open Barcode Scanner',
            onPressed:
                widget.onOpenScanner ??
                () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      content: const Text(
                        'Barcode Scanner (Task 5) will open here!',
                      ),
                    ),
                  );
                },
            icon: const Icon(Icons.qr_code_scanner_rounded),
          ),
          if (widget.onToggleTheme != null)
            IconButton(
              tooltip: widget.isDarkMode ? 'Light mode' : 'Dark mode',
              onPressed: widget.onToggleTheme,
              icon: Icon(
                widget.isDarkMode
                    ? Icons.light_mode_rounded
                    : Icons.dark_mode_outlined,
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Top compact stats strip + search + filter chips
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: Column(
              children: [
                Row(
                  children: [
                    _QuickStatChip(
                      label: 'Total',
                      count: _copies.length,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    _QuickStatChip(
                      label: 'Avail',
                      count: availableCount,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 8),
                    _QuickStatChip(
                      label: 'Out',
                      count: borrowedCount,
                      color: const Color(0xFFD97706),
                    ),
                    const SizedBox(width: 8),
                    _QuickStatChip(
                      label: 'Damaged',
                      count: damagedCount,
                      color: AppColors.error,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: 'Search LIB-barcode, book title, or author...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.close_rounded, size: 18),
                          )
                        : null,
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF1A1E2E)
                        : AppColors.surface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: isDark
                            ? const Color(0xFF2B3147)
                            : AppColors.borderFaint,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: isDark
                            ? const Color(0xFF2B3147)
                            : AppColors.borderFaint,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: CopyFilter.values.map((filter) {
                      final selected = _filter == filter;
                      final label = switch (filter) {
                        CopyFilter.all => 'All',
                        CopyFilter.available => 'Available',
                        CopyFilter.borrowed => 'Borrowed',
                        CopyFilter.newCopy => 'New',
                        CopyFilter.good => 'Good',
                        CopyFilter.fair => 'Fair',
                        CopyFilter.damaged => 'Damaged',
                      };
                      final isDamagedChip = filter == CopyFilter.damaged;

                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(
                            label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: selected
                                  ? Colors.white
                                  : (isDamagedChip
                                        ? AppColors.error
                                        : (isDark
                                              ? const Color(0xFFCBD5E1)
                                              : AppColors.text)),
                            ),
                          ),
                          selected: selected,
                          showCheckmark: false,
                          selectedColor: isDamagedChip
                              ? AppColors.error
                              : AppColors.primary,
                          backgroundColor: isDark
                              ? const Color(0xFF1A1E2E)
                              : AppColors.surface,
                          side: BorderSide(
                            color: selected
                                ? Colors.transparent
                                : (isDark
                                      ? const Color(0xFF2B3147)
                                      : AppColors.borderFaint),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          onSelected: (_) => setState(() => _filter = filter),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),

          if (_isSaving) const LinearProgressIndicator(minHeight: 2.5),

          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _loadData,
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : filtered.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(32),
                      children: [
                        Icon(
                          Icons.qr_code_2_rounded,
                          size: 42,
                          color: isDark
                              ? const Color(0xFF64748B)
                              : AppColors.textSecondary,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'No matching physical copies',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Try clearing filters or tap + Add Copy to create new copies.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final copy = filtered[index];
                        return CopyCard(
                          copy: copy,
                          onViewBarcode: () => _handleViewBarcode(copy),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add-copy-fab',
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        onPressed: _isSaving ? null : _handleAddCopy,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add Copy',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _QuickStatChip extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _QuickStatChip({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1E2E) : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? const Color(0xFF2B3147) : AppColors.borderFaint,
          ),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? const Color(0xFF94A3B8)
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
