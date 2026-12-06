import 'package:core_services/services/api_service.dart';
import 'package:audit/data/models/checklist_model.dart';
import 'package:audit/domain/entities/checklist_entity.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:core_services/services/checklist_template.dart';
import 'package:core_services/services/paged_result.dart';

class ChecklistRemoteDatasource {
  final ApiService apiService;

  ChecklistRemoteDatasource({required this.apiService});

  // GET /api/checklist?standard=ISO9001&department=Warehouse
  // Lalu ambil items dari GET /api/checklist/{id}/items
  /// Mencari id template yang cocok dengan ISO + department, dengan
  /// pencocokan toleran (ISO14001 = ISO 14001:2015, Produksi = Production).
  Future<String?> findChecklistId({
    required String isoTemplate,
    required String department,
  }) async {
    try {
      final all = await ChecklistTemplateInfo.fetchAll(apiService);
      final matches =
          all.where((t) => t.matches(isoTemplate, department)).toList();
      if (matches.isEmpty) return null;

      // Utamakan template yang punya item. Kalau semuanya kosong,
      // tetap kembalikan yang pertama supaya muncul "No checklist available".
      final withItems = matches.where((t) => (t.itemCount ?? 1) > 0);
      return (withItems.isNotEmpty ? withItems.first : matches.first).id;
    } catch (e) {
      if (kDebugMode) debugPrint('Error findChecklistId: $e');
    }
    return null;
  }

  Future<List<ChecklistEntity>> getChecklistFor({
    required String isoTemplate,
    required String department,
  }) async {
    try {
      final checklistId = await findChecklistId(
        isoTemplate: isoTemplate,
        department: department,
      );
      if (checklistId == null) return [];

      // getChecklistFor: ganti blok itemsResponse/itemsBody/items
      final items = await apiService.getAllPages(
        '/api/checklists/$checklistId/items',
      );

      return items.map((item) {
        final json = item as Map<String, dynamic>;
        return ChecklistModel(
          id: json['id'].toString(),
          title: json['question'] as String? ?? '',
          description: json['description'] as String? ?? '',
          category: department,
          isPassed: null,
          hasFinding: false,
        );
      }).toList();
    } catch (e) {
      if (kDebugMode) debugPrint('Error getChecklistFor: $e');
      throw Exception(
        ApiService.englishErrorMessage(
          e,
          fallback: 'Failed to load the checklist. Please try again.',
        ),
      );
    }
  }

  // POST /api/AuditSession/{sessionId}/summary
  Future<void> submitAuditSummary({
    required String sessionId,
    required String content,
  }) async {
    try {
      await apiService.client.post(
        '/api/audit-sessions/$sessionId/summary',
        data: {'content': content},
      );
    } catch (e) {
      // Abaikan jika summary sudah pernah disubmit
    }
  }

