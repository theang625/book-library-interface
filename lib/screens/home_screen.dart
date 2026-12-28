import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/api/dio_client.dart';
import '../core/router/role_guard.dart';
import '../core/storage/token_storage.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_shadow.dart';
import '../core/theme/theme_provider.dart';
import '../features/ai_assistant/presentation/screens/ai_assistant_screen.dart';
import '../features/auth/widgets/login_header.dart';
import '../features/catalog/presentation/screens/book_catalog_screen.dart';
import '../features/controllers/profile_controller.dart';
import '../features/dashboard/presentation/widgets/staff_dashboard_view.dart';
import '../features/loans/data/loans_repository.dart';
import '../features/loans/presentation/screens/all_loans_screen.dart';
import '../features/my_loans/data/my_loans_repository.dart';
import '../features/my_loans/domain/models/my_loan_model.dart';
import '../features/my_loans/presentation/screens/my_loans_screen.dart';
import '../features/scanner/data/circulation_repository.dart';
import '../features/scanner/presentation/screens/barcode_scanner_screen.dart';
import '../features/users_roles/presentation/screens/users_screen.dart';
import '../shared/widgets/status_badge.dart';
import 'settings_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({
    super.key,
    this.onToggleTheme,
    this.onBrowseBooks,
    this.onViewLoans,
    this.onAskAi,
  });

  final VoidCallback? onToggleTheme;
  final VoidCallback? onBrowseBooks;
  final VoidCallback? onViewLoans;
  final VoidCallback? onAskAi;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentIndex = 0;
  final _profileController = ProfileController();
  late final MyLoansRepository _myLoansRepository;
  List<MyLoanModel> _recentLoans = const [];
  bool _isLoadingLoans = true;
  String? _loansError;

  @override
  void initState() {
    super.initState();
    _myLoansRepository = MyLoansRepository(dio: DioClient.instance.dio);
    _loadHomeData();
  }

  Future<void> _loadHomeData() async {
    setState(() {
      _isLoadingLoans = true;
      _loansError = null;
    });

    await _profileController.refreshProfile();

    try {
      final loans = await _myLoansRepository.fetchMyLoans();
      if (!mounted) return;
      final ongoing = loans.where((l) => l.isOngoing).toList();
      _profileController.setActiveLoansCount(ongoing.length);
      setState(() {
        _recentLoans = ongoing.take(3).toList();
        _isLoadingLoans = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loansError = 'Could not load loans from server.';
        _isLoadingLoans = false;
      });
    }
  }

  @override
  void dispose() {
    _profileController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final role = TokenStorage.instance.currentUser?.role ??
        ref.watch(currentUserRoleProvider);

    if (role == UserRole.admin) {
      return _buildAdminScaffold();
    }
    if (role == UserRole.librarian) {
      return _buildLibrarianScaffold();
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: IndexedStack(
          index: _currentIndex,
          children: [
            _buildHomeContent(textTheme),
            const BookCatalogScreen(),
            MyLoansScreen(
              repository: _myLoansRepository,
              onBrowseBooks: () => setState(() => _currentIndex = 1),
            ),
            const AiAssistantScreen(),
            _buildProfileContent(textTheme),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        indicatorColor: AppColors.primarySoft,
        elevation: 0,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded, color: AppColors.primary),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded, color: AppColors.primary),
            label: 'Books',
          ),
          NavigationDestination(
            icon: Icon(Icons.collections_bookmark_outlined),
            selectedIcon: Icon(Icons.collections_bookmark_rounded, color: AppColors.primary),
            label: 'My Loans',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome_rounded, color: AppColors.primary),
            label: 'AI',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded, color: AppColors.primary),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildLibrarianScaffold() {
    final safeIndex = _currentIndex.clamp(0, 4);
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: safeIndex,
          children: [
            StaffDashboardView(
              onBorrowTap: () => setState(() => _currentIndex = 2),
              onReturnTap: () => setState(() => _currentIndex = 2),
              onOverdueTap: () => setState(() => _currentIndex = 3),
              onToggleTheme: widget.onToggleTheme ??
                  () => ref.read(themeModeProvider.notifier).toggle(),
            ),
            const BookCatalogScreen(),
            BarcodeScannerScreen(
              repository: ref.read(circulationRepositoryProvider),
            ),
            AllLoansScreen(
              repository: ref.read(loansRepositoryProvider),
              onOpenScanReturn: () => setState(() => _currentIndex = 2),
            ),
            _buildStaffMoreMenu(isAdmin: false),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded),
            label: 'Catalog',
          ),
          NavigationDestination(
            icon: Icon(Icons.qr_code_scanner_rounded),
            selectedIcon: Icon(Icons.qr_code_scanner_rounded),
            label: 'Scan',
          ),
          NavigationDestination(
            icon: Icon(Icons.swap_horiz_rounded),
            selectedIcon: Icon(Icons.swap_horiz_rounded),
            label: 'Loans',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'More',
          ),
        ],
      ),
    );
  }

  Widget _buildAdminScaffold() {
    final safeIndex = _currentIndex.clamp(0, 4);
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: safeIndex,
          children: [
            StaffDashboardView(
              onBorrowTap: () => context.push('/scanner'),
              onReturnTap: () => context.push('/scanner'),
              onOverdueTap: () => setState(() => _currentIndex = 2),
              onToggleTheme: widget.onToggleTheme ??
                  () => ref.read(themeModeProvider.notifier).toggle(),
            ),
            const BookCatalogScreen(),
            AllLoansScreen(
              repository: ref.read(loansRepositoryProvider),
              onOpenScanReturn: () => context.push('/scanner'),
            ),
            UsersScreen(onOpenRoles: () => context.push('/roles')),
            _buildStaffMoreMenu(isAdmin: true),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded),
            label: 'Catalog',
          ),
          NavigationDestination(
            icon: Icon(Icons.swap_horiz_rounded),
            selectedIcon: Icon(Icons.swap_horiz_rounded),
            label: 'Loans',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline_rounded),
            selectedIcon: Icon(Icons.people_rounded),
            label: 'Users',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'More',
          ),
        ],
      ),
    );
  }

  Widget _buildStaffMoreMenu({required bool isAdmin}) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          isAdmin ? 'Admin Tools' : 'Librarian Tools',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.inventory_2_outlined),
                title: const Text('Inventory Overview'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/inventory'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.qr_code_2_rounded),
                title: const Text('Book Copies & Barcodes'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/copies'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.category_outlined),
                title: const Text('Categories Management'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/categories'),
              ),
              if (!isAdmin) ...[
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.people_outline_rounded),
                  title: const Text('Members Directory'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/users'),
                ),
              ],
              if (isAdmin) ...[
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.admin_panel_settings_outlined),
                  title: const Text('Roles & Permissions'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/roles'),
                ),
              ],
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.auto_awesome_outlined),
                title: const Text('AI Assistant'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/ai-assistant'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.person_outline_rounded),
                title: const Text('Edit Profile'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/edit-profile'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.settings_outlined),
                title: const Text('Settings'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/settings'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHomeContent(TextTheme textTheme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LoginHeader(onToggleTheme: widget.onToggleTheme),
          const SizedBox(height: 28),

          // Greeting
          Text(
            'Welcome back, ${TokenStorage.instance.currentUser?.name ?? "HelloGuys"}',
            style: textTheme.titleLarge?.copyWith(
              fontSize: 26,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Find books and keep track of your loans.',
            style: textTheme.bodyMedium?.copyWith(
              fontSize: 14.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 24),

          // Banner Card: Find your next read
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Find your next read',
                            style: textTheme.titleLarge?.copyWith(
                              fontSize: 20,
                              color: AppColors.text,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Search by title, author, or ISBN.',
                            style: textTheme.bodyMedium?.copyWith(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.menu_book_rounded,
                        color: AppColors.primary,
                        size: 22,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: widget.onBrowseBooks ??
                      () => setState(() => _currentIndex = 1),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: textTheme.titleSmall?.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: const Text('Browse books'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          // Section Header: My loans
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'My loans',
                style: textTheme.titleMedium?.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              TextButton(
                onPressed: widget.onViewLoans ??
                    () => setState(() => _currentIndex = 2),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  textStyle: textTheme.titleSmall?.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: const Text('View all'),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Loans Card Container
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.borderFaint),
              boxShadow: AppShadows.card,
            ),
            child: _isLoadingLoans
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : _loansError != null
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _loansError!,
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _loadHomeData,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : _recentLoans.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Text(
                              'No active loans yet. Browse books to borrow one!',
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          )
                        : Column(
                            children: [
                              for (var i = 0; i < _recentLoans.length; i++) ...[
                                if (i > 0)
                                  const Divider(
                                    height: 1,
                                    color: AppColors.borderFaint,
                                  ),
                                _LoanTile(
                                  title: _recentLoans[i].bookTitle,
                                  dueDate: 'Due ${_recentLoans[i].formattedDueAt}',
                                  textTheme: textTheme,
                                  badge: _recentLoans[i].isOverdue
                                      ? const StatusBadge(label: 'Overdue')
                                      : null,
                                ),
                              ],
                            ],
                          ),
          ),
          const SizedBox(height: 20),

          if (TokenStorage.instance.role.isStaff) ...[
            Text(
              'Staff tools',
              style: textTheme.titleMedium?.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                  label: const Text('Scanner'),
                  onPressed: () => context.push('/scanner'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.receipt_long_outlined, size: 18),
                  label: const Text('All Loans'),
                  onPressed: () => context.push('/loans'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.inventory_2_outlined, size: 18),
                  label: const Text('Inventory'),
                  onPressed: () => context.push('/inventory'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.library_books_outlined, size: 18),
                  label: const Text('Book Copies'),
                  onPressed: () => context.push('/copies'),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],

          // Ask the AI Assistant Card
          GestureDetector(
            onTap: widget.onAskAi ?? () => setState(() => _currentIndex = 3),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.borderFaint),
                boxShadow: AppShadows.card,
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.accentSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      color: AppColors.onAccentSoft,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ask the AI assistant',
                          style: textTheme.titleMedium?.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Get book recommendations.',
                          style: textTheme.bodySmall?.copyWith(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildProfileContent(TextTheme textTheme) {
    return ListenableBuilder(
      listenable: _profileController,
      builder: (context, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Profile Header
              Text(
                'Profile',
                style: textTheme.titleLarge?.copyWith(
                  fontSize: 26,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 20),

              // User Info Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: const Icon(
                            Icons.local_library_outlined,
                            color: AppColors.onPrimary,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          _profileController.role,
                          style: textTheme.titleSmall?.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.onPrimarySoft,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _profileController.name,
                      style: textTheme.titleLarge?.copyWith(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _profileController.email,
                      style: textTheme.bodyMedium?.copyWith(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () async {
                        final updated = await context.push<bool>('/edit-profile');
                        if (updated == true && mounted) {
                          _profileController.refreshProfile();
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.onPrimary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: textTheme.titleSmall?.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: const Text('Edit profile'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // Library Activity Section
              Text(
                'Library activity',
                style: textTheme.titleMedium?.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () {
                  setState(() {
                    _currentIndex = 2; // Navigate to My Loans tab
                  });
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.borderFaint),
                    boxShadow: AppShadows.card,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.collections_bookmark_outlined,
                          color: AppColors.primary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'My Loans',
                              style: textTheme.titleMedium?.copyWith(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.text,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Due dates and history',
                              style: textTheme.bodySmall?.copyWith(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            '${_profileController.activeLoansCount} active',
                            style: textTheme.bodyMedium?.copyWith(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.border,
                            size: 20,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Account Section
              Text(
                'Account',
                style: textTheme.titleMedium?.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          SettingsScreen(controller: _profileController),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.borderFaint),
                    boxShadow: AppShadows.card,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.settings_outlined,
                          color: AppColors.primary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Settings',
                              style: textTheme.titleMedium?.copyWith(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.text,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Manage preferences and security',
                              style: textTheme.bodySmall?.copyWith(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.border,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        );
      },
    );
  }
}

class _LoanTile extends StatelessWidget {
  const _LoanTile({
    required this.title,
    required this.dueDate,
    required this.textTheme,
    this.badge,
  });

  final String title;
  final String dueDate;
  final TextTheme textTheme;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primarySoft.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.collections_bookmark_outlined,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleMedium?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  dueDate,
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (badge case final Widget badgeWidget) badgeWidget,
        ],
      ),
    );
  }
}
