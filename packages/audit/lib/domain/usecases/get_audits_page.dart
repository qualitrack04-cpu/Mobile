import 'package:audit/domain/entities/audit_entity.dart';
import 'package:audit/domain/repositories/audit_repository.dart';
import 'package:core_services/services/paged_result.dart';

class GetAuditsPage {
  final AuditRepository repository;

  GetAuditsPage({required this.repository});

  Future<PagedResult<AuditEntity>> call({
    String filter = 'all',
    int page = 1,
    int size = 10,
  }) {
    return repository.getAuditsPage(filter: filter, page: page, size: size);
  }
}