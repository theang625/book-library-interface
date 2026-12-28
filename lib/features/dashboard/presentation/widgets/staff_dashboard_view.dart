import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/api/dio_client.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/dashboard_repository.dart';

/// Staff (Admin / Librarian) dashboard matching Section 5.2 of the Team Plan.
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
      ]);
      if (!mounted) return;
      setState(() {
        _stats = results[0] as DashboardStats;
        _chartPoints = results[1] as List<DashboardChartPoint>;
        _activities = results[2] as List<RecentActivityItem>;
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
    final user = TokenStorage.instance.currentUser;
    final roleLabel =
        (user?.role ?? UserRole.librarian) == UserRole.admin
            ? 'Admin'
            : 'Librarian';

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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hello, ${user?.name.split(' ').first ?? 'Staff'}',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          roleLabel,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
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
                    theme.brightness == Brightness.dark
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
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: AppColors.error),
                      const SizedBox(width: 12),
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
              childAspectRatio: 1.55,
              children: [
                _KpiCard(
                  label: 'Total Books',
                  value: _loading ? '—' : '${_stats.totalBooks}',
                  icon: Icons.menu_book_rounded,
                  accent: AppColors.primary,
                ),
                _KpiCard(
                  label: 'Available Copies',
                  value: _loading ? '—' : '${_stats.availableCopies}',
                  icon: Icons.check_circle_outline_rounded,
                  accent: AppColors.success,
                ),
                _KpiCard(
                  label: 'Active Loans',
                  value: _loading ? '—' : '${_stats.activeLoans}',
                  icon: Icons.swap_horiz_rounded,
                  accent: AppColors.warning,
                ),
                _KpiCard(
                  label: 'Overdue',
                  value: _loading ? '—' : '${_stats.overdueLoans}',
                  icon: Icons.warning_amber_rounded,
                  accent: AppColors.error,
                  onTap: widget.onOverdueTap,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: widget.onBorrowTap,
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                    label: const Text('Borrow Book'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: widget.onReturnTap,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.assignment_return_outlined),
                    label: const Text('Return Book'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Weekly Circulation',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_chartPoints.isEmpty)
                      const Text(
                        'No circulation chart data available yet.',
                        style: TextStyle(color: AppColors.textSecondary),
                      )
                    else
                      _MiniCirculationChart(points: _chartPoints),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Recent Activities',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            if (_activities.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No recent checkouts or returns.'),
                ),
              )
            else
              ..._activities.take(5).map(
                    (a) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: Icon(
                          a.type == 'returned'
                              ? Icons.assignment_turned_in_outlined
                              : Icons.menu_book_outlined,
                          color: a.type == 'returned'
                              ? AppColors.success
                              : AppColors.primary,
                        ),
                        title: Text(a.title),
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
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icon, color: accent, size: 22),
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
              Text(
                label,
                style: theme.textTheme.bodySmall,
              ),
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
    final maxVal = points.fold<int>(
      1,
      (prev, p) => math.max(prev, math.max(p.borrowed, p.returned)),
    );
    return SizedBox(
      height: 120,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: points.take(7).map((p) {
          final borrowH = (p.borrowed / maxVal) * 78;
          final returnH = (p.returned / maxVal) * 78;
          return Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    width: 10,
                    height: math.max(4, borrowH),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 3),
                  Container(
                    width: 10,
                    height: math.max(4, returnH),
                    decoration: BoxDecoration(
                      color: AppColors.secondary,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(p.label, style: const TextStyle(fontSize: 11)),
            ],
          );
        }).toList(),
      ),
    );
  }
}
