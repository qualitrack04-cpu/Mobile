import 'package:capa/domain/entities/capa.dart';
import 'package:capa/domain/repositories/capa_repository.dart';
import 'package:core_services/services/paged_result.dart';

class GetCapasPage {
  final CapaRepository repository;

  GetCapasPage({required this.repository});

  Future<PagedResult<Capa>> call({int page = 1, int size = 10}) {
    return repository.getCapasPage(page: page, size: size);
  }
}