import 'package:dio/dio.dart';
import 'package:core_services/services/api_service.dart';
import 'package:finding/data/models/finding_model.dart';
import 'package:finding/domain/entities/finding_severity.dart';
import 'package:flutter/foundation.dart';
import 'package:finding/presentation/widgets/finding_category_style.dart';
import 'package:core_services/services/paged_result.dart';

class FindingRemoteDatasource {
  final ApiService apiService;

  FindingRemoteDatasource({required this.apiService});

  /// GET /api/system-config/finding-categories
  ///
  /// Tanpa cache, karena admin bisa menambah, mengubah, atau menonaktifkan
  Future<List<FindingCategory>> getCategories() async {
    final raw = await apiService.getAllPages('/api/system-config/finding-categories');
    final active = <FindingCategory>[];
    final all = <FindingCategory>[];
    for (final e in raw) {
      if (e is! Map) continue;

      final id = e['id']?.toString() ?? '';
      final name =
          (e['name'] ?? e['categoryName'] ?? e['title'])?.toString().trim() ??
          '';
      if (id.isEmpty || name.isEmpty) continue;

      final hex =
          (e['hexaCode'] ?? e['hexCode'] ?? e['color'])?.toString().trim();

      final category = FindingCategory(
        id: id,
        name: name,
        colorHex: (hex == null || hex.isEmpty) ? null : hex,
      );

      all.add(category);
      if (e['isActive'] == false) continue;
      if (active.any((c) => c.id == id)) continue;
      active.add(category);
    }

    // Finding lama bisa memakai kategori yang sudah dinonaktifkan,
    // jadi warnanya tetap didaftarkan.
    FindingCategoryStyle.register(all);
    return active;
  }

  /// Memuat warna kategori saja. Gagal diam-diam: warna lama tetap dipakai.
  Future<void> syncCategoryColors() async {
    try {
      await getCategories();
    } catch (_) {}
  }

