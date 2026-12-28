import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_shadow.dart';
import '../../data/my_loans_repository.dart';
import '../../domain/models/my_loan_model.dart';
import '../widgets/loan_card.dart';

enum MyLoansTab { active, overdue, returned }

class MyLoansScreen extends StatefulWidget {
  final MyLoansRepository? repository;
  final VoidCallback? onToggleTheme;
  final bool isDarkMode;
  final VoidCallback? onBrowseBooks;
  final bool showBottomNav;

  const MyLoansScreen({
    super.key,
    this.repository,
    this.onToggleTheme,
    this.isDarkMode = false,
    this.onBrowseBooks,
    this.showBottomNav = false,
  });

  @override
  State<MyLoansScreen> createState() => _MyLoansScreenState();
}

class _MyLoansScreenState extends State<MyLoansScreen> {
  late final MyLoansRepository _repository;
  MyLoansTab _selectedTab = MyLoansTab.active;
  List<MyLoanModel> _allLoans = const [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? MyLoansRepository();
    _loadLoans();
  }

  Future<void> _loadLoans() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final loans = await _repository.fetchMyLoans();
      if (!mounted) return;
      setState(() {
        _allLoans = loans;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not load your loans. Please try again.';
        _isLoading = false;
      });
    }
  }

  List<MyLoanModel> get _activeLoans =>
      _allLoans.where((loan) => loan.isOngoing).toList();

  List<MyLoanModel> get _overdueLoans =>
      _allLoans.where((loan) => loan.isOverdue).toList();

  List<MyLoanModel> get _returnedLoans =>
      _allLoans.where((loan) => loan.isReturned).toList();

  List<MyLoanModel> get _visibleLoans {
    switch (_selectedTab) {
      case MyLoansTab.active:
        return _activeLoans;
      case MyLoansTab.overdue:
        return _overdueLoans;
      case MyLoansTab.returned:
        return _returnedLoans;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'My Loans',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            Text(
              'Track your borrowed books & due dates',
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
        onRefresh: _loadLoans,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            // Quick summary stat cards
            _SummaryStrip(
              activeCount: _activeLoans.length,
              overdueCount: _overdueLoans.length,
              returnedCount: _returnedLoans.length,
              selectedTab: _selectedTab,
              onSelectTab: (tab) => setState(() => _selectedTab = tab),
            ),
            const SizedBox(height: 14),

            // Overdue alert banner (shown whenever user has overdue books)
            if (!_isLoading && _overdueLoans.isNotEmpty) ...[
              _OverdueBanner(
                count: _overdueLoans.length,
                onViewOverdue: () =>
                    setState(() => _selectedTab = MyLoansTab.overdue),
              ),
              const SizedBox(height: 14),
            ],

            // Segmented pill tabs matching Figma design
            _SegmentedTabs(
              selectedTab: _selectedTab,
              activeCount: _activeLoans.length,
              overdueCount: _overdueLoans.length,
              returnedCount: _returnedLoans.length,
              onChanged: (tab) => setState(() => _selectedTab = tab),
            ),
            const SizedBox(height: 16),

            // Body content
            if (_isLoading)
              const _LoanSkeletonList()
            else if (_errorMessage != null)
              _ErrorCard(message: _errorMessage!, onRetry: _loadLoans)
            else if (_visibleLoans.isEmpty)
              _EmptyTabState(tab: _selectedTab)
            else
              ..._visibleLoans.map(
                (loan) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: LoanCard(loan: loan),
                ),
              ),

            const SizedBox(height: 10),

            // Figma "Ready for your next read?" CTA card
            _BrowseBooksCta(
              onPressed:
                  widget.onBrowseBooks ??
                  () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        content: const Text(
                          'Book Catalog will connect here once merged with Dara\'s branch.',
                        ),
                      ),
                    );
                  },
            ),
          ],
        ),
      ),
      bottomNavigationBar: widget.showBottomNav
          ? NavigationBar(
              selectedIndex: 2,
              height: 66,
              onDestinationSelected: (index) {
                if (index == 2) return;
                const labels = ['Home', 'Books', 'My Loans', 'AI', 'Profile'];
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    content: Text(
                      '${labels[index]} tab connects after team branches merge.',
                    ),
                  ),
                );
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Icons.menu_book_outlined),
                  selectedIcon: Icon(Icons.menu_book_rounded),
                  label: 'Books',
                ),
                NavigationDestination(
                  icon: Icon(Icons.bookmark_border_rounded),
                  selectedIcon: Icon(Icons.bookmark_rounded),
                  label: 'My Loans',
                ),
                NavigationDestination(
                  icon: Icon(Icons.auto_awesome_outlined),
                  selectedIcon: Icon(Icons.auto_awesome_rounded),
                  label: 'AI',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person_rounded),
                  label: 'Profile',
                ),
              ],
            )
          : null,
    );
  }
}

class _SummaryStrip extends StatelessWidget {
  final int activeCount;
  final int overdueCount;
  final int returnedCount;
  final MyLoansTab selectedTab;
  final ValueChanged<MyLoansTab> onSelectTab;

  const _SummaryStrip({
    required this.activeCount,
    required this.overdueCount,
    required this.returnedCount,
    required this.selectedTab,
    required this.onSelectTab,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatMiniCard(
            label: 'Active',
            value: activeCount.toString(),
            accent: AppColors.primary,
            icon: Icons.auto_stories_rounded,
            isSelected: selectedTab == MyLoansTab.active,
            onTap: () => onSelectTab(MyLoansTab.active),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatMiniCard(
            label: 'Overdue',
            value: overdueCount.toString(),
            accent: AppColors.error,
            icon: Icons.warning_amber_rounded,
            isSelected: selectedTab == MyLoansTab.overdue,
            onTap: () => onSelectTab(MyLoansTab.overdue),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatMiniCard(
            label: 'Returned',
            value: returnedCount.toString(),
            accent: AppColors.success,
            icon: Icons.check_circle_outline_rounded,
            isSelected: selectedTab == MyLoansTab.returned,
            onTap: () => onSelectTab(MyLoansTab.returned),
          ),
        ),
      ],
    );
  }
}