  // GET /api/AuditSession/{sessionId}/summary
  Future<String?> getAuditSummary(String sessionId) async {
    try {
      final response = await apiService.client.get(
        '/api/audit-sessions/$sessionId/summary',
      );
      return response.data['data']['content'] as String?;
    } catch (e) {
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> getChecklistResponses(
    String sessionId,
  ) async {
    try {
      final dataList = await apiService.getAllPages(
        '/api/audit-responses/by-session/$sessionId',
      );
      return dataList.cast<Map<String, dynamic>>();
    } catch (e) {
      throw Exception(
        ApiService.englishErrorMessage(
          e,
          fallback: 'Failed to load checklist responses. Please try again.',
        ),
      );
    }
  }

  Future<List<String>> getEvidencesForResponse(String responseId) async {
    try {
      final dataList = await apiService.getAllPages(
        '/api/uploads/audit-response/$responseId',
      );
      return dataList.map((e) => e['url'] as String).toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<String>> getEvidencesForFinding(String findingId) async {
    try {
      final data = await apiService.getAllPages(
        '/api/uploads/finding/$findingId',
      );
      return data.map((e) => e['url'] as String).toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getFindingsBySession(
    String sessionId,
  ) async {
    try {
      final dataList = await apiService.getAllPages(
        '/api/findings/by-session/$sessionId',
      );
      return dataList.cast<Map<String, dynamic>>();
    } catch (e) {
      return [];
    }
  }

  // POST /api/audit-sessions
  Future<String> createAuditSession({
    required String scheduleId,
    required String checklistId,
  }) async {
    try {
      final response = await apiService.client.post(
        '/api/audit-sessions',
        data: {'scheduleId': scheduleId, 'checklistId': checklistId},
      );
      final data = response.data['data'] as Map<String, dynamic>;

      // Ambil id (bisa huruf kecil 'id', camelCase 'sessionId', atau PascalCase 'Id'/'SessionId')
      final dynamic rawId =
          data['sessionId'] ?? data['SessionId'] ?? data['id'] ?? data['Id'];

      if (rawId == null) {
        throw Exception(
          "The server did not return a session ID. Server data: $data",
        );
      }
      return rawId.toString();
    } catch (e) {
      throw Exception(
        ApiService.englishErrorMessage(
          e,
          fallback: 'Failed to create the audit session. Please try again.',
        ),
      );
    }
  }

  // POST /api/audit-responses/batch  →  simpan semua jawaban PASS/FAIL
  // PATCH /api/audit-sessions/{id}/complete  →  tandai sesi selesai
  Future<void> submitChecklistResponses({
    required String sessionId,
    required List<ChecklistEntity> checklists,
  }) async {
    try {
      // Step 1: Kirim semua jawaban
      final responses =
          checklists
              .map(
                (c) => {
                  'checklistItemId': c.id,
                  'isPassed': c.isPassed ?? false,
                  'notes': null,
                },
              )
              .toList();

      await apiService.client.post(
        '/api/audit-responses/batch',
        data: {'sessionId': sessionId, 'responses': responses},
      );

      // (Dihapus: Step 2: Tandai sesi selesai) -> Pindah ke saat Create PDF
    } catch (e) {
      if (e is DioException && e.response != null) {
        final data = e.response?.data;
        if (data is Map) {
          final msg =
              data['message']?.toString() ??
              data['title']?.toString() ??
              data.toString();
          // Jika backend menolak karena session sudah selesai, abaikan error ini (lanjutkan ke Preview)
          if (msg.toLowerCase().contains('sudah selesai')) {
            return;
          }
          throw Exception(
            ApiService.englishErrorMessage(
              msg,
              fallback: 'Failed to save checklist responses. Please try again.',
            ),
          );
        }
        throw Exception(
          ApiService.englishErrorMessage(
            data,
            fallback: 'Failed to save checklist responses. Please try again.',
          ),
        );
      }
      throw Exception(
        ApiService.englishErrorMessage(
          e,
          fallback: 'Failed to save checklist responses. Please try again.',
        ),
      );
    }
  }

  // Fungsi baru khusus untuk menandai audit selesai (setelah PDF digenerate)
  Future<void> markSessionComplete(String sessionId) async {
    try {
      await apiService.client.patch('/api/audit-sessions/$sessionId/complete');
    } catch (e) {
      throw Exception(
        ApiService.englishErrorMessage(
          e,
          fallback: 'Failed to mark the session as complete. Please try again.',
        ),
      );
    }
  }

  // GET /api/audit-responses/by-session/{sessionId}
  // Ambil jawaban yang sudah tersimpan untuk sesi ini
  Future<Map<String, Map<String, dynamic>>> getExistingResponses(
    String sessionId,
  ) async {
    try {
      final data = await apiService.getAllPages(
        '/api/audit-responses/by-session/$sessionId',
      );

      // Kembalikan Map<checklistItemId, isPassed>
      return {
        for (final r in data)
          (r['checklistItemId'] as String): {
            'isPassed': r['isPassed'] as bool? ?? false,
            'responseId': r['id'] as String?,
          },
      };
    } catch (e) {
      return {}; // Kalau gagal, anggap belum ada progress
    }
  }

  // GET /api/findings/by-session/{sessionId}
  // Ambil findings yang terkait dengan sesi ini
  Future<Map<String, Map<String, dynamic>>> getExistingFindings(
    String sessionId,
  ) async {
    try {
      final data = await apiService.getAllPages(
        '/api/findings/by-session/$sessionId',
      );

      // Kembalikan Map<checklistItemId, findingJson>
      final result = <String, Map<String, dynamic>>{};
      for (final f in data) {
        final itemId = f['checklistItemId'] as String?;
        if (itemId != null) {
          result[itemId] = f as Map<String, dynamic>;
        }
      }
      return result;
    } catch (e) {
      return {};
    }
  }

  // Auto-save setiap kali user tap Pass/Fail (bukan final submit)
  // POST /api/audit-responses/progress — satu item per call
  Future<void> saveProgress({
    required String sessionId,
    required String checklistItemId,
    required bool isPassed,
  }) async {
    try {
      await apiService.client.post(
        '/api/audit-responses/progress',
        data: {
          'sessionId': sessionId,
          'checklistItemId': checklistItemId,
          'isPassed': isPassed,
          'notes': null,
        },
      );
    } catch (_) {
      // Silent fail — jangan crash
    }
  }

  Future<String?> uploadAuditEvidence(
    String responseId,
    String filePath,
  ) async {
    try {
      // CEGAH PENUMPUKAN: Hapus evidence lama di backend sebelum upload yang baru
      await deleteAuditEvidence(responseId);

      String fileName = filePath.split('/').last;
      FormData formData = FormData.fromMap({
        "file": await MultipartFile.fromFile(filePath, filename: fileName),
      });

      final response = await apiService.client.post(
        '/api/uploads/audit-response/$responseId',
        data: formData,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final url = response.data['url'] as String?;
        return url == null ? null : ApiService.fixImageUrl(url);
      }
      return null;
    } catch (e) {
      if (e is DioException) {
        debugPrint(
          'UPLOAD EVIDENCE ERROR type=${e.type} '
          'status=${e.response?.statusCode} data=${e.response?.data}',
        );
      } else {
        debugPrint('UPLOAD EVIDENCE ERROR $e');
      }
      return null;
    }
  }

  Future<String?> getAuditEvidence(String responseId) async {
    try {
      final data = await apiService.getAllPages(
        '/api/uploads/audit-response/$responseId',
      );
      if (data.isNotEmpty) {
        final url = data.first['url'] as String?;
        return url == null ? null : ApiService.fixImageUrl(url);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<void> deleteAuditEvidence(String responseId) async {
    try {
      final data = await apiService.getAllPages(
        '/api/uploads/audit-response/$responseId',
      );

      // 2. Hapus semuanya satu per satu dari database backend
      for (var item in data) {
        final fileId = item['id'];
        if (fileId != null) {
          await apiService.client.delete('/api/uploads/$fileId');
        }
      }
    } catch (e) {
      // Silent fail
    }
  }
}
