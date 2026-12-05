import 'package:get_it/get_it.dart';
import 'package:core_services/services/api_service.dart';
import 'package:core_services/services/auth_service.dart';
import 'package:core_services/services/quality_score_service.dart';
import 'package:core_services/services/profile_service.dart';
import 'package:core_services/services/dashboard_service.dart';

// Finding
import 'package:finding/data/datasources/finding_remote_datasource.dart';
import 'package:finding/data/repositories/finding_repository_impl.dart';
import 'package:finding/domain/repositories/finding_repository.dart';
import 'package:finding/domain/usecases/create_finding.dart';
import 'package:finding/domain/usecases/update_finding.dart';
import 'package:finding/presentation/bloc/finding_bloc.dart';
import 'package:finding/domain/usecases/get_findings_page.dart';

// CAPA
import 'package:capa/data/datasources/capa_remote_datasource.dart';
import 'package:capa/data/repositories/capa_repository_impl.dart';
import 'package:capa/domain/repositories/capa_repository.dart';
import 'package:capa/domain/usecases/get_capas.dart';
import 'package:capa/domain/usecases/get_capa_detail.dart';
import 'package:capa/domain/usecases/create_capa.dart';
import 'package:capa/domain/usecases/closeout_capa.dart';
import 'package:capa/presentation/bloc/capa_bloc.dart';
import 'package:capa/domain/usecases/get_capas_page.dart';

// Audit
import 'package:audit/data/datasources/audit_remote_datasource.dart';
import 'package:audit/data/datasources/checklist_remote_datasource.dart';
import 'package:audit/data/datasources/auditor_remote_datasource.dart';
import 'package:audit/data/repositories/audit_repository_impl.dart';
import 'package:audit/data/repositories/checklist_repository_impl.dart';
import 'package:audit/domain/repositories/audit_repository.dart';
import 'package:audit/domain/repositories/checklist_repository.dart';
import 'package:audit/domain/usecases/get_audits.dart';
import 'package:audit/domain/usecases/create_audit.dart';
import 'package:audit/domain/usecases/update_audit.dart';
import 'package:audit/domain/usecases/mark_audit_finished.dart';
import 'package:audit/domain/usecases/get_checklist.dart';
import 'package:audit/domain/usecases/get_auditors.dart';
import 'package:audit/domain/usecases/submit_checklist.dart';
import 'package:audit/presentation/bloc/audit_bloc.dart';
import 'package:core_services/services/report_pdf_service.dart';
import 'package:core_services/services/department_service.dart';
import 'package:audit/domain/usecases/get_audits_page.dart';

//SPC
import 'package:spc/data/datasources/spc_remote_datasource.dart';
import 'package:spc/data/repositories/spc_repository_impl.dart';
import 'package:spc/domain/repositories/spc_repository.dart';
import 'package:spc/domain/usecases/analyze_spc.dart';
import 'package:spc/domain/usecases/get_analyses_history.dart';
import 'package:spc/domain/usecases/get_recent_analyses.dart';
import 'package:spc/domain/usecases/get_spc_trends.dart';
import 'package:spc/presentation/bloc/new_analysis_bloc.dart';
import 'package:spc/presentation/bloc/spc_bloc.dart';
import 'package:spc/presentation/bloc/spc_history_bloc.dart';
import 'package:spc/domain/usecases/get_analysis_detail.dart';
import 'package:spc/domain/usecases/get_spc_status_summary.dart';

import 'package:core_services/services/system_config_service.dart';

final sl = GetIt.instance;

