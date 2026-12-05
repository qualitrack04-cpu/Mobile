import 'package:capa/domain/entities/capa.dart';
import 'package:core_services/services/paged_result.dart';

abstract class CapaRepository {
  Future<List<Capa>> getCapas();
  Future<PagedResult<Capa>> getCapasPage({int page = 1, int size = 10});
  Future<Capa> getCapaDetail(String id);

  Future<Capa> createCapa({
    required String findingId,
    required String rootCause,
    required String correctiveAction,
    required String preventiveAction,
    required String picId,
    required DateTime deadline,
    required String status,
  });

  Future<Capa> updateCapa({
    required String id,
    required String rootCause,
    required String correctiveAction,
    required String preventiveAction,
    required String picId,
    required DateTime deadline,
    required String status,
  });

  // ✅ method baru untuk update status dari card
  Future<void> updateCapaStatus({
    required String id,
    required String status,
  });

  Future<void> closeoutCapa({
    required String id,
    required bool isEffective,
    required String verificationNotes,
    required String verifiedById,
  });
}