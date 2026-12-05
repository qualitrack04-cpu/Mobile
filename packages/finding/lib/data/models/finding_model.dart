import 'package:finding/domain/entities/finding.dart';
import 'package:finding/domain/entities/finding_severity.dart';
import 'package:core/core.dart';

class FindingModel extends Finding {
  const FindingModel({
    required super.id,
    super.sessionId,
    required super.title,
    required super.category,
    required super.description,
    super.clauseRef,
    required super.foundAt,
    required super.status,
    required super.department,
    required super.reporter,
    required super.reporterId,
    super.isCapaClosed,
    super.capaClosedAt,
  });

  factory FindingModel.fromJson(Map<String, dynamic> json) {
    bool isCapaClosed = false;
    DateTime? capaClosedAt;

    if (json['capa'] != null) {
      final capaJson = json['capa'];
      final statusRaw = capaJson['status'];
      isCapaClosed = statusRaw == 3 || statusRaw == 'Closed';

      if (capaJson['closeOut'] != null &&
          capaJson['closeOut']['verifiedAt'] != null) {
        capaClosedAt = DateTime.tryParse(
          capaJson['closeOut']['verifiedAt'].toString(),
        );
      } else if (capaJson['closedAt'] != null) {
        capaClosedAt = DateTime.tryParse(capaJson['closedAt'].toString());
      }
    } else {
      // Backend mengirim isCapaClosed langsung. Status CAPA bisa berupa
      // nama yang dikonfigurasi admin, jadi tidak dibandingkan ke "Closed"
      // kalau flag-nya tersedia.
      final flag = json['isCapaClosed'];
      if (flag is bool) {
        isCapaClosed = flag;
      } else if (json['capaStatus'] != null) {
        final statusRaw = json['capaStatus'];
        isCapaClosed = statusRaw == 3 || statusRaw == 'Closed';
      }
      if (json['capaClosedAt'] != null) {
        try {
          // Backend mengirim UTC, kadang tanpa "Z".
          capaClosedAt = AppClock.parseUtc(json['capaClosedAt'].toString());
        } catch (_) {}
      }
    }

    return FindingModel(
      id: json['id'] as String,
      sessionId: json['sessionId'] as String?,
      title: json['title'] as String? ?? '',
      category: FindingCategory(
        id: (json['categoryId'] ?? '').toString(),
        name: (json['categoryName'] ?? json['category'] ?? '').toString(),
      ),
      description: json['description'] as String? ?? '',
      clauseRef: json['clauseRef'] as String? ?? '',
      foundAt: AppClock.parseUtc(json['foundAt'] as String),
      status: FindingStatus.fromString(json['status'] as String),
      department: json['department'] as String,
      reporter: json['reporterName'] as String? ?? '',
      reporterId: json['reporterId'] as String? ?? '',
      isCapaClosed: isCapaClosed,
      capaClosedAt: capaClosedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'categoryId': category.id,
      'description': description,
      if (clauseRef.isNotEmpty) 'clauseRef': clauseRef,
      'department': department,
      'reporterName': reporter,
      'reporterId': reporterId,
    };
  }
}