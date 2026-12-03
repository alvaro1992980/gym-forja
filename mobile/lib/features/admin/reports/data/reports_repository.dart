import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../domain/report_models.dart';

part 'reports_repository.g.dart';

/// Reports (docs/PLAN.md 8.10) and the gym-wide payments list (8.3). Every
/// method throws [ApiException] on failure. Dates are gym dates
/// (`2026-11-19`).
class ReportsRepository {
  ReportsRepository(this._dio);

  final Dio _dio;

  static const paymentsPageSize = 30;

  Future<DashboardStats> dashboard() => apiCall(() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/admin/reports/dashboard',
    );
    return DashboardStats.fromJson(res.data!);
  });

  Future<RevenueReport> revenue({
    required ReportGroupBy groupBy,
    String? from,
    String? to,
  }) => apiCall(() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/admin/reports/revenue',
      queryParameters: {'groupBy': groupBy.api, 'from': ?from, 'to': ?to},
    );
    return RevenueReport.fromJson(res.data!);
  });

  Future<AttendanceReport> attendance({String? from, String? to}) =>
      apiCall(() async {
        final res = await _dio.get<Map<String, dynamic>>(
          '/admin/reports/attendance',
          queryParameters: {'from': ?from, 'to': ?to},
        );
        return AttendanceReport.fromJson(res.data!);
      });

  Future<List<ExpiringMember>> expiring({int days = 7}) => apiCall(() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/admin/reports/expiring',
      queryParameters: {'days': days},
    );
    return [
      for (final m in res.data!['items'] as List<dynamic>)
        ExpiringMember.fromJson(m as Map<String, dynamic>),
    ];
  });

  /// Payments made from [from] to [to] (inclusive), newest first.
  Future<PaymentsPage> payments({
    required String from,
    required String to,
    int page = 1,
  }) => apiCall(() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/admin/payments',
      queryParameters: {
        'from': from,
        'to': to,
        'page': page,
        'pageSize': paymentsPageSize,
      },
    );
    return PaymentsPage.fromJson(res.data!);
  });
}

@Riverpod(keepAlive: true)
ReportsRepository reportsRepository(Ref ref) =>
    ReportsRepository(ref.watch(dioProvider));
