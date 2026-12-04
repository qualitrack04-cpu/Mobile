import 'package:dio/dio.dart';
import 'api_service.dart';

class PaginationException implements Exception {
  const PaginationException(this.message);
  final String message;
  @override
  String toString() => message;
}

class PagedResult<T> {
  const PagedResult({
    required this.items,
    required this.totalCount,
    required this.totalPages,
    required this.currentPage,
    required this.pageSize,
  });

  final List<T> items;
  final int totalCount;
  final int totalPages;
  final int currentPage;
  final int pageSize;

  bool get hasMore => currentPage < totalPages;

  PagedResult<R> map<R>(R Function(T) convert) => PagedResult<R>(
        items: items.map(convert).toList(),
        totalCount: totalCount,
        totalPages: totalPages,
        currentPage: currentPage,
        pageSize: pageSize,
      );
}

abstract final class Pagination {
  static const int defaultPageSize = 20;
  static const int maxPageSize = 100;
  static const int maxPageNumber = 1000000;

  /// Header yang hilang dianggap error integrasi, bukan daftar kosong.
  static PagedResult<dynamic> parse(
    Response<dynamic> res, {
    required int page,
    required int size,
  }) {
    final body = res.data;
    final raw = body is List
        ? body
        : (body is Map ? (body['data'] ?? body['items']) : null);
    if (raw is! List) {
      throw const PaginationException('Invalid pagination response body.');
    }

    final total = int.tryParse(res.headers.value('x-total-count') ?? '');
    final pages = int.tryParse(res.headers.value('x-total-pages') ?? '');
    if (total == null || total < 0 || pages == null || pages < 0) {
      throw const PaginationException('Pagination headers are missing.');
    }

    return PagedResult<dynamic>(
      items: raw,
      totalCount: total,
      totalPages: pages,
      currentPage: page,
      pageSize: size,
    );
  }
}

extension ApiServicePaging on ApiService {
  /// Satu halaman. [filters] diterapkan server sebelum pagination.
  Future<PagedResult<dynamic>> getPage(
    String path, {
    int page = 1,
    int size = Pagination.defaultPageSize,
    Map<String, dynamic>? filters,
  }) async {
    assert(page >= 1 && page <= Pagination.maxPageNumber);
    assert(size >= 1 && size <= Pagination.maxPageSize);

    final res = await client.get<dynamic>(
      path,
      queryParameters: {...?filters, 'pageNumber': page, 'pageSize': size},
    );
    return Pagination.parse(res, page: page, size: size);
  }

  /// Mengambil semua halaman secara berurutan. Dipakai untuk agregasi di
  /// sisi klien (tren, ringkasan), bukan untuk daftar yang di-scroll.
  Future<List<dynamic>> getAllPages(
    String path, {
    Map<String, dynamic>? filters,
    int size = Pagination.maxPageSize,
  }) async {
    final all = <dynamic>[];
    var page = 1;
    while (true) {
      final result = await getPage(path, page: page, size: size, filters: filters);
      all.addAll(result.items);
      if (!result.hasMore) return all;
      page++;
    }
  }
}