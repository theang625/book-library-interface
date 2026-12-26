import 'package:dio/dio.dart';

import '../../../core/constants/api_constants.dart';

class DashboardStats {
  const DashboardStats({
    required this.totalBooks,
    required this.availableCopies,
    required this.activeLoans,
    required this.overdueLoans,
  });

  final int totalBooks;
  final int availableCopies;
  final int activeLoans;
  final int overdueLoans;

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;
    return DashboardStats(
      totalBooks: (data['total_books'] as num?)?.toInt() ?? 0,
      availableCopies: (data['available_copies'] as num?)?.toInt() ?? 0,
      activeLoans: (data['active_loans'] as num?)?.toInt() ?? 0,
      overdueLoans: (data['overdue_loans'] as num?)?.toInt() ?? 0,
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

  Future<List<Map<String, dynamic>>> fetchPopularBooks() async {
    final res = await dio.get<dynamic>(ApiConstants.dashboardPopularBooks);
    final raw = res.data is Map ? (res.data['data'] ?? res.data) : res.data;
    if (raw is List) {
      return raw.whereType<Map<String, dynamic>>().toList();
    }
    return const [];
  }

  Future<List<RecentActivityItem>> fetchRecentActivities() async {
    final res = await dio.get<dynamic>(ApiConstants.dashboardRecentActivities);
    final raw = res.data is Map ? (res.data['data'] ?? res.data) : res.data;
    if (raw is List) {
      return raw.whereType<Map<String, dynamic>>().map((item) {
        return RecentActivityItem(
          title: (item['book_title'] ?? item['title'] ?? 'Loan activity')
              .toString(),
          subtitle:
              (item['user_name'] ?? item['member'] ?? item['action'] ?? '')
                  .toString(),
          timestamp: (item['created_at'] ?? item['date'] ?? '').toString(),
          type: (item['status'] ?? item['type'] ?? 'borrowed').toString(),
        );
      }).toList();
    }
    return const [];
  }

  Future<List<DashboardChartPoint>> fetchCharts() async {
    final res = await dio.get<dynamic>(ApiConstants.dashboardCharts);
    final raw = res.data is Map ? (res.data['data'] ?? res.data) : res.data;
    if (raw is List) {
      return raw.whereType<Map<String, dynamic>>().map((item) {
        return DashboardChartPoint(
          label: (item['label'] ?? item['day'] ?? '').toString(),
          borrowed: (item['borrowed'] as num?)?.toInt() ?? 0,
          returned: (item['returned'] as num?)?.toInt() ?? 0,
        );
      }).toList();
    }
    return const [];
  }
}
