import 'package:core_services/services/api_service.dart';
import 'package:audit/data/models/audit_model.dart';
import 'package:audit/domain/entities/audit_entity.dart';
import 'package:dio/dio.dart';
import 'package:core_services/services/paged_result.dart';

/// Ekstrak pesan error yang user-friendly dari DioException atau exception apapun.
String _parseError(Object e, String fallback) {
  if (e is DioException) {
    final data = e.response?.data;
    if (data is Map) {
      final msg = data['message'] as String?;
      if (msg != null && msg.isNotEmpty) {
        return ApiService.englishErrorMessage(msg, fallback: fallback);
      }
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return 'The request timed out. Check your internet connection and try again.';
    }
    if (e.type == DioExceptionType.connectionError) {
      return 'Could not connect to the server. Check your internet connection.';
    }
  }
  return fallback;
}

class AuditRemoteDatasource {
  final ApiService apiService;

  AuditRemoteDatasource({required this.apiService});

  // GET /api/audit-plans
  Future<List<AuditEntity>> getAudits() async {
    try {
      final data = await apiService.getAllPages('/api/audit-plans');
      return data
          .map((json) => AuditModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception(
        _parseError(e, 'Failed to load audits. Please try again.'),
      );
    }
  }

  /// Satu halaman audit untuk daftar operasional. Urutan, overdue, filter
  /// prioritas, dan penyembunyian selesai >24 jam diurus server.
  /// [filter]: 'all' atau 'priority'.
  Future<PagedResult<AuditModel>> getAuditsPage({
    String filter = 'all',
    int page = 1,
    int size = 10,
  }) async {
    try {
      final result = await apiService.getPage(
        '/api/audit-plans',
        page: page,
        size: size,
        filters: {'operational': true, 'filter': filter},
      );
      return result.map(
        (json) => AuditModel.fromJson(json as Map<String, dynamic>),
      );
    } catch (e) {
      throw Exception(
        _parseError(e, 'Failed to load audits. Please try again.'),
      );
    }
  }
  
  // POST /api/audit-plans
  Future<AuditEntity> createAudit({
    required String title,
    required List<String> isoTemplates,
    required int year,
    required String description,
    required bool isPriority,
    required List<Map<String, dynamic>> schedules,
    // schedules: [{ "clauseRef": "...", "auditorId": "guid", "scheduledDate": "2026-05-12", "department": "Warehouse" }]
  }) async {
    try {
      final body = {
        'title': title,
        'standard': isoTemplates.isNotEmpty ? isoTemplates.first : '',
        'year': year,
        'description': description,
        'priority': isPriority ? 'Priority' : 'Common',
        'schedules': schedules,
      };

      final response = await apiService.client.post(
        '/api/audit-plans',
        data: body,
      );
      return AuditModel.fromJson(response.data['data'] as Map<String, dynamic>);
    } catch (e) {
      throw Exception(
        _parseError(e, 'Failed to create the audit. Please try again.'),
      );
    }
  }

  // PUT /api/audit-plans/{id}
  Future<AuditEntity> updateAudit({
    required String id,
    required String title,
    required List<String> isoTemplates,
    required int year,
    required String description,
    required bool isPriority,
    required List<Map<String, dynamic>> schedules,
  }) async {
    try {
      final body = {
        'title': title,
        'standard': isoTemplates.isNotEmpty ? isoTemplates.first : '',
        'year': year,
        'description': description,
        'priority': isPriority ? 'Priority' : 'Common',
        'schedules': schedules,
      };

      final response = await apiService.client.put(
        '/api/audit-plans/$id',
        data: body,
      );
      return AuditModel.fromJson(response.data['data'] as Map<String, dynamic>);
    } catch (e) {
      throw Exception(
        _parseError(e, 'Failed to update the audit. Please try again.'),
      );
    }
  }

  // DELETE /api/audit-plans/{id}
  Future<void> deleteAudit(String id) async {
    try {
      await apiService.client.delete('/api/audit-plans/$id');
    } catch (e) {
      throw Exception(
        _parseError(e, 'Failed to delete the audit. Please try again.'),
      );
    }
  }
}
