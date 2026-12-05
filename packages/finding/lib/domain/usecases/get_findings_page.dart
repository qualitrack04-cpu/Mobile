import 'package:core_services/services/paged_result.dart';
import 'package:finding/domain/entities/finding.dart';
import 'package:finding/domain/repositories/finding_repository.dart';

class GetFindingsPage {
  final FindingRepository repository;

  GetFindingsPage({required this.repository});

  Future<PagedResult<Finding>> call({
    String? categoryName,
    int page = 1,
    int size = 10,
  }) {
    return repository.getFindingsPage(
      categoryName: categoryName,
      page: page,
      size: size,
    );
  }
}