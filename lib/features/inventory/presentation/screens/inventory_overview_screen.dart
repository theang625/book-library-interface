import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_shadow.dart';
import '../../data/inventory_repository.dart';
import '../../domain/models/inventory_model.dart';
import '../widgets/inventory_book_card.dart';

enum InventoryFilter { all, lowStock, outOfStock, damaged }

class InventoryOverviewScreen extends StatefulWidget {
  final InventoryRepository? repository;
  final VoidCallback? onToggleTheme;
  final bool isDarkMode;

  const InventoryOverviewScreen({
    super.key,
    this.repository,
    this.onToggleTheme,
    this.isDarkMode = false,
  });

  @override
  State<InventoryOverviewScreen> createState() =>
      _InventoryOverviewScreenState();
}

class _InventoryOverviewScreenState extends State<InventoryOverviewScreen> {
  late final InventoryRepository _repository;
  final TextEditingController _searchController = TextEditingController();

  InventorySummaryModel? _summary;
  List<BookInventoryModel> _books = const [];
  InventoryFilter _filter = InventoryFilter.all;
  String _query = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? InventoryRepository();
    _loadInventory();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInventory() async {
    setState(() => _isLoading = true);
    final bundle = await _repository.fetchInventory();
    if (!mounted) return;
    setState(() {
      _summary = bundle.summary;
      _books = bundle.books;
      _isLoading = false;
    });
  }

  Future<void> _openBookDetail(BookInventoryModel book) async {
    final copies = await _repository.fetchBookCopies(book);
    if (!mounted) return;
    showBookInventoryDetailSheet(context, book, copies);
  }

