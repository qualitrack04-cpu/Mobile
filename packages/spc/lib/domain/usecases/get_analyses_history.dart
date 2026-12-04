import 'package:core_services/services/paged_result.dart';
import 'package:spc/domain/entities/spc_analysis.dart';
import 'package:spc/domain/repositories/spc_repository.dart';

/// Mengambil satu halaman analisis untuk halaman Analyses History,
/// dengan filter periode dan status.
class GetAnalysesHistory {
  final SpcRepository repository;

  GetAnalysesHistory({required this.repository});

  Future<PagedResult<SpcAnalysisSummary>> call({
    required SpcPeriod period,
    SpcStatus? status,
    String? productName,
    int page = 1,
    int size = 20,
  }) {
    return repository.getHistoryPage(
      period: period,
      status: status,
      productName: productName,
      page: page,
      size: size,
    );
  }
}