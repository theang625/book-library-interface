import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/api/dio_client.dart';
import '../core/router/role_guard.dart';
import '../core/storage/library_preferences_storage.dart';
import '../core/storage/token_storage.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_shadow.dart';
import '../core/theme/theme_provider.dart';
import '../features/ai_assistant/presentation/screens/ai_assistant_screen.dart';
import '../features/catalog/domain/models/book.dart';
import '../features/catalog/presentation/providers/catalog_providers.dart';
import '../features/catalog/presentation/screens/book_catalog_screen.dart';
import '../features/catalog/presentation/screens/book_reader_screen.dart';
import '../features/controllers/profile_controller.dart';
import '../features/dashboard/data/dashboard_repository.dart';
import '../features/dashboard/presentation/widgets/staff_dashboard_view.dart';
import '../features/loans/data/loans_repository.dart';
import '../features/loans/presentation/screens/all_loans_screen.dart';
import '../features/my_loans/data/my_loans_repository.dart';
import '../features/my_loans/domain/models/my_loan_model.dart';
import '../features/my_loans/presentation/screens/my_loans_screen.dart';
import '../features/scanner/data/circulation_repository.dart';
import '../features/scanner/domain/models/circulation_models.dart';
import '../features/scanner/presentation/screens/barcode_scanner_screen.dart';
import '../features/users_roles/presentation/screens/users_screen.dart';
import '../shared/widgets/book_cover_widget.dart';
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
  int _loansRefreshVersion = 0;
  CirculationMode _librarianScannerMode = CirculationMode.borrow;

  final _profileController = ProfileController();
  final _homeSearchController = TextEditingController();

  late final MyLoansRepository _myLoansRepository;
  late final DashboardRepository _dashboardRepository;

  List<MyLoanModel> _ongoingLoans = const [];
  List<Book> _popularBooks = const [];
  bool _isLoadingLoans = true;
  String? _loansError;

  @override
  void initState() {
    super.initState();
    _myLoansRepository = MyLoansRepository(dio: DioClient.instance.dio);
    _dashboardRepository = DashboardRepository(dio: DioClient.instance.dio);
    _loadHomeData();
  }

  @override
  void dispose() {
    _homeSearchController.dispose();
    _profileController.dispose();
    super.dispose();
  }

  Future<void> _loadHomeData() async {
    setState(() {
      _isLoadingLoans = true;
      _loansError = null;
    });

    await _profileController.refreshProfile();
    if (mounted && TokenStorage.instance.currentUser != null) {
      ref
          .read(currentUserRoleProvider.notifier)
          .setRole(TokenStorage.instance.role);
    }

    try {
      final results = await Future.wait([
        _myLoansRepository.fetchMyLoans(),
        _dashboardRepository
            .fetchPopularBooks()
            .catchError((_) => const <Book>[]),
      ]);
      if (!mounted) return;
      final loans = results[0] as List<MyLoanModel>;
      final popular = results[1] as List<Book>;
      final ongoing = loans.where((l) => l.isOngoing).toList();
      _profileController.setActiveLoansCount(ongoing.length);
      setState(() {
        _ongoingLoans = ongoing;
        _popularBooks = popular;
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

  void _jumpToCatalog({String? query, int? categoryId}) {
    final notifier = ref.read(catalogListProvider.notifier);
    if (categoryId != null) {
      notifier.selectCategory(categoryId);
    }
    if (query != null) {
      notifier.setSearchImmediate(query);
    }
    if (widget.onBrowseBooks != null) {
      widget.onBrowseBooks!();
    } else {
      setState(() => _currentIndex = 1);
    }
  }

  void _showNotificationsSheet() {
    final alerts = _ongoingLoans
        .where((l) => l.isOverdue || l.daysRemaining <= 3)
        .toList();

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.notifications_active_outlined),
                    SizedBox(width: 8),
                    Text(
                      'Library Reminders',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (alerts.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Text(
                      'You\'re all caught up! None of your borrowed books are overdue or due within 3 days.',
                    ),
                  )
                else
                  ...alerts.map(
                    (loan) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        loan.isOverdue
                            ? Icons.warning_amber_rounded
                            : Icons.schedule_rounded,
                        color: loan.isOverdue
                            ? AppColors.error
                            : AppColors.warning,
                      ),
                      title: Text(
                        loan.bookTitle,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${loan.dueLabel} · Copy ${loan.barcode}',
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        setState(() => _currentIndex = 2);
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openSavedListSheet(List<SavedBookEntry> favorites) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          minChildSize: 0.35,
          builder: (_, controller) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'My Reading List (${favorites.length})',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: favorites.isEmpty
                        ? const Center(
                            child: Text(
                              'Tap the heart icon on any book to save it to your personal reading list.',
                              textAlign: TextAlign.center,
                            ),
                          )
                        : ListView.separated(
                            controller: controller,
                            itemCount: favorites.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final item = favorites[index];
                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                leading: BookCoverWidget(
                                  title: item.title,
                                  author: item.authors,
                                  coverUrl: item.coverUrl,
                                  isbn: item.isbn,
                                  googleBookId: item.googleBookId,
                                  width: 44,
                                  height: 64,
                                  borderRadius: 8,
                                ),
                                title: Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  item.authors,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: IconButton(
                                  icon: const Icon(
                                    Icons.favorite_rounded,
                                    color: Color(0xFFE11D48),
                                  ),
                                  onPressed: () => ref
                                      .read(libraryPreferencesProvider.notifier)
                                      .toggleFavoriteEntry(item),
                                ),
                                onTap: () {
                                  Navigator.pop(ctx);
                                  if (item.bookId != null && item.bookId! > 0) {
                                    context.push('/books/${item.bookId}');
                                  }
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final role = RoleGuard.effectiveRole(ref.watch(currentUserRoleProvider));

    if (role == UserRole.admin) {
      return _buildAdminScaffold();
    }
    if (role == UserRole.librarian) {
      return _buildLibrarianScaffold();
    }

    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _currentIndex,
          children: [
            _buildMemberHomeContent(textTheme),
            const BookCatalogScreen(),
            MyLoansScreen(
              key: ValueKey(_loansRefreshVersion),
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
            if (index == 2) {
              _loansRefreshVersion++;
            }
          });
          if (index == 0) {
            _loadHomeData();
          }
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
            icon: Icon(Icons.collections_bookmark_outlined),
            selectedIcon: Icon(Icons.collections_bookmark_rounded),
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
              onBorrowTap: () => setState(() {
                _librarianScannerMode = CirculationMode.borrow;
                _currentIndex = 2;
              }),
              onReturnTap: () => setState(() {
                _librarianScannerMode = CirculationMode.returnBook;
                _currentIndex = 2;
              }),
              onOverdueTap: () => setState(() => _currentIndex = 3),
              onToggleTheme: widget.onToggleTheme ??
                  () => ref.read(themeModeProvider.notifier).toggle(),
            ),
            const BookCatalogScreen(),
            BarcodeScannerScreen(
              key: ValueKey(_librarianScannerMode),
              initialMode: _librarianScannerMode,
              repository: ref.read(circulationRepositoryProvider),
            ),
            AllLoansScreen(
              repository: ref.read(loansRepositoryProvider),
              onOpenScanReturn: () => setState(() {
                _librarianScannerMode = CirculationMode.returnBook;
                _currentIndex = 2;
              }),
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
              onBorrowTap: () =>
                  context.push('/scanner', extra: CirculationMode.borrow),
              onReturnTap: () =>
                  context.push('/scanner', extra: CirculationMode.returnBook),
              onOverdueTap: () => setState(() => _currentIndex = 2),
              onToggleTheme: widget.onToggleTheme ??
                  () => ref.read(themeModeProvider.notifier).toggle(),
            ),
            const BookCatalogScreen(),
            AllLoansScreen(
              repository: ref.read(loansRepositoryProvider),
              onOpenScanReturn: () =>
                  context.push('/scanner', extra: CirculationMode.returnBook),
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
                fontWeight: FontWeight.w800,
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

  Widget _buildMemberHomeContent(TextTheme textTheme) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final userName = TokenStorage.instance.currentUser?.name ?? 'Reader';
    final firstName = userName.trim().split(' ').first;
    final initial = firstName.isNotEmpty ? firstName[0].toUpperCase() : 'R';

    final prefs = ref.watch(libraryPreferencesProvider);
    final catalogBooks =
        ref.watch(catalogListProvider).value?.books ?? const <Book>[];
    final categories =
        ref.watch(categoriesProvider).value ?? const [];

    final popularShelf = _popularBooks.isNotEmpty
        ? _popularBooks
        : catalogBooks.take(6).toList();
    final recentShelf = catalogBooks.take(8).toList();
    final featuredBook =
        popularShelf.isNotEmpty ? popularShelf.first : null;
    final alertCount = _ongoingLoans
        .where((l) => l.isOverdue || l.daysRemaining <= 3)
        .length;

    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([
          _loadHomeData(),
          ref.read(catalogListProvider.notifier).refresh(),
        ]);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Header: Brand + Notifications + Theme + Avatar
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.local_library_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hello, $firstName',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                        ),
                      ),
                      Text(
                        'What would you like to read today?',
                        style: TextStyle(fontSize: 12.5, color: textSecondary),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Reminders & notifications',
                  onPressed: _showNotificationsSheet,
                  icon: Badge(
                    isLabelVisible: alertCount > 0,
                    label: Text('$alertCount'),
                    child: const Icon(Icons.notifications_none_rounded),
                  ),
                ),
                IconButton(
                  tooltip: 'Toggle theme',
                  onPressed: widget.onToggleTheme ??
                      () => ref.read(themeModeProvider.notifier).toggle(),
                  icon: Icon(
                    isDark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: () => setState(() => _currentIndex = 4),
                  child: CircleAvatar(
                    radius: 17,
                    backgroundColor: isDark
                        ? AppColors.darkPrimaryContainer
                        : AppColors.primarySoft,
                    child: Text(
                      initial,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Modern Instant Search Bar
            TextField(
              controller: _homeSearchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (value) {
                final q = value.trim();
                _homeSearchController.clear();
                _jumpToCatalog(query: q);
              },
              decoration: InputDecoration(
                hintText: 'Search books, authors, or ISBN...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: IconButton(
                  tooltip: 'Browse catalog',
                  icon: const Icon(Icons.tune_rounded, size: 20),
                  onPressed: () => _jumpToCatalog(),
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Featured Book Hero Banner
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1E3A8A), Color(0xFF312E81)],
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: isDark ? null : AppShadows.card,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            featuredBook != null
                                ? 'FEATURED PICK'
                                : 'DIGITAL & CAMPUS LIBRARY',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          featuredBook?.title ?? 'Find your next great read',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            height: 1.22,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          featuredBook != null
                              ? 'by ${featuredBook.authors}'
                              : 'Browse our catalog, read previews in-app, and track loans.',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.82),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.icon(
                              onPressed: () => _jumpToCatalog(),
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xFF1E3A8A),
                                minimumSize: const Size(0, 40),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                              ),
                              icon: const Icon(
                                Icons.explore_outlined,
                                size: 17,
                              ),
                              label: const Text(
                                'Browse books',
                                style: TextStyle(fontSize: 13),
                              ),
                            ),
                            if (featuredBook != null)
                              OutlinedButton(
                                onPressed: () => context
                                    .push('/books/${featuredBook.id}'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: BorderSide(
                                    color: Colors.white.withValues(alpha: 0.45),
                                  ),
                                  minimumSize: const Size(0, 40),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                ),
                                child: const Text(
                                  'Details',
                                  style: TextStyle(fontSize: 13),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (featuredBook != null) ...[
                    const SizedBox(width: 14),
                    GestureDetector(
                      onTap: () => context.push('/books/${featuredBook.id}'),
                      child: BookCoverWidget(
                        title: featuredBook.title,
                        author: featuredBook.authors,
                        coverUrl: featuredBook.coverUrl,
                        isbn: featuredBook.isbn,
                        googleBookId: featuredBook.googleBookId,
                        width: 82,
                        height: 122,
                        borderRadius: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Continue Reading Section (shown whenever user has reading progress)
            if (prefs.readingHistory.isNotEmpty) ...[
              const SizedBox(height: 24),
              _SectionHeader(
                title: 'Continue Reading',
                subtitle: 'Pick up right where you left off',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 112,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: prefs.readingHistory.take(6).length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final entry = prefs.readingHistory[index];
                    return _ContinueReadingCard(
                      entry: entry,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => BookReaderScreen(
                              args: BookReaderArgs(
                                bookId: entry.bookId,
                                title: entry.title,
                                authors: entry.authors,
                                isbn: entry.isbn,
                                googleBookId: entry.googleBookId,
                                categoryName: entry.categoryName,
                                coverUrl: entry.coverUrl,
                                pdfUrl: entry.pdfUrl,
                                description: entry.description,
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],

            // Categories Quick Explorer
            if (categories.isNotEmpty) ...[
              const SizedBox(height: 24),
              _SectionHeader(
                title: 'Explore Categories',
                actionLabel: 'See all',
                onAction: () => context.push('/categories'),
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final cat = categories[index];
                    return ActionChip(
                      avatar: const Icon(Icons.label_outline_rounded, size: 16),
                      label: Text(cat.name),
                      onPressed: () => _jumpToCatalog(categoryId: cat.id),
                    );
                  },
                ),
              ),
            ],

            // Popular Books Horizontal Shelf
            if (popularShelf.isNotEmpty) ...[
              const SizedBox(height: 24),
              _SectionHeader(
                title: 'Popular Books',
                actionLabel: 'Catalog',
                onAction: () => _jumpToCatalog(),
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              const SizedBox(height: 12),
              _HorizontalBookShelf(
                books: popularShelf,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                onBookTap: (b) => context.push('/books/${b.id}'),
              ),
            ],

            // Recently Added Books Horizontal Shelf
            if (recentShelf.length > 1) ...[
              const SizedBox(height: 22),
              _SectionHeader(
                title: 'Recently Added',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              const SizedBox(height: 12),
              _HorizontalBookShelf(
                books: recentShelf.reversed.toList(),
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                onBookTap: (b) => context.push('/books/${b.id}'),
              ),
            ],

            // Personal Reading List (Saved Favorites)
            if (prefs.favorites.isNotEmpty) ...[
              const SizedBox(height: 22),
              _SectionHeader(
                title: 'Saved Reading List',
                actionLabel: 'View all (${prefs.favorites.length})',
                onAction: () => _openSavedListSheet(prefs.favorites),
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 184,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: prefs.favorites.take(8).length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final fav = prefs.favorites[index];
                    return SizedBox(
                      width: 108,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: fav.bookId != null && fav.bookId! > 0
                            ? () => context.push('/books/${fav.bookId}')
                            : null,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            BookCoverWidget(
                              title: fav.title,
                              author: fav.authors,
                              coverUrl: fav.coverUrl,
                              isbn: fav.isbn,
                              googleBookId: fav.googleBookId,
                              width: 108,
                              height: 140,
                              borderRadius: 12,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              fav.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                              ),
                            ),
                            Text(
                              fav.authors,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],

            // My Borrowed Books Section
            const SizedBox(height: 24),
            _SectionHeader(
              title: 'My Borrowed Books',
              actionLabel: 'View all',
              onAction:
                  widget.onViewLoans ?? () => setState(() => _currentIndex = 2),
              textPrimary: textPrimary,
              textSecondary: textSecondary,
            ),
            const SizedBox(height: 10),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: _isLoadingLoans
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    : _loansError != null
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _loansError!,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: textSecondary,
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
                        : _ongoingLoans.isEmpty
                            ? Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                child: Text(
                                  'No active loans yet. Browse books to borrow one!',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: textSecondary,
                                  ),
                                ),
                              )
                            : Column(
                                children: [
                                  for (var i = 0;
                                      i < _ongoingLoans.take(3).length;
                                      i++) ...[
                                    if (i > 0) const Divider(height: 1),
                                    _LoanSummaryTile(
                                      loan: _ongoingLoans[i],
                                      textPrimary: textPrimary,
                                      textSecondary: textSecondary,
                                      onTap: () =>
                                          setState(() => _currentIndex = 2),
                                    ),
                                  ],
                                ],
                              ),
              ),
            ),
            const SizedBox(height: 20),

            // AI Recommendations Quick Access Card
            Card(
              margin: EdgeInsets.zero,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap:
                    widget.onAskAi ?? () => setState(() => _currentIndex = 3),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF3B1D70)
                              : AppColors.aiAccentSoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.auto_awesome_rounded,
                          color: isDark
                              ? const Color(0xFFD8B4FE)
                              : AppColors.aiAccent,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ask the AI Librarian',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Personalized book picks, summaries & study help.',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_rounded,
                        color: isDark
                            ? AppColors.darkPrimary
                            : AppColors.primary,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileContent(TextTheme textTheme) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final prefs = ref.watch(libraryPreferencesProvider);

    return ListenableBuilder(
      listenable: _profileController,
      builder: (context, _) {
        final initial = _profileController.name.isNotEmpty
            ? _profileController.name[0].toUpperCase()
            : 'R';

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Profile',
                style: textTheme.titleLarge?.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 18),

              // Profile Identity Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF1E3A8A), Color(0xFF312E81)],
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: Colors.white.withValues(alpha: 0.2),
                          child: Text(
                            initial,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _profileController.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _profileController.email,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  _profileController.role,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () async {
                        final updated =
                            await context.push<bool>('/edit-profile');
                        if (updated == true && mounted) {
                          _profileController.refreshProfile();
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF1E3A8A),
                        minimumSize: const Size(0, 42),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 17),
                      label: const Text('Edit profile'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Personal Reading Metrics Strip
              Row(
                children: [
                  _ProfileMetricTile(
                    label: 'Active Loans',
                    value: '${_profileController.activeLoansCount}',
                    icon: Icons.collections_bookmark_outlined,
                    onTap: () => setState(() => _currentIndex = 2),
                  ),
                  const SizedBox(width: 10),
                  _ProfileMetricTile(
                    label: 'Reading List',
                    value: '${prefs.favorites.length}',
                    icon: Icons.favorite_border_rounded,
                    onTap: () => _openSavedListSheet(prefs.favorites),
                  ),
                  const SizedBox(width: 10),
                  _ProfileMetricTile(
                    label: 'Reading',
                    value: '${prefs.readingHistory.length}',
                    icon: Icons.auto_stories_outlined,
                    onTap: () {},
                  ),
                ],
              ),
              const SizedBox(height: 24),

              Text(
                'Library & Account',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Card(
                margin: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.collections_bookmark_outlined),
                      title: const Text(
                        'My Loans & Borrowing History',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${_profileController.activeLoansCount} active borrowed books',
                        style: TextStyle(fontSize: 12.5, color: textSecondary),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => setState(() => _currentIndex = 2),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.favorite_border_rounded),
                      title: const Text(
                        'Saved Reading List',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${prefs.favorites.length} saved books · ${prefs.bookmarks.length} bookmarks',
                        style: TextStyle(fontSize: 12.5, color: textSecondary),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _openSavedListSheet(prefs.favorites),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.settings_outlined),
                      title: const Text(
                        'Settings & Preferences',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        'Theme, password, reminders & API server',
                        style: TextStyle(fontSize: 12.5, color: textSecondary),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                SettingsScreen(controller: _profileController),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    required this.textPrimary,
    required this.textSecondary,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color textPrimary;
  final Color textSecondary;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: TextStyle(fontSize: 12.5, color: textSecondary),
                ),
            ],
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 34),
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}

class _HorizontalBookShelf extends StatelessWidget {
  const _HorizontalBookShelf({
    required this.books,
    required this.textPrimary,
    required this.textSecondary,
    required this.onBookTap,
  });

  final List<Book> books;
  final Color textPrimary;
  final Color textSecondary;
  final ValueChanged<Book> onBookTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 192,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: books.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final book = books[index];
          return SizedBox(
            width: 112,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onBookTap(book),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BookCoverWidget(
                    title: book.title,
                    author: book.authors,
                    coverUrl: book.coverUrl,
                    isbn: book.isbn,
                    googleBookId: book.googleBookId,
                    width: 112,
                    height: 144,
                    borderRadius: 12,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    book.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  Text(
                    book.authors,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ContinueReadingCard extends StatelessWidget {
  const _ContinueReadingCard({
    required this.entry,
    required this.onTap,
  });

  final ReadingProgressEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final textSecondary =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    return SizedBox(
      width: 248,
      child: Card(
        margin: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                BookCoverWidget(
                  title: entry.title,
                  author: entry.authors,
                  coverUrl: entry.coverUrl,
                  isbn: entry.isbn,
                  googleBookId: entry.googleBookId,
                  width: 56,
                  height: 84,
                  borderRadius: 8,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        entry.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        entry.authors,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: entry.progressFraction,
                          minHeight: 5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${entry.progressPercent}% completed · Resume',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? AppColors.darkPrimary
                              : AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LoanSummaryTile extends StatelessWidget {
  const _LoanSummaryTile({
    required this.loan,
    required this.textPrimary,
    required this.textSecondary,
    required this.onTap,
  });

  final MyLoanModel loan;
  final Color textPrimary;
  final Color textSecondary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            BookCoverWidget(
              title: loan.bookTitle,
              author: loan.bookAuthors,
              coverUrl: loan.coverUrl,
              isbn: loan.isbn,
              googleBookId: loan.googleBookId,
              width: 40,
              height: 58,
              borderRadius: 7,
              showShadow: false,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    loan.bookTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Due ${loan.formattedDueAt} (${loan.dueLabel})',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: loan.isOverdue ? AppColors.error : textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (loan.isOverdue)
              const StatusBadge(label: 'Overdue', tone: BadgeTone.error),
          ],
        ),
      ),
    );
  }
}

class _ProfileMetricTile extends StatelessWidget {
  const _ProfileMetricTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Card(
        margin: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            child: Column(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: isDark ? AppColors.darkPrimary : AppColors.primary,
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
