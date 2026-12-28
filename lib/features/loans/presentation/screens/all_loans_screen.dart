import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/loans_repository.dart';
import '../../domain/models/staff_loan_model.dart';
import '../widgets/staff_loan_card.dart';

enum StaffLoanFilter { all, borrowed, overdue, returned }

class AllLoansScreen extends StatefulWidget {
  final LoansRepository? repository;
  final VoidCallback? onToggleTheme;
  final bool isDarkMode;
  final VoidCallback? onOpenScanReturn;

  const AllLoansScreen({
    super.key,
    this.repository,
    this.onToggleTheme,
    this.isDarkMode = false,
    this.onOpenScanReturn,
  });

  @override
  State<AllLoansScreen> createState() => _AllLoansScreenState();
}

class _AllLoansScreenState extends State<AllLoansScreen> {
  late final LoansRepository _repository;
  final TextEditingController _searchController = TextEditingController();

  StaffLoanFilter _filter = StaffLoanFilter.all;
  String _query = '';
  List<StaffLoanModel> _loans = const [];
  bool _isLoading = true;
  int? _returningLoanId;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? LoansRepository();
    _loadLoans();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadLoans() async {
    setState(() => _isLoading = true);
    final items = await _repository.fetchLoans();
    if (!mounted) return;
    setState(() {
      _loans = items;
      _isLoading = false;
    });
  }

  List<StaffLoanModel> get _filteredLoans {
    final q = _query.trim().toLowerCase();
    return _loans.where((loan) {
      final matchesFilter = switch (_filter) {
        StaffLoanFilter.all => true,
        StaffLoanFilter.borrowed => loan.isBorrowed,
        StaffLoanFilter.overdue => loan.isOverdue,
        StaffLoanFilter.returned => loan.isReturned,
      };
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return loan.borrowerName.toLowerCase().contains(q) ||
          loan.borrowerEmail.toLowerCase().contains(q) ||
          loan.bookTitle.toLowerCase().contains(q) ||
          loan.barcode.toLowerCase().contains(q);
    }).toList();
  }

  int _countFor(StaffLoanFilter filter) {
    return switch (filter) {
      StaffLoanFilter.all => _loans.length,
      StaffLoanFilter.borrowed => _loans.where((l) => l.isBorrowed).length,
      StaffLoanFilter.overdue => _loans.where((l) => l.isOverdue).length,
      StaffLoanFilter.returned => _loans.where((l) => l.isReturned).length,
    };
  }

  Future<void> _confirmReturn(StaffLoanModel loan) async {
    String selectedCondition = loan.copyCondition;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      backgroundColor: isDark ? const Color(0xFF1A1E2E) : AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Confirm Book Return',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${loan.bookTitle} (${loan.barcode}) · ${loan.borrowerName}',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Copy condition on return',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: ['new', 'good', 'fair', 'damaged'].map((cond) {
                        final selected = selectedCondition == cond;
                        return ChoiceChip(
                          label: Text(
                            cond[0].toUpperCase() + cond.substring(1),
                          ),
                          selected: selected,
                          onSelected: (_) =>
                              setModalState(() => selectedCondition = cond),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(context).pop(false),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: () => Navigator.of(context).pop(true),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.onPrimary,
                              minimumSize: const Size(0, 48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              'Confirm Return',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _returningLoanId = loan.id);
    final updated = await _repository.markReturned(
      loan,
      condition: selectedCondition,
    );
    if (!mounted) return;

    setState(() {
      _loans = _loans.map((item) => item.id == loan.id ? updated : item).toList();
      _returningLoanId = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        content: Text(
          'Returned "${loan.bookTitle}" (${loan.barcode}) — condition: $selectedCondition',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filtered = _filteredLoans;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Circulation & Loans',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            Text(
              'Manage member checkouts & overdue returns',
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
            tooltip: 'Scan Return',
            onPressed:
                widget.onOpenScanReturn ??
                () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      content: const Text(
                        'Barcode Scanner screen (Task 5) will open here!',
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
          // Sticky search + status filter chips
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: 'Search member, book, or LIB-barcode...',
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
                    children: StaffLoanFilter.values.map((filter) {
                      final selected = _filter == filter;
                      final count = _countFor(filter);
                      final label = switch (filter) {
                        StaffLoanFilter.all => 'All ($count)',
                        StaffLoanFilter.borrowed => 'Borrowed ($count)',
                        StaffLoanFilter.overdue => 'Overdue ($count)',
                        StaffLoanFilter.returned => 'Returned ($count)',
                      };
                      final isOverdueChip =
                          filter == StaffLoanFilter.overdue && count > 0;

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
                                  : (isOverdueChip
                                        ? AppColors.error
                                        : (isDark
                                              ? const Color(0xFFCBD5E1)
                                              : AppColors.text)),
                            ),
                          ),
                          selected: selected,
                          showCheckmark: false,
                          selectedColor: isOverdueChip
                              ? AppColors.error
                              : AppColors.primary,
                          backgroundColor: isDark
                              ? const Color(0xFF1A1E2E)
                              : AppColors.surface,
                          side: BorderSide(
                            color: selected
                                ? Colors.transparent
                                : (isOverdueChip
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
              ],
            ),
          ),

          // Loan list
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _loadLoans,
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : filtered.isEmpty
                  ? _buildEmptyLoansView(isDark)
                  : ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 84),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final loan = filtered[index];
                        return StaffLoanCard(
                          loan: loan,
                          isReturning: _returningLoanId == loan.id,
                          onMarkReturned: loan.isReturned
                              ? null
                              : () => _confirmReturn(loan),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyLoansView(bool isDark) {
    final hasSearch = _query.trim().isNotEmpty;
    final (IconData icon, String title, String subtitle) = hasSearch
        ? (
            Icons.search_off_rounded,
            'No matching loans found',
            'Try a different search term or clear your status filter.',
          )
        : switch (_filter) {
            StaffLoanFilter.overdue => (
              Icons.celebration_outlined,
              'No overdue loans!',
              'All borrowed books are returned or on time.',
            ),
            StaffLoanFilter.borrowed => (
              Icons.menu_book_outlined,
              'No active borrowed loans',
              'New checkouts will appear here automatically.',
            ),
            StaffLoanFilter.returned => (
              Icons.history_rounded,
              'No returned loans yet',
              'Completed book returns will be listed here.',
            ),
            StaffLoanFilter.all => (
              Icons.assignment_outlined,
              'No loans recorded yet',
              'Scan a book barcode to issue your first loan.',
            ),
          };

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(32),
      children: [
        Icon(
          icon,
          size: 42,
          color: (!hasSearch && _filter == StaffLoanFilter.overdue)
              ? AppColors.success
              : (isDark ? const Color(0xFF64748B) : AppColors.textSecondary),
        ),
        const SizedBox(height: 10),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            color: isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
