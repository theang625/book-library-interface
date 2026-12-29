import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/api/dio_client.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/book_cover_widget.dart';
import '../../../../shared/widgets/library_hub_logo.dart';
import '../../../catalog/domain/models/book.dart';
import '../../data/dashboard_repository.dart';

/// Staff (Admin / Librarian) dashboard connected to Laravel DashboardController.
class StaffDashboardView extends StatefulWidget {
  const StaffDashboardView({
    super.key,
    required this.onBorrowTap,
    required this.onReturnTap,
    required this.onOverdueTap,
    required this.onToggleTheme,
  });

  final VoidCallback onBorrowTap;
  final VoidCallback onReturnTap;
  final VoidCallback onOverdueTap;
  final VoidCallback onToggleTheme;

  @override
  State<StaffDashboardView> createState() => _StaffDashboardViewState();
}

class _StaffDashboardViewState extends State<StaffDashboardView> {
  late final DashboardRepository _repo;
  bool _loading = true;
  String? _error;
  DashboardStats _stats = const DashboardStats(
    totalBooks: 0,
    availableCopies: 0,
    activeLoans: 0,
    overdueLoans: 0,
  );
  List<DashboardChartPoint> _chartPoints = const [];
  List<RecentActivityItem> _activities = const [];
  List<Book> _popularBooks = const [];

  @override
  void initState() {
    super.initState();
    _repo = DashboardRepository(dio: DioClient.instance.dio);
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _repo.fetchStats(),
        _repo.fetchCharts(),
        _repo.fetchRecentActivities(),
        _repo.fetchPopularBooks().catchError((_) => const <Book>[]),
      ]);
      if (!mounted) return;
      setState(() {
        _stats = results[0] as DashboardStats;
        _chartPoints = results[1] as List<DashboardChartPoint>;
        _activities = results[2] as List<RecentActivityItem>;
        _popularBooks = results[3] as List<Book>;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load dashboard metrics.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final user = TokenStorage.instance.currentUser;
    final roleLabel = (user?.role ?? UserRole.librarian) == UserRole.admin
        ? 'Administrator'
        : 'Library Staff';

    return RefreshIndicator(
      onRefresh: _load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const LibraryHubLogo(
                  size: 40,
                  borderRadius: 11,
                  showShadow: false,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hello, ${user?.name.split(' ').first ?? 'Staff'}',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkPrimaryContainer
                              : AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          roleLabel,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Add new book',
                  onPressed: () => context.push('/books/new'),
                  icon: const Icon(Icons.library_add_outlined),
                ),
                IconButton(
                  tooltip: 'Scan barcode',
                  onPressed: widget.onBorrowTap,
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                ),
                IconButton(
                  tooltip: 'Toggle theme',
                  onPressed: widget.onToggleTheme,
                  icon: Icon(
                    isDark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_error != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: AppColors.error),
                      const SizedBox(width: 10),
                      Expanded(child: Text(_error!)),
                      TextButton(onPressed: _load, child: const Text('Retry')),
                    ],
                  ),
                ),
              ),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.52,
              children: [
                _KpiCard(
                  label: 'Total Books',
                  value: _loading ? '—' : '${_stats.totalBooks}',
                  icon: Icons.menu_book_rounded,
                  accent: isDark ? AppColors.darkPrimary : AppColors.primary,
                  onTap: () => context.push('/inventory'),
                ),
                _KpiCard(
                  label: 'Available Copies',
                  value: _loading ? '—' : '${_stats.availableCopies}',
                  icon: Icons.check_circle_outline_rounded,
                  accent: AppColors.success,
                  onTap: () => context.push('/copies'),
                ),
                _KpiCard(
                  label: 'Active Loans',
                  value: _loading ? '—' : '${_stats.activeLoans}',
                  icon: Icons.swap_horiz_rounded,
                  accent: AppColors.warning,
                ),
                _KpiCard(
                  label: 'Overdue Loans',
                  value: _loading ? '—' : '${_stats.overdueLoans}',
                  icon: Icons.warning_amber_rounded,
                  accent: AppColors.error,
                  onTap: widget.onOverdueTap,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: widget.onBorrowTap,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.qr_code_scanner_rounded, size: 19),
                    label: const Text('Borrow Book'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: widget.onReturnTap,
                    icon: const Icon(
                      Icons.assignment_return_outlined,
                      size: 19,
                    ),
                    label: const Text('Return Book'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Weekly Circulation Trend Chart
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Circulation Trend',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Row(
                          children: [
                            _LegendDot(
                              color: AppColors.primaryLight,
                              label: 'Out',
                            ),
                            const SizedBox(width: 10),
                            _LegendDot(
                              color: AppColors.secondary,
                              label: 'In',
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (_chartPoints.isEmpty)
                      Text(
                        'No circulation chart data available yet.',
                        style: TextStyle(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.textSecondary,
                        ),
                      )
                    else
                      _MiniCirculationChart(points: _chartPoints),
                  ],
                ),
              ),
            ),

            if (_popularBooks.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                'Most Borrowed Titles',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 158,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _popularBooks.take(8).length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final b = _popularBooks[index];
                    return SizedBox(
                      width: 96,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => context.push('/books/${b.id}'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            BookCoverWidget(
                              title: b.title,
                              author: b.authors,
                              coverUrl: b.coverUrl,
                              isbn: b.isbn,
                              googleBookId: b.googleBookId,
                              width: 96,
                              height: 124,
                              borderRadius: 10,
                            ),
                            const SizedBox(height: 5),
                            Text(
                              b.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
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

            const SizedBox(height: 20),
            Text(
              'Recent Activities',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            if (_activities.isEmpty)
              const Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No recent checkouts or returns.'),
                ),
              )
            else
              ..._activities.take(6).map(
                    (a) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: (a.type == 'returned'
                                  ? AppColors.success
                                  : AppColors.primaryLight)
                              .withValues(alpha: 0.14),
                          child: Icon(
                            a.type == 'returned'
                                ? Icons.assignment_turned_in_outlined
                                : Icons.outbox_rounded,
                            size: 19,
                            color: a.type == 'returned'
                                ? AppColors.success
                                : AppColors.primaryLight,
                          ),
                        ),
                        title: Text(
                          a.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(a.subtitle),
                        trailing: Text(
                          a.timestamp,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11.5)),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(icon, color: accent, size: 19),
                  ),
                  if (onTap != null)
                    const Icon(Icons.chevron_right_rounded, size: 18),
                ],
              ),
              Text(
                value,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(label, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniCirculationChart extends StatelessWidget {
  const _MiniCirculationChart({required this.points});

  final List<DashboardChartPoint> points;

  @override
  Widget build(BuildContext context) {
    final slice =
        points.length > 7 ? points.sublist(points.length - 7) : points;
    final maxVal = slice.fold<int>(
      1,
      (prev, p) => math.max(prev, math.max(p.borrowed, p.returned)),
    );
    return SizedBox(
      height: 116,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: slice.map((p) {
          final borrowH = (p.borrowed / maxVal) * 76;
          final returnH = (p.returned / maxVal) * 76;
          return Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    width: 9,
                    height: math.max(4, borrowH),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 3),
                  Container(
                    width: 9,
                    height: math.max(4, returnH),
                    decoration: BoxDecoration(
                      color: AppColors.secondary,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(p.label, style: const TextStyle(fontSize: 10.5)),
            ],
          );
        }).toList(),
      ),
    );
  }
}