Future<void> init() async {
  sl.registerLazySingleton(() => SystemConfigService(apiService: sl()));
  sl.registerLazySingleton(() => DepartmentService(apiService: sl()));
  // ===== FINDING =====
  sl.registerLazySingleton(() => FindingRemoteDatasource(apiService: sl()));

  sl.registerLazySingleton<FindingRepository>(
    () => FindingRepositoryImpl(datasource: sl()),
  );

  sl.registerLazySingleton(() => CreateFinding(repository: sl()));
  sl.registerLazySingleton(() => UpdateFinding(repository: sl())); // ✅ BARU
  sl.registerLazySingleton(() => GetFindingsPage(repository: sl()));
  
  sl.registerLazySingleton(
    () => FindingBloc(
      repository: sl(),
      createFinding: sl(),
      updateFinding: sl(), // ✅ BARU
    ),
  );

  // ===== CAPA =====
  sl.registerLazySingleton(() => CapaRemoteDatasource(apiService: sl()));

  sl.registerLazySingleton<CapaRepository>(
    () => CapaRepositoryImpl(datasource: sl()),
  );

  sl.registerLazySingleton(() => GetCapas(repository: sl()));
  sl.registerLazySingleton(() => GetCapaDetail(repository: sl()));
  sl.registerLazySingleton(() => GetCapasPage(repository: sl()));
  sl.registerLazySingleton(() => CreateCapa(repository: sl()));
  sl.registerLazySingleton(() => CloseoutCapa(repository: sl()));

  sl.registerLazySingleton(
    () => CapaBloc(
      getCapas: sl(),
      getCapaDetail: sl(),
      createCapa: sl(),
      closeoutCapa: sl(),
      repository: sl(),
    ),
  );

  // ===== AUDIT =====
  sl.registerLazySingleton(() => ApiService());
  sl.registerLazySingleton(() => AuthService(apiService: sl()));
  sl.registerLazySingleton(() => QualityScoreService(apiService: sl()));
  sl.registerLazySingleton(() => ProfileService(apiService: sl()));
  sl.registerLazySingleton(() => DashboardService(apiService: sl()));
  sl.registerLazySingleton(() => ReportPdfService(apiService: sl()));
  sl.registerLazySingleton(() => AuditRemoteDatasource(apiService: sl()));
  sl.registerLazySingleton(() => ChecklistRemoteDatasource(apiService: sl()));
  sl.registerLazySingleton(() => AuditorRemoteDatasource(apiService: sl()));

  sl.registerLazySingleton<AuditRepository>(
    () => AuditRepositoryImpl(datasource: sl()),
  );
  sl.registerLazySingleton<ChecklistRepository>(
    () => ChecklistRepositoryImpl(datasource: sl()),
  );

  // Usecases
  sl.registerLazySingleton(() => GetAudits(repository: sl()));
  sl.registerLazySingleton(() => GetAuditsPage(repository: sl()));
  sl.registerLazySingleton(() => CreateAudit(repository: sl()));
  sl.registerLazySingleton(() => UpdateAudit(repository: sl()));
  sl.registerLazySingleton(() => MarkAuditFinished(repository: sl()));
  sl.registerLazySingleton(() => GetChecklist(repository: sl()));
  sl.registerLazySingleton(() => GetAuditors(datasource: sl()));
  sl.registerLazySingleton(() => SubmitChecklist(repository: sl()));

  // BLoC
  sl.registerLazySingleton(
    () => AuditBloc(
      repository: sl(),
      getAudits: sl(),
      createAudit: sl(),
      updateAudit: sl(),
      markAuditFinished: sl(),
      getChecklist: sl(),
      getAuditors: sl(),
      submitChecklist: sl(),
    ),
  );

  //SPC
  // ===== SPC =====
  sl.registerLazySingleton(() => SpcRemoteDatasource(apiService: sl()));

  sl.registerLazySingleton<SpcRepository>(
    () => SpcRepositoryImpl(datasource: sl()),
  );

  sl.registerLazySingleton(() => GetSpcTrends(repository: sl()));
  sl.registerLazySingleton(() => GetRecentAnalyses(repository: sl()));
  sl.registerLazySingleton(() => GetAnalysesHistory(repository: sl()));
  sl.registerLazySingleton(() => AnalyzeSpc(repository: sl()));

  // Factory, bukan singleton: tiap halaman menutup bloc-nya saat dispose,
  // jadi setiap kali dibuka harus dapat instance baru.
  sl.registerFactory(
    () => SpcBloc(getSpcTrends: sl(), getRecentAnalyses: sl()),
  );

  sl.registerFactory(() => SpcHistoryBloc(getAnalysesHistory: sl()));

  sl.registerFactory(() => NewAnalysisBloc(analyzeSpc: sl()));
  sl.registerLazySingleton(() => GetAnalysisDetail(repository: sl()));
  sl.registerLazySingleton(() => GetSpcStatusSummary(repository: sl()));
}