class _StatMiniCard extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _StatMiniCard({
    required this.label,
    required this.value,
    required this.accent,
    required this.icon,
    required this.isSelected,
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
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? accent.withValues(alpha: 0.7)
                  : (isDark ? const Color(0xFF2B3147) : AppColors.borderFaint),
              width: isSelected ? 1.5 : 1,
            ),
            boxShadow: isDark ? null : AppShadows.control,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: isDark ? 0.22 : 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, size: 15, color: accent),
                  ),
                  const Spacer(),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : AppColors.text,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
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

class _OverdueBanner extends StatelessWidget {
  final int count;
  final VoidCallback onViewOverdue;

  const _OverdueBanner({required this.count, required this.onViewOverdue});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
            Icons.error_outline_rounded,
            color: isDark ? const Color(0xFFFCA5A5) : AppColors.error,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'You have $count overdue ${count == 1 ? 'book' : 'books'}. Please return ${count == 1 ? 'it' : 'them'} to the library desk.',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                height: 1.3,
                color: isDark
                    ? const Color(0xFFFECACA)
                    : AppColors.onErrorSoft,
              ),
            ),
          ),
          const SizedBox(width: 6),
          TextButton(
            onPressed: onViewOverdue,
            style: TextButton.styleFrom(
              foregroundColor: isDark
                  ? const Color(0xFFFCA5A5)
                  : AppColors.error,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 32),
            ),
            child: const Text(
              'View',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentedTabs extends StatelessWidget {
  final MyLoansTab selectedTab;
  final int activeCount;
  final int overdueCount;
  final int returnedCount;
  final ValueChanged<MyLoansTab> onChanged;

  const _SegmentedTabs({
    required this.selectedTab,
    required this.activeCount,
    required this.overdueCount,
    required this.returnedCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF151929) : AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _TabPill(
            label: 'Active ($activeCount)',
            selected: selectedTab == MyLoansTab.active,
            onTap: () => onChanged(MyLoansTab.active),
          ),
          _TabPill(
            label: 'Overdue ($overdueCount)',
            selected: selectedTab == MyLoansTab.overdue,
            isAlert: overdueCount > 0,
            onTap: () => onChanged(MyLoansTab.overdue),
          ),
          _TabPill(
            label: 'Returned ($returnedCount)',
            selected: selectedTab == MyLoansTab.returned,
            onTap: () => onChanged(MyLoansTab.returned),
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  final String label;
  final bool selected;
  final bool isAlert;
  final VoidCallback onTap;

  const _TabPill({
    required this.label,
    required this.selected,
    this.isAlert = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? (isDark ? const Color(0xFF252C44) : AppColors.surface)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            boxShadow: selected && !isDark ? AppShadows.control : null,
          ),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected
                    ? (isAlert && !isDark
                          ? AppColors.error
                          : (isDark ? Colors.white : AppColors.primary))
                    : (isDark
                          ? const Color(0xFF94A3B8)
                          : AppColors.textSecondary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BrowseBooksCta extends StatelessWidget {
  final VoidCallback onPressed;

  const _BrowseBooksCta({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF1D2440), const Color(0xFF161B30)]
              : [
                  AppColors.primarySoft.withValues(alpha: 0.55),
                  AppColors.surface,
                ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF2E385C) : AppColors.borderFaint,
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: isDark ? 0.25 : 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.explore_outlined,
              color: AppColors.primary,
              size: 24,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Ready for your next read?',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : AppColors.text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Explore our catalog to borrow or check copy availability.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onPressed,
            icon: const Icon(Icons.menu_book_rounded, size: 18),
            label: const Text(
              'Browse books',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyTabState extends StatelessWidget {
  final MyLoansTab tab;

  const _EmptyTabState({required this.tab});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final (IconData icon, String title, String subtitle) = switch (tab) {
      MyLoansTab.active => (
        Icons.auto_stories_outlined,
        'No active loans',
        'Books you borrow from the library will show up here.',
      ),
      MyLoansTab.overdue => (
        Icons.celebration_outlined,
        'No overdue books!',
        'You\'re all caught up. Thanks for returning on time.',
      ),
      MyLoansTab.returned => (
        Icons.history_rounded,
        'No loan history yet',
        'Your returned books will be recorded here.',
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1E2E) : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF2B3147) : AppColors.borderFaint,
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: 38,
            color: isDark ? const Color(0xFF93C5FD) : AppColors.primary,
          ),
          const SizedBox(height: 10),
          Text(
            title,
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
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorCard({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.errorSoft.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Icon(Icons.wifi_off_rounded, color: AppColors.error, size: 32),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.onErrorSoft,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class _LoanSkeletonList extends StatelessWidget {
  const _LoanSkeletonList();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final boxColor = isDark
        ? const Color(0xFF252B42)
        : AppColors.progressTrack;

    return Column(
      children: List.generate(
        3,
        (_) => Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1A1E2E) : AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? const Color(0xFF2B3147) : AppColors.borderFaint,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 62,
                height: 88,
                decoration: BoxDecoration(
                  color: boxColor,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(height: 14, width: 150, color: boxColor),
                    const SizedBox(height: 8),
                    Container(height: 12, width: 100, color: boxColor),
                    const SizedBox(height: 14),
                    Container(height: 22, width: 120, color: boxColor),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
