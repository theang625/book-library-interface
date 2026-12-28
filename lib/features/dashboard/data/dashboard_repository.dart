import 'package:dio/dio.dart';

import '../../../core/constants/api_constants.dart';
import '../../catalog/domain/models/book.dart';

class DashboardStats {
  const DashboardStats({
    required this.totalBooks,
    required this.availableCopies,
    required this.activeLoans,
    required this.overdueLoans,
    this.totalUsers = 0,
    this.returnRatePercentage = 100.0,
  });

  final int totalBooks;
  final int availableCopies;
  final int activeLoans;
  final int overdueLoans;
  final int totalUsers;
  final double returnRatePercentage;

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    final data = json['summary'] is Map<String, dynamic>
        ? json['summary'] as Map<String, dynamic>
        : (json['data'] is Map<String, dynamic>
            ? json['data'] as Map<String, dynamic>
            : json);
    return DashboardStats(
      totalBooks: (data['total_books'] as num?)?.toInt() ?? 0,
      availableCopies: (data['available_copies'] as num?)?.toInt() ?? 0,
      activeLoans: (data['active_loans'] as num?)?.toInt() ?? 0,
      overdueLoans: (data['overdue_loans'] as num?)?.toInt() ?? 0,
      totalUsers: (data['total_users'] as num?)?.toInt() ?? 0,
      returnRatePercentage:
          (data['return_rate_percentage'] as num?)?.toDouble() ?? 100.0,
    );
  }
}

class DashboardChartPoint {
  const DashboardChartPoint({
    required this.label,
    required this.borrowed,
    required this.returned,
  });

  final String label;
  final int borrowed;
  final int returned;
}

class RecentActivityItem {
  const RecentActivityItem({
    required this.title,
    required this.subtitle,
    required this.timestamp,
    required this.type,
  });

  final String title;
  final String subtitle;
  final String timestamp;
  final String type;
}

class DashboardRepository {
  DashboardRepository({required this.dio});

  final Dio dio;

  Future<DashboardStats> fetchStats() async {
    final res = await dio.get<dynamic>(ApiConstants.dashboardStats);
    if (res.data is Map<String, dynamic>) {
      return DashboardStats.fromJson(res.data as Map<String, dynamic>);
    }
    return const DashboardStats(
      totalBooks: 0,
      availableCopies: 0,
      activeLoans: 0,
      overdueLoans: 0,
    );
  }

  Future<List<Book>> fetchPopularBooks() async {
    final res = await dio.get<dynamic>(ApiConstants.dashboardPopularBooks);
    final data = res.data;
    final raw = data is Map
        ? (data['popular_books'] ?? data['data'] ?? const [])
        : data;
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(Book.fromJson)
          .toList();
    }
    return const [];
  }

  Future<List<RecentActivityItem>> fetchRecentActivities() async {
    final res = await dio.get<dynamic>(ApiConstants.dashboardRecentActivities);
    final data = res.data;
    final raw = data is Map
        ? (data['recent_activities'] ?? data['data'] ?? const [])
        : data;
    if (raw is List) {
      return raw.whereType<Map<String, dynamic>>().map((item) {
        final rawDate =
            (item['borrowed_at'] ?? item['created_at'] ?? item['date'] ?? '')
                .toString();
        final shortDate =
            rawDate.length >= 10 ? rawDate.substring(0, 10) : rawDate;
        final memberName =
            (item['user'] ?? item['user_name'] ?? item['member'] ?? 'Member')
                .toString();
        final barcode = item['barcode']?.toString();
        return RecentActivityItem(
          title: (item['book_title'] ?? item['title'] ?? 'Loan activity')
              .toString(),
          subtitle: barcode != null && barcode.isNotEmpty
              ? '$memberName · $barcode'
              : memberName,
          timestamp: shortDate,
          type: (item['status'] ?? item['type'] ?? 'borrowed').toString(),
        );
      }).toList();
    }
    return const [];
  }

  Future<List<DashboardChartPoint>> fetchCharts() async {
    final res = await dio.get<dynamic>(ApiConstants.dashboardCharts);
    final data = res.data;
    final raw = data is Map
        ? (data['daily_circulation_trend'] ?? data['data'] ?? const [])
        : data;
    if (raw is List) {
      return raw.whereType<Map<String, dynamic>>().map((item) {
        final rawLabel =
            (item['label'] ?? item['day'] ?? item['date'] ?? '').toString();
        final shortLabel = rawLabel.length >= 10
            ? rawLabel.substring(5, 10) // MM-DD
            : rawLabel;
        return DashboardChartPoint(
          label: shortLabel,
          borrowed: (item['borrowed'] as num?)?.toInt() ?? 0,
          returned: (item['returned'] as num?)?.toInt() ?? 0,
        );
      }).toList();
    }
    return const [];
  }
}