  Future<List<Map<String, String>>> getEvidences(String findingId) async {
    try {
      final data = await apiService.getAllPages('/api/uploads/finding/$findingId');
      return data.map((e)  {
        final urlStr = e['url'] as String;
        final id = e['id'] as String? ?? e['fileId'] as String? ?? '';
        var fullUrl =
            urlStr.startsWith('http') ? urlStr : '${ApiService.baseUrl}$urlStr';

        if (fullUrl.startsWith('http://backendqualitrack')) {
          fullUrl = fullUrl.replaceFirst('http://', 'https://');
        }

        return {'id': id, 'url': fullUrl};
      }).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> uploadEvidence(String findingId, String filePath) async {
    final fileName = filePath.split('/').last;
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath, filename: fileName),
    });
    await apiService.client.post(
      '/api/uploads/finding/$findingId',
      data: formData,
    );
  }

  Future<void> deleteEvidence(String fileId) async {
    await apiService.client.delete('/api/uploads/$fileId');
  }

  Future<List<FindingModel>> getFindings({FindingStatus? status}) async {
    final data = await apiService.getAllPages(
      '/api/findings',
      filters: {if (status != null) 'status': status.toBackendString()},
    );
    final findings = data
        .map((json) => FindingModel.fromJson(json as Map<String, dynamic>))
        .toList();

    try {
      final capaData = await apiService.getAllPages('/api/capas');
      final capaMap = <String, Map<String, dynamic>>{};
      for (final capa in capaData) {
        final fId = capa['findingId'] as String?;
        if (fId != null) {
          capaMap[fId] = capa as Map<String, dynamic>;
        }
      }

      for (int i = 0; i < findings.length; i++) {
        final finding = findings[i];
        DateTime? closedTime = finding.capaClosedAt;
        bool isCapaClosed = finding.isCapaClosed;

        final capa = capaMap[finding.id];
        if (capa != null) {
          final statusRaw = capa['status'];
          const statusIntMap = {
            0: 'Open',
            1: 'In Progress',
            2: 'Pending Verification',
            3: 'Closed',
          };
          const statusStrMap = {
            'Open': 'Open',
            'InProgress': 'In Progress',
            'PendingVerification': 'Pending Verification',
            'Closed': 'Closed',
          };
          final statusStr =
              statusRaw is int
                  ? (statusIntMap[statusRaw] ?? 'Open')
                  : statusStrMap[statusRaw as String? ?? ''] ?? 'Open';

          isCapaClosed = (statusStr == 'Closed');

          if (isCapaClosed) {
            final verifiedAtStr = capa['closeOut']?['verifiedAt'] as String?;
            final closedAtStr = capa['closedAt'] as String?;

            if (closedAtStr != null && closedAtStr.isNotEmpty) {
              var dateStr = closedAtStr;
              if (!dateStr.endsWith('Z')) dateStr += 'Z';
              closedTime = DateTime.tryParse(dateStr);
            } else if (verifiedAtStr != null && verifiedAtStr.isNotEmpty) {
              var dateStr = verifiedAtStr;
              if (!dateStr.endsWith('Z')) dateStr += 'Z';
              closedTime = DateTime.tryParse(dateStr);
            }
          }
        }

        findings[i] = FindingModel(
          id: finding.id,
          sessionId: finding.sessionId,
          title: finding.title, // BARU
          category: finding.category,
          description: finding.description,
          clauseRef: finding.clauseRef,
          foundAt: finding.foundAt,
          status: finding.status,
          department: finding.department,
          reporter: finding.reporter,
          reporterId: finding.reporterId,
          isCapaClosed: isCapaClosed,
          capaClosedAt: closedTime,
        );
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error merging CAPA data into findings: $e');
      }
    }

    return findings;
  }

  /// Satu halaman finding untuk daftar operasional. Urutan, filter 24 jam,
  /// dan status CAPA sudah diurus server, jadi /api/capas tidak dipanggil.
  Future<PagedResult<FindingModel>> getFindingsPage({
    String? categoryName,
    int page = 1,
    int size = 10,
  }) async {
    final result = await apiService.getPage(
      '/api/findings',
      page: page,
      size: size,
      filters: {
        'operational': true,
        if (categoryName != null && categoryName.isNotEmpty)
          'categoryName': categoryName,
      },
    );
    return result.map(
      (json) => FindingModel.fromJson(json as Map<String, dynamic>),
    );
  }
  
  Future<FindingModel> getFindingDetail(String id) async {
    final response = await apiService.client.get('/api/findings/$id');
    return FindingModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<FindingModel> createFinding({
    required String title, // BARU
    required String categoryId,
    required String description,
    String? clauseRef, // opsional
    required String department,
    required String reporter,
    String? reporterId,
    String? sessionId,
    String? checklistItemId,
  }) async {
    final response = await apiService.client.post(
      '/api/findings',
      data: {
        'title': title, // sebelumnya: description
        'department': department,
        'sessionId': sessionId,
        'checklistItemId': checklistItemId,
        'categoryId': categoryId,
        'description': description,
        if (clauseRef != null && clauseRef.trim().isNotEmpty)
          'clauseRef': clauseRef.trim(),
        'reporterName': reporter,
        if (reporterId != null && reporterId.isNotEmpty && reporterId != 'null')
          'reporterId': reporterId,
      },
    );
    return FindingModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<FindingModel> updateFinding({
    required String id,
    required String title, // BARU
    required String categoryId,
    required String description,
    String? clauseRef, // opsional
    required String department,
    required String reporter,
    String? reporterId,
  }) async {
    final response = await apiService.client.put(
      '/api/findings/$id',
      data: {
        'title': title, // sebelumnya: description
        'department': department,
        'categoryId': categoryId,
        'description': description,
        // Tetap dikirim (bisa kosong) supaya clause yang dihapus ikut terhapus.
        'clauseRef': clauseRef?.trim() ?? '',
        'reporterName': reporter,
        if (reporterId != null && reporterId.isNotEmpty && reporterId != 'null')
          'reporterId': reporterId,
      },
    );
    return FindingModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> updateFindingStatus({
    required String id,
    required FindingStatus status,
  }) async {
    await apiService.client.patch(
      '/api/findings/$id/status',
      data: status.toBackendString(),
    );
  }

  Future<void> deleteFinding(String id) async {
    await apiService.client.delete('/api/findings/$id');
  }
}