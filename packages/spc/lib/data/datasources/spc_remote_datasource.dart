import 'package:core_services/services/api_service.dart';
import 'package:dio/dio.dart';
import 'package:spc/data/models/spc_history_model.dart';
import 'package:spc/domain/entities/spc_analysis.dart';
import 'package:spc/data/models/spc_result_model.dart';
import 'package:core_services/services/paged_result.dart';

String _parseError(Object e, String fallback) {
  if (e is DioException) {
    final data = e.response?.data;
    if (data is Map) {
      if (data.containsKey('errors')) {
        final errors = data['errors'] as Map<String, dynamic>;
        return ApiService.englishErrorMessage(
          errors.values.map((e) => e.toString()).join('\n'),
          fallback: fallback,
        );
      }
      final msg = data['message'] as String?;
      if (msg != null && msg.isNotEmpty) {
        return ApiService.englishErrorMessage(msg, fallback: fallback);
      }
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return 'The request timed out. Check your internet connection.';
    }
    if (e.type == DioExceptionType.connectionError) {
      return 'Could not connect to the server.';
    }
  }
  return fallback;
}

class SpcRemoteDatasource {
  final ApiService apiService;

  SpcRemoteDatasource({required this.apiService});

  Map<String, dynamic> _historyFilters(
    SpcPeriod period,
    SpcStatus? status,
    String? productName,
  ) => {
    'period': period.apiValue,
    if (status != null) 'status': status.apiValue,
    if (productName != null && productName.isNotEmpty)
      'productName': productName,
  };

  /// Satu halaman, untuk daftar yang di-scroll.
  Future<PagedResult<SpcHistoryModel>> getHistoryPage({
    required SpcPeriod period,
    SpcStatus? status,
    String? productName,
    int page = 1,
    int size = Pagination.defaultPageSize,
  }) async {
    try {
      final result = await apiService.getPage(
        '/api/spc/history',
        page: page,
        size: size,
        filters: _historyFilters(period, status, productName),
      );
      return result.map(
        (json) => SpcHistoryModel.fromJson(json as Map<String, dynamic>),
      );
    } catch (e) {
      throw Exception(_parseError(e, 'Failed to load SPC analysis history.'));
    }
  }

  /// Semua halaman, untuk agregasi (chart tren, ringkasan dashboard).
  Future<List<SpcHistoryModel>> getHistory({
    required SpcPeriod period,
    SpcStatus? status,
    String? productName,
  }) async {
    try {
      final raw = await apiService.getAllPages(
        '/api/spc/history',
        filters: _historyFilters(period, status, productName),
      );
      return raw
          .map((json) => SpcHistoryModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception(_parseError(e, 'Failed to load SPC analysis history.'));
    }
  }
  
  Future<SpcResultModel> analyze({
    required String filePath,
    required String fileName,
    required String parameterName,
    required double lsl,
    required double usl,
    double? target,
    String? unit,
    String? description,
  }) async {
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(filePath, filename: fileName),
        'lsl': lsl,
        'usl': usl,
        // Nama field mengikuti signature backend, yang masih memakai
        // `productName` meski di database tersimpan sebagai ParameterName.
        'productName': parameterName,
        'target': ?target,
        if (unit != null && unit.isNotEmpty) 'unit': unit,
        if (description != null && description.isNotEmpty)
          'description': description,
      });

      final response = await apiService.client.post(
        '/api/spc/analyze',
        data: formData,
      );

      return SpcResultModel.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(_parseError(e, 'Failed to analyze SPC data.'));
    }
  }

  /// GET /api/spc-units/dropdown
  ///
  /// Mengembalikan nama unit saja. Daftar kosong berarti gagal atau belum ada
  /// data, dan pemanggil memakai daftar bawaan.
    /// GET /api/admin/spc-units
  ///
  /// Hanya unit aktif. Daftar kosong berarti gagal atau belum ada data.
  Future<List<String>> getUnits() async {
    try {
      final response = await apiService.client.get('/api/admin/spc-units');
      final body = response.data;
      final list = body is List ? body : (body is Map ? body['data'] : null);
      if (list is! List) return [];

      final names = <String>[];
      for (final e in list) {
        if (e is Map && e['isActive'] == false) continue;
        final raw = e is Map
            ? (e['name'] ?? e['symbol'] ?? e['code'] ?? e['unit'])
            : e;
        final name = raw?.toString().trim() ?? '';
        if (name.isNotEmpty && !names.contains(name)) names.add(name);
      }
      return names;
    } catch (_) {
      return [];
    }
  }
  
  /// GET /api/Spc/{id}
  Future<SpcResultModel> getById(String id) async {
    try {
      final response = await apiService.client.get('/api/spc/$id');
      return SpcResultModel.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(_parseError(e, 'Failed to load analysis details.'));
    }
  }
}