  List<BookInventoryModel> get _filteredBooks {
    final q = _query.trim().toLowerCase();
    return _books.where((book) {
      final matchesFilter = switch (_filter) {
        InventoryFilter.all => true,
        InventoryFilter.lowStock => book.isLowStock,
        InventoryFilter.outOfStock => book.isOutOfStock,
        InventoryFilter.damaged => book.hasDamaged,
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return book.title.toLowerCase().contains(q) ||
          book.authors.toLowerCase().contains(q) ||
          book.categoryName.toLowerCase().contains(q) ||
          (book.isbn?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  int _countFor(InventoryFilter filter) {
    return switch (filter) {
      InventoryFilter.all => _books.length,
      InventoryFilter.lowStock => _books.where((b) => b.isLowStock).length,
      InventoryFilter.outOfStock => _books.where((b) => b.isOutOfStock).length,
      InventoryFilter.damaged => _books.where((b) => b.hasDamaged).length,
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final summary = _summary;
    final filtered = _filteredBooks;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Inventory Overview',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            Text(
              'Monitor stock health & copy conditions',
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
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadInventory,
        child: _isLoading || summary == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 92),
                children: [
                  // 2x2 KPI Summary Grid
                  _KpiGrid(
                    summary: summary,
                    onTapDamaged: () =>
                        setState(() => _filter = InventoryFilter.damaged),
                    onTapAll: () =>
                        setState(() => _filter = InventoryFilter.all),
                  ),
                  const SizedBox(height: 14),

                  // Condition Breakdown Card
                  _ConditionBreakdownCard(summary: summary),
                  const SizedBox(height: 14),

                  // Damaged Copy Alert Banner
                  if (summary.damagedCopies > 0) ...[
                    _DamagedAlertBanner(
                      damagedCount: summary.damagedCopies,
                      onReview: () =>
                          setState(() => _filter = InventoryFilter.damaged),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Search bar
                  TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value),
                    decoration: InputDecoration(
                      hintText: 'Search title, author, category, or ISBN...',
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

                  // Filter Chips
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: InventoryFilter.values.map((filter) {
                        final selected = _filter == filter;
                        final count = _countFor(filter);
                        final label = switch (filter) {
                          InventoryFilter.all => 'All Books ($count)',
                          InventoryFilter.lowStock => 'Low Stock ($count)',
                          InventoryFilter.outOfStock => 'Out of Stock ($count)',
                          InventoryFilter.damaged => 'Has Damaged ($count)',
                        };
                        final isAlertChip =
                            (filter == InventoryFilter.damaged ||
                                filter == InventoryFilter.outOfStock) &&
                            count > 0;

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
                                    : (isAlertChip
                                          ? AppColors.error
                                          : (isDark
                                                ? const Color(0xFFCBD5E1)
                                                : AppColors.text)),
                              ),
                            ),
                            selected: selected,
                            showCheckmark: false,
                            selectedColor: isAlertChip
                                ? AppColors.error
                                : AppColors.primary,
                            backgroundColor: isDark
                                ? const Color(0xFF1A1E2E)
                                : AppColors.surface,
                            side: BorderSide(
                              color: selected
                                  ? Colors.transparent
                                  : (isAlertChip
                                        ? AppColors.errorBorderSoft
                                        : (isDark
                                              ? const Color(0xFF2B3147)
                                              : AppColors.borderFaint)),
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
                  const SizedBox(height: 14),

                  // Per-book inventory list
                  if (filtered.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1A1E2E)
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF2B3147)
                              : AppColors.borderFaint,
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.inventory_2_outlined,
                            size: 38,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : AppColors.textSecondary,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'No books match this filter',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Try switching filters or clearing your search.',
                            style: TextStyle(
                              fontSize: 13,
                              color: isDark
                                  ? const Color(0xFF94A3B8)
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...filtered.map(
                      (book) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: InventoryBookCard(
                          book: book,
                          onTap: () => _openBookDetail(book),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  final InventorySummaryModel summary;
  final VoidCallback onTapAll;
  final VoidCallback onTapDamaged;

  const _KpiGrid({
    required this.summary,
    required this.onTapAll,
    required this.onTapDamaged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _KpiTile(
                title: 'Total Copies',
                value: summary.totalCopies.toString(),
                subtitle: '${summary.totalBooks} book titles',
                icon: Icons.library_books_rounded,
                accent: AppColors.primary,
                onTap: onTapAll,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _KpiTile(
                title: 'Available',
                value: summary.availableCopies.toString(),
                subtitle:
                    '${(summary.availabilityPercent * 100).round()}% in stock',
                icon: Icons.check_circle_outline_rounded,
                accent: AppColors.success,
                onTap: onTapAll,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _KpiTile(
                title: 'Borrowed',
                value: summary.borrowedCopies.toString(),
                subtitle: 'Currently checked out',
                icon: Icons.schedule_rounded,
                accent: const Color(0xFFD97706),
                onTap: onTapAll,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _KpiTile(
                title: 'Damaged',
                value: summary.damagedCopies.toString(),
                subtitle: 'Needs inspection',
                icon: Icons.report_problem_outlined,
                accent: AppColors.error,
                onTap: onTapDamaged,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _KpiTile extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  const _KpiTile({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? const Color(0xFF1A1E2E) : AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? const Color(0xFF2B3147) : AppColors.borderFaint,
            ),
            boxShadow: isDark ? null : AppShadows.control,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: isDark ? 0.24 : 0.12),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(icon, size: 17, color: accent),
                  ),
                  const Spacer(),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : AppColors.text,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : AppColors.text,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConditionBreakdownCard extends StatelessWidget {
  final InventorySummaryModel summary;

  const _ConditionBreakdownCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final total =
        summary.newCount +
        summary.goodCount +
        summary.fairCount +
        summary.damagedCopies;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1E2E) : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF2B3147) : AppColors.borderFaint,
        ),
        boxShadow: isDark ? null : AppShadows.control,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Copy Condition Health',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$total copies',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 8,
              child: Row(
                children: [
                  if (summary.newCount > 0)
                    Expanded(
                      flex: summary.newCount,
                      child: Container(color: const Color(0xFF2563EB)),
                    ),
                  if (summary.goodCount > 0)
                    Expanded(
                      flex: summary.goodCount,
                      child: Container(color: AppColors.success),
                    ),
                  if (summary.fairCount > 0)
                    Expanded(
                      flex: summary.fairCount,
                      child: Container(color: const Color(0xFFD97706)),
                    ),
                  if (summary.damagedCopies > 0)
                    Expanded(
                      flex: summary.damagedCopies,
                      child: Container(color: AppColors.error),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _LegendDot(
                color: const Color(0xFF2563EB),
                label: 'New (${summary.newCount})',
              ),
              _LegendDot(
                color: AppColors.success,
                label: 'Good (${summary.goodCount})',
              ),
              _LegendDot(
                color: const Color(0xFFD97706),
                label: 'Fair (${summary.fairCount})',
              ),
              _LegendDot(
                color: AppColors.error,
                label: 'Damaged (${summary.damagedCopies})',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: isDark ? const Color(0xFFCBD5E1) : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _DamagedAlertBanner extends StatelessWidget {
  final int damagedCount;
  final VoidCallback onReview;

  const _DamagedAlertBanner({
    required this.damagedCount,
    required this.onReview,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF451218) : AppColors.errorSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF991B1B) : AppColors.errorBorderSoft,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.build_circle_outlined,
            color: isDark ? const Color(0xFFFCA5A5) : AppColors.error,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$damagedCount physical ${damagedCount == 1 ? 'copy is' : 'copies are'} marked damaged and should be reviewed.',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? const Color(0xFFFECACA)
                    : AppColors.onErrorSoft,
              ),
            ),
          ),
          TextButton(
            onPressed: onReview,
            style: TextButton.styleFrom(
              foregroundColor: isDark
                  ? const Color(0xFFFCA5A5)
                  : AppColors.error,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 32),
            ),
            child: const Text(
              'Review',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
