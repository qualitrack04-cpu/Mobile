import 'package:flutter/foundation.dart';
import 'paged_result.dart';

enum LoadStatus { initial, loading, success, failure }

/// Menyimpan state satu daftar berhalaman: item, halaman terakhir,
/// loading, dan error. Satu instance untuk satu daftar.
class PagedLoader<T> extends ChangeNotifier {
  PagedLoader({
    required this.fetch,
    required this.idOf,
    this.pageSize = 10,
  });

  /// Mengambil satu halaman. Dipanggil dengan (page, size).
  final Future<PagedResult<T>> Function(int page, int size) fetch;

  /// Id unik item, untuk membuang duplikat antar halaman.
  final Object Function(T) idOf;
  final int pageSize;

  List<T> items = [];
  LoadStatus status = LoadStatus.initial;
  String? error;
  String? loadMoreError;
  bool isLoadingMore = false;
  bool hasMore = false;
  int totalCount = 0;

  int _page = 0;
  int _generation = 0; // membuang respons lama saat reload
  bool _disposed = false;

  /// True hanya saat pemuatan pertama (belum ada data untuk ditampilkan).
  bool get isFirstLoading =>
      status == LoadStatus.initial ||
      (status == LoadStatus.loading && items.isEmpty);

  /// Muat ulang dari halaman 1. Data lama tetap tampil selama memuat.
  Future<void> reload({bool clear = false}) async {
    final gen = ++_generation;
    if (clear) items = [];
    status = LoadStatus.loading;
    error = null;
    isLoadingMore = false;
    loadMoreError = null;
    _notify();
    try {
      final r = await fetch(1, pageSize);
      if (gen != _generation) return;
      items = r.items;
      _page = 1;
      totalCount = r.totalCount;
      hasMore = r.hasMore;
      status = LoadStatus.success;
    } catch (e) {
      if (gen != _generation) return;
      error = e.toString().replaceFirst('Exception: ', '');
      status = LoadStatus.failure;
    }
    _notify();
  }

  /// Muat halaman berikutnya. [retry] true hanya dari tombol coba lagi.
  Future<void> loadMore({bool retry = false}) async {
    if (status != LoadStatus.success || isLoadingMore || !hasMore) return;
    if (loadMoreError != null && !retry) return;

    final gen = _generation;
    isLoadingMore = true;
    loadMoreError = null;
    _notify();
    try {
      final r = await fetch(_page + 1, pageSize);
      if (gen != _generation) return;
      final seen = items.map(idOf).toSet();
      items = [...items, ...r.items.where((e) => !seen.contains(idOf(e)))];
      _page++;
      totalCount = r.totalCount;
      hasMore = r.hasMore;
    } catch (e) {
      if (gen != _generation) return;
      loadMoreError = e.toString().replaceFirst('Exception: ', '');
    }
    isLoadingMore = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}