import 'package:core_services/services/api_service.dart';
import 'package:finding/data/datasources/finding_remote_datasource.dart';
import 'package:finding/domain/entities/finding.dart';
import 'package:finding/domain/entities/finding_severity.dart';
import 'package:finding/domain/repositories/finding_repository.dart';
import 'package:core_services/services/paged_result.dart';

class FindingRepositoryImpl implements FindingRepository {
  final FindingRemoteDatasource datasource;

  FindingRepositoryImpl({required this.datasource});

  @override
  Future<List<Finding>> getFindings({FindingStatus? status}) async {
    try {
      return await datasource.getFindings(status: status);
    } catch (e) {
      throw Exception(
        ApiService.englishErrorMessage(
          e,
          fallback: 'Failed to load findings. Please try again.',
        ),
      );
    }
  }

  @override
  Future<PagedResult<Finding>> getFindingsPage({
    String? categoryName,
    int page = 1,
    int size = 10,
  }) async {
    try {
      return await datasource.getFindingsPage(
        categoryName: categoryName,
        page: page,
        size: size,
      );
    } catch (e) {
      throw Exception(
        ApiService.englishErrorMessage(
          e,
          fallback: 'Failed to load findings. Please try again.',
        ),
      );
    }
  }
  
  @override
  Future<Finding> getFindingDetail(String id) async {
    try {
      return await datasource.getFindingDetail(id);
    } catch (e) {
      throw Exception(
        ApiService.englishErrorMessage(
          e,
          fallback: 'Failed to load finding details. Please try again.',
        ),
      );
    }
  }

  @override
  Future<Finding> createFinding({
    required String title,
    required String categoryId,
    required String description,
    String? clauseRef,
    required String department,
    required String reporter,
    String? reporterId,
    String? sessionId,
    String? checklistItemId,
  }) async {
    try {
      return await datasource.createFinding(
        title: title,
        categoryId: categoryId,
        description: description,
        clauseRef: clauseRef,
        department: department,
        reporter: reporter,
        reporterId: reporterId,
        sessionId: sessionId,
        checklistItemId: checklistItemId,
      );
    } catch (e) {
      throw Exception(
        ApiService.englishErrorMessage(
          e,
          fallback: 'Failed to create the finding. Please try again.',
        ),
      );
    }
  }

  @override
  Future<Finding> updateFinding({
    required String id,
    required String title,
    required String categoryId,
    required String description,
    String? clauseRef,
    required String department,
    required String reporter,
    String? reporterId,
  }) async {
    try {
      return await datasource.updateFinding(
        id: id,
        title: title,
        categoryId: categoryId,
        description: description,
        clauseRef: clauseRef,
        department: department,
        reporter: reporter,
        reporterId: reporterId,
      );
    } catch (e) {
      throw Exception(
        ApiService.englishErrorMessage(
          e,
          fallback: 'Failed to update the finding. Please try again.',
        ),
      );
    }
  }

  @override
  Future<void> updateFindingStatus({
    required String id,
    required FindingStatus status,
  }) async {
    try {
      await datasource.updateFindingStatus(id: id, status: status);
    } catch (e) {
      throw Exception(
        ApiService.englishErrorMessage(
          e,
          fallback: 'Failed to update the finding status. Please try again.',
        ),
      );
    }
  }

  @override
  Future<void> deleteFinding(String id) async {
    try {
      await datasource.deleteFinding(id);
    } catch (e) {
      throw Exception(
        ApiService.englishErrorMessage(
          e,
          fallback: 'Failed to delete the finding. Please try again.',
        ),
      );
    }
  }

  @override
  Future<void> uploadEvidence(String findingId, String filePath) async {
    try {
      await datasource.uploadEvidence(findingId, filePath);
    } catch (e) {
      throw Exception(
        ApiService.englishErrorMessage(
          e,
          fallback: 'Failed to upload evidence. Please try again.',
        ),
      );
    }
  }
}