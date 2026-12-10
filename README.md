# Dokumentasi Mobile QualiTrack

*Dokumentasi teknis aplikasi mobile (Flutter) · Versi aplikasi 3.3.0+13 · Disusun 9 Desember 2026*

## 1\. Ringkasan Proyek

QualiTrack (“Precision Quality & Audit Management”) adalah aplikasi mobile untuk mengelola mutu dan audit internal. Pengguna dapat menjadwalkan dan menjalankan audit berbasis standar ISO, mencatat temuan beserta foto bukti, menindaklanjutinya lewat CAPA, memantau skor kepatuhan, serta menganalisis kapabilitas proses dengan Statistical Process Control (SPC). Seluruh data disimpan di backend; aplikasi mobile bertindak sebagai klien REST API.

### 1.1 Informasi Umum

| Item | Keterangan |
| :---- | :---- |
| Nama aplikasi | QualiTrack |
| Framework | Flutter (Dart) |
| Struktur | Monorepo multi-package (`packages/*`) dengan Clean Architecture per fitur |
| State management | BLoC (`flutter_bloc`), `ChangeNotifier`, dan `FutureBuilder` |
| Dependency injection | `get_it` (`lib/injector.dart`) |
| Jaringan | `dio` dengan JWT Bearer token |
| URL backend | `https://api.qualitrack.my.id` (konstanta `ApiService.baseUrl`) |
| Platform utama | Android |

### 1.2 Fitur Utama

- **Autentikasi dan profil:** login, registrasi dengan verifikasi OTP email, lupa dan reset password, serta edit profil (nama, foto, ganti email dengan OTP, ganti password).  
- **Dashboard:** tren skor kualitas, jadwal audit (daftar dan kalender), skor kepatuhan per departemen, ringkasan Audit dan CAPA, ringkasan SPC, serta daftar laporan audit (PDF).  
- **Audit:** rencana audit (buat, ubah, hapus), checklist Pass/Fail dengan temuan dan bukti foto, ringkasan audit, pratinjau laporan, dan pembuatan PDF.  
- **Finding:** daftar temuan dengan filter kategori, form buat dan ubah, bukti foto, serta halaman detail dengan galeri.  
- **CAPA:** daftar CAPA dengan perubahan status, pembuatan CAPA dari temuan, dan halaman detail.  
- **SPC:** unggah data Excel, hasil analisis (Mean, Cp, Cpk, status, control chart), riwayat analisis, dan tren bulanan.

## 2\. Teknologi dan Persyaratan

### 2.1 Persyaratan Lingkungan

- **Perangkat pengembangan:** Android Studio atau VS Code dengan plugin Flutter dan Dart, serta emulator atau perangkat Android.  
- **Jaringan:** semua data berasal dari API, dan `google_fonts` mengunduh font Inter saat pertama kali dipakai.

### 2.2 Dependensi Utama

| Library | Constraint | Fungsi | Dipakai oleh |
| :---- | :---- | :---- | :---- |
| `flutter_bloc` | ^8.1.3 | State management BLoC | audit, capa, finding, spc, dashboard |
| `equatable` | ^2.0.5 | Perbandingan nilai untuk event, state, dan entity | audit, capa, finding, spc |
| `get_it` | ^7.6.4 | Dependency injection | root dan semua fitur |
| `dio` | ^5.4.0 | HTTP client | core, core\_services, semua fitur |
| `shared_preferences` | ^2.3.0 | Penyimpanan lokal (token, profil, cache config) | hampir semua package |
| `google_fonts` | ^8.1.0 | Font Inter | seluruh UI |
| `skeletonizer` | ^2.1.3 | Efek skeleton saat loading | audit, capa, finding, spc, dashboard |
| `image_picker` | ^1.2.2 | Kamera dan galeri | audit, auth, finding, root |
| `file_picker` | ^8.1.2 | Memilih file Excel | spc, root |
| `fl_chart` | ^1.1.1 | Grafik garis tren kualitas | dashboard |
| `pdfx` | ^2.9.2 | Thumbnail halaman PDF | core |
| `flutter_local_notifications` | ^21.0.0 | Notifikasi unduhan | core\_services |
| `permission_handler` | ^12.0.3 | Izin notifikasi | core\_services, root |
| `open_filex` | ^4.7.0 | Membuka file PDF | core\_services, audit, dashboard, root |
| `path_provider` | ^2.1.5 | Direktori penyimpanan file | core\_services, audit, dashboard |
| `dotted_border` | ^3.1.0 | Border putus-putus | audit, root |
| `flutter_launcher_icons` | ^0.14.1 | Pembuat ikon aplikasi (dev dependency) | root |

## 3\. Struktur Proyek

### 3.1 Struktur Root

```
mobile/
├── lib/
│   ├── main.dart            # entry point, MaterialApp, rute '/dashboard'
│   ├── splash_screen.dart   # inisialisasi dan penentuan halaman awal
│   └── injector.dart        # registrasi dependency (GetIt)
├── assets/icon/             # Q.png, splash.png, QualiTrack.png
├── packages/
│   ├── core/                # design token, util UI, AppClock, FormGuard
│   ├── core_services/       # ApiService, service lintas fitur, paginasi,
│   ├── auth/                # login, registrasi, OTP, profil
│   ├── dashboard/           # dashboard dan navigasi tab utama
│   ├── audit/               # rencana audit, checklist, laporan
│   ├── finding/             # temuan dan bukti foto
│   ├── capa/                # tindakan korektif dan preventif
│   └── spc/                 # analisis SPC
└── pubspec.yaml
```

### 3.2 Struktur di Dalam Setiap Fitur

```
packages/{fitur}/lib/
├── data/
│   ├── datasources/     # pemanggilan API (Dio)
│   ├── models/          # fromJson dan toJson, turunan entity
│   └── repositories/    # implementasi repository
├── domain/
│   ├── entities/        # objek bisnis
│   ├── repositories/    # kontrak (abstract class)
│   └── usecases/        # satu use case untuk satu aksi bisnis
├── presentation/
│   ├── bloc/            # event, state, bloc
│   ├── pages/           # halaman
│   └── widgets/         # komponen UI
└── {fitur}.dart         # barrel export
```

### 3.3 Tanggung Jawab Tiap Package

| Package | Tanggung jawab | Isi utama |
| :---- | :---- | :---- |
| `core` | Elemen UI dan utilitas bersama | `AppColors`, `AppClock`, `DepartmentStyle`, `CapaStatusStyle`, `CustomBottomNavbar`, `PdfThumbnailWidget`, `FormGuard` |
| `core_services` | Layanan lintas fitur dan infrastruktur API | `ApiService`, `AuthService`, `DashboardService`, `DepartmentService`, `SystemConfigService`, `ProfileService`, `QualityScoreService`, `ReportPdfService`, `NotificationService`, `UserRole`, `PasswordPolicy`, `PagedLoader` |
| `auth` | Autentikasi dan profil | `LoginPage`, `RegisterPage`, `OtpPage`, `ForgotPasswordPage`, `ResetPasswordPage`, `ProfilePage`, `EditProfilePage` |
| `dashboard` | Halaman utama dan navigasi tab | `DashboardScreen`, `DashboardPage`, `DashboardViewModel`, `AuditReportPage`, kartu-kartu dashboard |
| `audit` | Rencana audit, checklist, laporan | `AuditBloc`, `AuditListPage`, `AuditFormPage`, `AuditChecklistPage`, `AuditReportPreviewPage` |
| `finding` | Temuan dan bukti foto | `FindingBloc`, `FindingListPage`, `FindingFormPage`, `FindingEditPage`, `FindingDetailPage` |
| `capa` | Tindakan korektif dan preventif | `CapaBloc`, `CapaListPage`, `CapaFormPage`, `CapaDetailPage` |
| `spc` | Analisis SPC | `SpcBloc`, `SpcHistoryBloc`, `NewAnalysisBloc`, `SpcPage`, `NewSpcAnalysisPage`, `AnalysisResultPage`, `AnalysisDetailPage`, `AnalysesHistoryPage` |

### 3.4 Dependensi Antar Package

| Package | Bergantung pada (path dependency) |
| :---- | :---- |
| `mobile` (root) | audit, auth, dashboard, core, finding, capa, core\_services, spc |
| `dashboard` | audit, auth, capa, finding, spc, core, core\_services |
| `auth` | dashboard, core, core\_services |
| `audit` | finding, core, core\_services |
| `capa` | finding, core, core\_services |
| `finding` | core, core\_services |
| `spc` | core, core\_services |
| `core_services` | core |
| `core` | (tidak ada package internal) |

Catatan: `auth` dan `dashboard` saling bergantung (login membuka `DashboardScreen`, dashboard membuka `ProfilePage`). Hal ini diperinci pada bagian 14\.

## 4\. Arsitektur

### 4.1 Lapisan Clean Architecture

Setiap fitur dibagi menjadi tiga lapisan. Presentation bergantung pada domain, dan lapisan data mengimplementasikan kontrak domain.

| Lapisan | Isi | Tanggung jawab |
| :---- | :---- | :---- |
| Presentation | `pages`, `widgets`, `bloc` | Menampilkan UI dan mengubah aksi pengguna menjadi event |
| Domain | `entities`, `repositories` (kontrak), `usecases` | Objek dan kontrak bisnis yang tidak bergantung pada detail API |
| Data | `datasources`, `models`, `repositories` (implementasi) | Memanggil API lewat `ApiService`, memetakan JSON ke model, menerjemahkan error |

Model di lapisan data merupakan turunan entity (misalnya `AuditModel extends AuditEntity`), sehingga repository dapat mengembalikan model langsung sebagai entity.

**Contoh alur: membuat rencana audit**

1. `AuditFormPage` mengirim `CreateAuditEvent` ke `AuditBloc`.  
2. `AuditBloc` memancarkan `AuditLoading`, lalu memanggil use case `CreateAudit`.  
3. `AuditRepositoryImpl.createAudit` menyusun payload `schedules` (tanggal dikirim sebagai UTC) dan memanggil `AuditRemoteDatasource.createAudit`.  
4. Datasource memanggil `POST /api/audit-plans` lewat `ApiService.client` dan memetakan respons ke `AuditModel`.  
5. `AuditBloc` memancarkan `AuditCreated`. Form menutup diri, lalu `AuditListPage` menampilkan snackbar dan memuat ulang daftar.

### 4.2 State Management

| Fitur | Mekanisme | Catatan |
| :---- | :---- | :---- |
| Audit | `AuditBloc` dan `PagedLoader` | Bloc untuk form, checklist, dan aksi; daftar memakai dua `PagedLoader` (All dan Priority) |
| Finding | `FindingBloc` dan `PagedLoader` | Bloc untuk buat, ubah, dan detail; daftar memakai `PagedLoader` |
| CAPA | `CapaBloc` dan `PagedLoader` | Bloc untuk buat, ubah status, closeout, dan detail |
| SPC | `SpcBloc`, `SpcHistoryBloc`, `NewAnalysisBloc` | `SpcState` memakai status per bagian (`SectionStatus`) agar memuat ulang chart tidak menghapus daftar, dan sebaliknya |
| Dashboard | `DashboardViewModel` (`ChangeNotifier`) | Data dimuat paralel; skeleton hanya pada pemuatan pertama |
| Auth | `StatefulWidget` dan `AuthService` | Tanpa Bloc; state form disimpan di halaman |
| Detail SPC dan kartu SPC di dashboard | `FutureBuilder` | Future disimpan di state agar tidak terkirim ulang saat rebuild |

Event dan state memakai `Equatable`, demikian pula entity `Capa`, `Finding`, dan entity SPC.

### 4.3 Dependency Injection

Dependency didaftarkan di `lib/injector.dart` melalui fungsi `init()`, yang dipanggil `SplashScreen` sebelum halaman berikutnya tampil. Instance global `sl` adalah `GetIt.instance`.

| Jenis | Yang didaftarkan |
| :---- | :---- |
| Lazy singleton | Service (`ApiService`, `AuthService`, `DashboardService`, `DepartmentService`, `SystemConfigService`, `ProfileService`, `QualityScoreService`, `ReportPdfService`), datasource, repository, use case, serta `AuditBloc`, `FindingBloc`, dan `CapaBloc` |
| Factory | `SpcBloc`, `SpcHistoryBloc`, `NewAnalysisBloc` |

Bloc SPC memakai factory karena setiap halaman menutup (`close`) bloc-nya saat `dispose`, sehingga tiap pembukaan halaman memerlukan instance baru. Bloc singleton dipasang ke widget tree dengan `BlocProvider.value` agar tidak ikut ditutup.

### 4.4 Penanganan Error

Pesan error melewati empat tahap:

1. **Datasource** menangkap `DioException`, membaca `message` atau `errors` dari respons, memetakan timeout dan gangguan koneksi ke pesan yang ramah, lalu melempar `Exception`.  
2. **Repository** meneruskan pesan tersebut atau membungkusnya (misalnya `Failed to load CAPA items: ...`).  
3. **Bloc** menangkap exception, membuang awalan `Exception:`, dan memancarkan state error.  
4. **UI** menampilkan `SnackBar` atau placeholder dengan tombol “Try again”.

`ApiService.englishErrorMessage` mendeteksi pesan server berbahasa Indonesia lewat daftar kata kunci dan menggantinya dengan pesan cadangan berbahasa Inggris. `AuthService` menambahkan penanganan khusus untuk pembatasan OTP (HTTP 429\) dan pesan ganti password.

### 4.5 Paginasi

- **Kontrak backend:** query `pageNumber` dan `pageSize`; header respons `x-total-count` dan `x-total-pages` wajib ada; body berupa list atau objek dengan kunci `data` atau `items`. Header yang hilang dianggap error integrasi (`PaginationException`).  
- **`getPage`** mengambil satu halaman, sedangkan **`getAllPages`** menggabungkan seluruh halaman (ukuran 100, maksimum 200 halaman, duplikat dibuang berdasarkan `id`) dan dipakai untuk dropdown serta agregasi.  
- **`PagedLoader`** menyimpan item, halaman terakhir, status, dan error satu daftar. Fiturnya: `reload` (data lama tetap tampil), `loadMore` otomatis saat sisa scroll kurang dari 400 px, `retry`, pembuangan duplikat, dan pembuangan respons usang lewat penghitung generasi.  
- Parameter `operational=true` pada `/api/audit-plans`, `/api/findings`, dan `/api/capas` meminta server mengurus pengurutan dan penyaringan daftar operasional (menurut komentar kode, termasuk menyembunyikan item selesai lebih dari 24 jam).  
- `SpcHistoryBloc` dan `AuditReportPage` memiliki implementasi paginasi sendiri dengan pola yang sama.

### 4.6 Waktu dan Format Tanggal

`AppClock` (package `core`) menyimpan zona waktu dan format tanggal sistem. Nilainya berasal dari backend dan dapat diubah admin; cache lokal membuat tanggal sudah benar sejak aplikasi dibuka, bahkan saat offline.

- `parseUtc(raw)` memperlakukan timestamp tanpa zona sebagai UTC.  
- `formatDate`, `formatTime` (24 jam), dan `formatDateTime` memakai zona sistem. Parameter `convert: false` dipakai untuk tanggal kalender (jadwal audit, deadline, hasil date picker) agar hari tidak bergeser.  
- Format tanggal memakai token seperti `yyyy`, `MMM`, `MM`, dan `dd`; format bawaan adalah `dd MMM yyyy`.  
- `AppClock.revision` naik setiap konfigurasi berubah. `DashboardScreen` memakainya untuk membangun ulang tab sehingga tanggal langsung mengikuti pengaturan.

### 4.7 Data Master Dinamis

Daftar berikut dikelola admin di web dan diambil dari backend, sehingga aplikasi tidak bergantung pada daftar tetap (daftar bawaan hanya menjadi cadangan).

| Data | Sumber | Registry atau konsumen |
| :---- | :---- | :---- |
| Departemen dan warnanya | `/api/departments` | `DepartmentStyle` |
| Kategori finding dan warnanya | `/api/system-config/finding-categories` | `FindingCategoryStyle` |
| Status CAPA, warna, dan status terminal | `/api/system-config/capa-statuses` | `CapaStatusStyle` |
| Standar ISO | `/api/admin/iso-standards` | Form audit |
| Unit SPC | `/api/admin/spc-units` | Form analisis SPC |
| Zona waktu dan format tanggal | `/api/system-config/timezone` dan `/api/system-config/date-format` | `AppClock` |

Pemuatan ulang terjadi saat dashboard dimuat, saat aplikasi kembali dari background, dan saat tab Dashboard dibuka lagi (`DashboardViewModel.refreshConfig`).

### 4.8 Validasi Form

`FormGuard` (package `core`) membuat tombol submit tetap tampil nonaktif tetapi tetap dapat ditekan. Saat ditekan, ia menampilkan SnackBar sesuai field, menggulir, dan memfokuskan field pertama yang belum valid. Pendukungnya: `CharLimitHint` (pesan minimal dan maksimal karakter), `GuardedErrorText` (error untuk dropdown dan tanggal), dan `BlockedTapDetector` (menangkap tap pada tombol nonaktif). Field harus didaftarkan sesuai urutan tampil di layar.

## 5\. Alur Aplikasi dan Navigasi

### 5.1 Startup

1. `main()` memanggil `WidgetsFlutterBinding.ensureInitialized()` lalu `runApp`. Seluruh inisialisasi sengaja dipindahkan ke `SplashScreen` agar splash langsung tampil.  
2. `SplashScreen` menjalankan `_doInit()` bersamaan dengan timer minimum 2 detik. `_doInit()` melakukan:  
   - `di.init()` untuk mendaftarkan dependency.  
   - Memuat config sistem dari cache (`SystemConfigService.loadCached`) lalu memanggil `AppClock.configure`.  
   - Memasang handler `ApiService.onUnauthorized`.  
   - `NotificationService().init()` dan meminta izin notifikasi.  
   - Membaca `auth_token` dari SharedPreferences.  
3. Jika token ada, aplikasi membuka `DashboardScreen`; jika tidak, `LoginPage`.

### 5.2 Peta Navigasi

```
SplashScreen
├── LoginPage
│   ├── RegisterPage → OtpPage → LoginPage
│   └── ForgotPasswordPage → OtpPage → ResetPasswordPage → LoginPage
└── DashboardScreen (bottom navigation, 4 tab)
    ├── Tab Dashboard
    │   ├── ProfilePage → EditProfilePage
    │   ├── AuditChecklistPage (dari jadwal audit)
    │   ├── SpcPage → NewSpcAnalysisPage, AnalysisResultPage, AnalysisDetailPage, AnalysesHistoryPage
    │   └── AuditReportPage
    ├── Tab Audits
    │   ├── AuditFormPage
    │   └── AuditChecklistPage
    │       ├── FindingFormPage / FindingEditPage
    │       └── AuditReportPreviewPage
    ├── Tab Findings
    │   └── FindingFormPage, FindingEditPage, FindingDetailPage
    └── Tab CAPA
        └── CapaFormPage, CapaDetailPage
```

`DashboardScreen` memakai `IndexedStack` sehingga state setiap tab dipertahankan. Rute bernama `/dashboard` dipakai oleh dialog PDF dan halaman pratinjau untuk kembali ke dashboard (`pushNamedAndRemoveUntil`).

### 5.3 Sesi Kedaluwarsa (HTTP 401\)

Interceptor `ApiService` memanggil `onUnauthorized` untuk setiap respons 401 selain endpoint login. Handler yang dipasang di `SplashScreen` menghapus data sesi dari SharedPreferences, lalu menampilkan `LoginPage` lewat `globalNavigatorKey`.

## 6\. Peran dan Hak Akses

Peran diterjemahkan sekali oleh `UserRole.fromApi` (package `core_services`), dan hak akses selalu dibaca dari properti enum tersebut, bukan dengan membandingkan string role di UI. Backend memakai `Auditor` dan `AuditorInternal` untuk peran yang sama.

| Kemampuan | Quality Manager | Auditor Internal | Auditee |
| :---- | :---- | :---- | :---- |
| Login di mobile | Ya | Ya | Ya |
| Membuat, mengubah, dan menghapus rencana audit (`canCreateAudit`) | Ya | Tidak | Tidak |
| Menjalankan checklist audit (`canRunChecklist`) | Semua audit | Hanya audit yang ditugaskan kepadanya | Tidak |
| Membuat finding (`canCreateFinding`) | Ya | Ya | Ya |
| Mengubah finding (`canEditOthersFinding`) | Semua finding | Hanya miliknya | Hanya miliknya |
| Membuat CAPA dan mengelola status (`canManageCapa`) | Ya | Ya | Tidak |
| Mengubah status CAPA miliknya sebagai PIC (`canFillOwnCapa`) | Ya | Ya | Ya, tetapi tidak sampai status terminal |
| Mengubah status CAPA ke status terminal (mis. Closed) | Ya | Ya | Tidak |
| Kartu skor di halaman Profil | Tidak ditampilkan | Ditampilkan | Ditampilkan |

Catatan:

- Peran Admin ditolak saat login di mobile (`AdminMobileLoginException`). Pesan yang tampil sengaja sama dengan pesan email atau password salah.  
- “Audit yang ditugaskan” dicocokkan lewat nama auditor yang sama dengan nama pengguna (`auditorName == user_name`), bukan lewat ID.  
- PIC pada CAPA dicocokkan lewat ID atau nama yang sudah dinormalisasi.  
- Pembatasan di atas diterapkan di sisi UI. Validasi otorisasi yang sebenarnya harus dipastikan ada di backend.

## 7\. Modul Fitur

Setiap subbagian berikut memuat tujuan, halaman, alur utama, dan aturan bisnis. Daftar endpoint lengkap ada di bagian 9\.

### 7.1 Auth (`packages/auth`)

**Tujuan.** Mengelola masuk, pendaftaran, pemulihan password, dan profil pengguna. Package ini tidak memakai Bloc; halaman memanggil `AuthService`, `ProfileService`, dan `QualityScoreService` dari `core_services` lewat GetIt.

**Halaman**

| Halaman | Fungsi |
| :---- | :---- |
| `LoginPage` | Login dengan email dan password, dengan tautan ke lupa password dan registrasi |
| `RegisterPage` | Registrasi: username, work email, password (dengan checklist kekuatan), konfirmasi password, dan role |
| `OtpPage` | OTP 4 digit untuk verifikasi email dan reset password; kirim ulang tersedia setelah hitung mundur 59 detik |
| `ForgotPasswordPage` | Meminta OTP reset password lewat email |
| `ResetPasswordPage` | Membuat password baru memakai `resetToken` hasil verifikasi OTP |
| `ProfilePage` | Data pengguna, skor kualitas, success rate, statistik, dan aktivitas terbaru; menu Edit Profile dan Log Out |
| `EditProfilePage` | Mengubah username, email (dengan verifikasi OTP), password, dan foto profil |

**Alur login**

1. Validasi: email wajib dan berformat benar, password wajib.  
2. `AuthService.login` memanggil `POST /api/auth/login`. Parameter `role` selalu dikirim sebagai `QualityManager`; peran sebenarnya ditentukan server dan dibaca dari respons.  
3. Role dari server diperiksa. Admin ditolak dengan `AdminMobileLoginException`.  
4. Aplikasi menyimpan `auth_token`, `user_role`, `user_name`, `user_id` (dari respons `userId`, atau dari klaim JWT `sub`/`nameid` bila kosong), dan `user_email` ke SharedPreferences, lalu `fetchProfile()` mengambil foto profil.  
5. Navigasi `pushAndRemoveUntil` ke `DashboardScreen`.

**Registrasi, OTP, dan reset password**

- Pilihan role: Quality Manager (bawaan), Auditor Internal, dan Auditee (nilai `QualityManager`, `Auditor`, `Auditee`).  
- Kebijakan password (`PasswordPolicy`, mengikuti backend dan web): minimal 8 karakter, huruf besar dan kecil, angka, dan karakter spesial. `PasswordChecklist` menampilkan pemenuhan keempat kriteria secara langsung.  
- Setelah `POST /api/auth/register`, pengguna masuk ke `OtpPage`. Verifikasi (`verify-email`) yang berhasil mengembalikan pengguna ke `LoginPage`.  
- Lupa password: email → `forgot-password/request-otp` → `OtpPage` → `forgot-password/verify-otp` (menghasilkan `resetToken`) → `ResetPasswordPage` → `forgot-password/reset` → `LoginPage` dengan stack dibersihkan.  
- Percobaan OTP dibatasi server (HTTP 429). Aplikasi membaca sisa waktu dari `remainingTime` atau header `retry-after` dan menampilkannya dalam menit.

**Profil**

- Nama, email, role, dan foto berasal dari `GET /api/profile` (`fetchProfile`) dan dibaca dari SharedPreferences.  
- Untuk peran selain Quality Manager, halaman menampilkan Quality Score (lingkaran beranimasi; label Excellent ≥ 85, Good ≥ 70, Fair ≥ 50, selain itu Poor), Success Rate (selesai dibanding ditugaskan), On Time dan Overdue, serta 5 Recent Activity.  
- Sumber data: `GET /api/profile/kpi` dan `GET /api/profile/recent-activity`. Skor cadangan diambil dari `GET /api/quality-scores/trend` bila KPI tidak membawa `qualityScore`.  
- Pull-to-refresh memuat ulang profil, KPI, dan aktivitas.

**Edit profil**

- Mengubah email mewajibkan verifikasi: “Verify Now” memanggil `request-email-change-otp`, lalu dialog OTP memanggil `verify-email-change`. Setelah terverifikasi, perubahan langsung disimpan.  
- Urutan simpan: ganti password (bila diisi), ubah nama (`PUT /api/profile`), lalu unggah foto (`POST /api/profile/photo`). Password didahulukan agar penolakan server tidak meninggalkan perubahan lain yang setengah tersimpan.  
- Tombol simpan terkunci selama password baru belum memenuhi empat kriteria atau belum sama dengan konfirmasi.  
- `PopScope` menampilkan dialog bila ada perubahan yang belum disimpan. Foto dipilih dari kamera atau galeri (`image_picker`, kualitas 80).

### 7.2 Dashboard (`packages/dashboard`)

**Tujuan.** Menjadi layar utama yang merangkum kondisi mutu, jadwal audit, SPC, dan laporan, sekaligus menjadi wadah navigasi empat tab.

**Struktur layar**

- `DashboardScreen`: `Scaffold` dengan `IndexedStack` empat tab (Dashboard, Audits, Findings, CAPA) dan `CustomBottomNavbar`. Setiap tab menerima `isActive` agar daftar dimuat ulang saat tab dibuka lagi. `ValueListenableBuilder` pada `AppClock.revision` membangun ulang tab saat zona waktu atau format tanggal berubah.  
- `DashboardPage`: tab pertama, memakai `DashboardViewModel` dan `RefreshIndicator`.

**Seksi pada DashboardPage (berurutan)**

| Seksi | Widget | Sumber data |
| :---- | :---- | :---- |
| Sapaan | `DashboardHeader` | Nama dari SharedPreferences |
| Quality Trend | `QualityTrendCard`, `QualityTrendChart` (fl\_chart) | `GET /api/quality-scores/overall-trend` (parameter `timeframe`: 3m, 6m, 1y) |
| Audit Schedule | `UpcomingAuditsCard` atau `AuditCalendarCard` (dapat dialihkan) | `GET /api/dashboard/audit-schedule` dan `GET /api/audit-plans` |
| Compliance Score | `ComplianceScoreCard` | `GET /api/dashboard/compliance-score` |
| Summary Card | `AuditSummaryGrid` | `GET /api/dashboard/summary` |
| SPC Analysis | `SpcDashboardCard` | `GET /api/spc/history` (periode 3 bulan) |
| Audit Report | `AuditReportList` | `GET /api/audit-reports` |

**Perilaku penting**

- **Pemuatan:** `DashboardViewModel.load()` mengambil tujuh sumber secara paralel: summary, skor kepatuhan, jadwal bulan berjalan, laporan, tren kualitas, departemen, dan config sistem. Skeleton hanya tampil pada pemuatan pertama; saat refresh, data lama tetap terlihat. `spcRefreshToken` dinaikkan agar kartu SPC ikut memuat ulang.  
- **Config:** `refreshConfig()` memuat ulang departemen dan config sistem tanpa skeleton saat aplikasi kembali dari background atau tab Dashboard dibuka lagi.  
- **Jadwal:** `getAuditSchedule` hanya menyisakan jadwal yang masih ada di `/api/audit-plans` dan belum selesai, serta mengisi nama auditor dari rencana audit.  
- **Upcoming audits:** audit dari hari ini sampai 5 hari ke depan (`UpcomingAuditItem.windowDays`), diurutkan dari tanggal terdekat. Audit terdekat tampil besar dengan sisa hari, diikuti maksimal tiga baris lain.  
- **Kalender:** navigasi bulan, titik berwarna per departemen (maksimal tiga per tanggal), dan daftar audit pada tanggal yang dipilih.  
- **Membuka checklist:** hanya Quality Manager atau auditor yang ditugaskan; selain itu muncul SnackBar penolakan.  
- **Summary Card:** Active Audit, Total CAPA, CAPA Open, dan CAPA Overdue. Kartu Active Audit membuka tab Audits, ketiga kartu CAPA membuka tab CAPA. Tata letak 2×2 di ponsel dan satu baris bila lebar lebih dari 600 px.  
- **Compliance Score:** skor total dengan persentase perubahan, serta kartu per departemen standar dengan progress bar; “No Audit Yet” bila departemen belum diaudit.  
- **Kartu SPC:** jumlah parameter per status dalam 30 hari terakhir (lihat 7.6).  
- **Quality Trend:** grafik garis 0–100% dengan pemilih periode (3 Month, 6 Month, 1 Year) dan persentase perubahan dibanding bulan sebelumnya.

**Audit Report dan PDF**

`AuditReportList` menampilkan tiga laporan terbaru; “View all reports” membuka `AuditReportPage`, yang memuat seluruh laporan selesai dari `GET /api/audit-reports` (20 per halaman, infinite scroll). Pencarian (judul, departemen, standar, auditor) dan chip filter departemen berjalan di sisi klien atas data yang sudah dimuat. Setiap baris punya aksi **View** (membuka PDF di pembaca bawaan perangkat) dan **Download**.

`ReportPdfService` mengurus PDF: View menyimpan file ke folder sementara lalu membukanya dengan `OpenFilex`; Download menyimpan ke folder Download Android dengan nama unik (`AuditReport_{judul}.pdf`, lalu `(1)`, `(2)`, dan seterusnya) dan menampilkan notifikasi yang membuka file saat diketuk.

### 7.3 Audit (`packages/audit`)

**Tujuan.** Mengelola rencana audit dan menjalankan audit dari awal sampai laporan PDF.

**Entity utama**

| Entity | Field |
| :---- | :---- |
| `AuditEntity` | `id`, `scheduleId`, `title`, `auditorName`, `auditorId`, `isoTemplates`, `department`, `date`, `description`, `isPriority`, `isFinished`, `completedAt` |
| `AuditorEntity` | `id`, `fullName`, `role` |
| `ChecklistEntity` | `id`, `title`, `description`, `category`, `isPassed`, `hasFinding`, `hasEvidence`, `finding`, `evidencePath`, `responseId` |

**Pemetaan respons rencana audit** (`AuditModel.fromJson`)

| Field entity | Sumber JSON |
| :---- | :---- |
| `id` | `id` (ID rencana audit) |
| `scheduleId` | `schedules[0].id` (cadangan: ID rencana) |
| `title`, `description` | `title`, `description` |
| `isoTemplates` | `[standard]` |
| `isPriority` | `priority == 'Priority'` (nilai lain: `Common`) |
| `department` | `schedules[0].department` |
| `auditorName`, `auditorId` | `schedules[0].auditorName` atau `auditor.fullName`; `auditorId` atau `auditor.id` |
| `date` | `schedules[0].scheduledDate` (cadangan: tahun rencana) |
| `isFinished`, `completedAt` | `schedules[0].isFinished`, `schedules[0].completedAt` |

Satu rencana audit dipetakan ke satu jadwal, yaitu elemen pertama `schedules`.

**Halaman**

| Halaman | Fungsi |
| :---- | :---- |
| `AuditListPage` | Daftar rencana audit dengan tab All dan Priority |
| `AuditFormPage` | Form buat dan ubah rencana audit |
| `AuditChecklistPage` | Menjalankan checklist, menambah finding dan bukti, mengirim hasil |
| `AuditReportPreviewPage` | Pratinjau laporan dan pembuatan PDF |

**Daftar audit**

- Dua tab dalam `PageView` (All dan Priority) dengan penggeser `AuditFilter`. Tiap tab memiliki `PagedLoader` yang memanggil `GET /api/audit-plans` dengan `operational=true` dan `filter` bernilai `all` atau `priority`.  
- `AuditCard` menampilkan kotak tanggal berwarna (selesai, overdue, prioritas, biasa), label Overdue bila tanggal sudah lewat dan belum selesai, tombol hapus dan Edit (Quality Manager), tombol Audit Checklist, serta status Finished.  
- Tombol tambah (FAB) hanya untuk Quality Manager. Daftar dimuat ulang setelah create, update, delete, dan finished, serta saat tab dibuka lagi.  
- Tombol Audit Checklist nonaktif untuk audit yang selesai. Bagi auditor, tombol aktif hanya bila `auditorName` sama dengan nama pengguna; bila diblokir, SnackBar menjelaskan bahwa checklist itu bukan tugasnya.

**Form audit**

- Field dan validasi: Title (5–200 karakter), Auditor (hanya pengguna berperan `Auditor*`), ISO Template (radio), Department, Date, Description (10–500 karakter), dan Priority. Tanggal tidak boleh sebelum hari ini; pada mode edit, tanggal lampau yang sudah tersimpan boleh dipertahankan.  
- **Ketergantungan ISO dan departemen:** hanya pasangan yang memiliki template checklist (`GET /api/checklists`) yang dapat dipilih. Memilih salah satu menyaring pilihan lain dan melepas pilihan yang tidak cocok; tersedia tombol “Reset”. Jika template gagal dimuat, tidak ada pilihan yang diblokir.  
- Mode edit: tombol hanya aktif bila ada perubahan dari nilai awal.  
- Simpan memanggil `POST /api/audit-plans` atau `PUT /api/audit-plans/{id}` dengan satu entri `schedules` berisi `clauseRef`, `auditorId`, `scheduledDate` (UTC), dan `department`. Pada update, `id` jadwal disertakan hanya bila jadwal memang sudah ada.  
- Hapus memanggil `DELETE /api/audit-plans/{id}` setelah dialog konfirmasi.

**Alur checklist (`AuditChecklistPage`)**

1. **Memuat data.** Checklist dimuat lewat `AuditBloc` (`LoadChecklist` berdasarkan ISO dan departemen), sementara `_createSession` menyiapkan sesi audit.  
2. **Sesi audit.** Kunci lokal `audit_session_{userId}_{scheduleId}` menyimpan `sessionId`. Bila belum ada, aplikasi mencari template yang cocok (`findChecklistId`, pencocokan toleran: `ISO14001` sama dengan `ISO 14001:2015`, `Produksi` sama dengan `Production`), lalu memanggil `POST /api/audit-sessions` dengan `scheduleId` dan `checklistId`.  
3. **Melanjutkan progres.** Bila sesi sudah ada, aplikasi memuat jawaban (`GET /api/audit-responses/by-session/{id}`), finding (`GET /api/findings/by-session/{id}`), ringkasan, dan bukti item Pass. Jika status lokal `PREVIEW` tercatat, pengguna langsung diarahkan ke halaman pratinjau, kecuali bendera `_skip_redirect` diaktifkan.  
4. **Menjawab.** Setiap tap Pass atau Fail langsung disimpan (`POST /api/audit-responses/progress`), lalu `responseId` diambil ulang karena dibutuhkan untuk unggah bukti.  
5. **Finding dan bukti.** Item Fail memakai tombol “Add Findings” yang membuka `FindingFormPage` dengan membawa `sessionId`, `checklistItemId`, departemen, dan nama auditor. Item Pass dapat menambah bukti foto dari kamera atau galeri (`POST /api/uploads/audit-response/{responseId}`); bukti lama dihapus lebih dulu agar tidak menumpuk.  
6. **Kirim.** “Submit Checklist” membuka sheet ringkasan audit (maksimal 1000 karakter). Saat disimpan: `POST /api/audit-responses/batch`, lalu `POST /api/audit-sessions/{id}/summary`, kemudian status lokal menjadi `PREVIEW` dan halaman diganti dengan `AuditReportPreviewPage`.

**Aturan checklist**

- Tombol Pass nonaktif bila item sudah memiliki finding; tombol Fail nonaktif bila item sudah memiliki bukti.  
- Submit aktif hanya jika semua item terjawab dan setiap item Fail memiliki finding. Bila belum terpenuhi, dialog “Cannot Submit Yet” menjelaskan penyebabnya.  
- Bila backend menolak batch karena sesi sudah selesai, kesalahan itu diabaikan dan alur lanjut ke pratinjau.  
- Progres tersimpan di server sehingga audit dapat dilanjutkan setelah aplikasi ditutup.

**Pratinjau laporan dan PDF**

- `AuditReportPreviewPage` memuat ringkasan, jawaban checklist, finding sesi, dan bukti foto, lalu menampilkan Audit Detail, Audit Summary, dan Checklist Result (pertanyaan, hasil Pass/Fail, bukti, dan catatan auditor dari deskripsi finding untuk item Fail).  
- “Create PDF” membuka `PdfSuccessDialog` berisi thumbnail halaman pertama (`PdfThumbnailWidget`, dari `GET /api/pdf/audit-report/{sessionId}`) dengan tombol View, Download, dan Go to Dashboard.  
- **View** hanya membuka PDF di pembaca bawaan perangkat dan tidak menyelesaikan audit. **Download** menyimpan ke folder Download, menampilkan notifikasi, lalu menyelesaikan audit. **Go to Dashboard** juga menyelesaikan audit.  
- Tombol kembali menampilkan dialog “Finish this audit?” (Go to Dashboard atau Stay Here).  
- “Menyelesaikan” di sisi mobile berarti membersihkan state sesi lokal dan mengirim `MarkAuditFinishedEvent`, yang saat ini hanya mengubah entity secara lokal. Menurut komentar kode, backend sudah menyelesaikan sesi ketika ringkasan dikirim, sehingga `PATCH /api/audit-sessions/{id}/complete` tidak dipanggil.

### 7.4 Finding (`packages/finding`)

**Tujuan.** Mencatat dan mengelola temuan audit beserta bukti foto. Temuan dapat dibuat dari tab Findings maupun dari checklist audit.

**Entity utama**

- `Finding`: `id`, `sessionId`, `title`, `category`, `description`, `clauseRef`, `foundAt`, `status`, `department`, `reporter`, `reporterId`, `isCapaClosed`, `capaClosedAt`.  
- `FindingCategory`: `id`, `name`, `colorHex`. Kategori adalah data dari admin, bukan enum.  
- `FindingStatus`: `open`, `inProgress`, `closed` (nilai backend `Open`, `InProgress`, `Closed`).

**Halaman**

| Halaman | Fungsi |
| :---- | :---- |
| `FindingListPage` | Daftar temuan dengan chip filter kategori |
| `FindingFormPage` | Membuat temuan baru |
| `FindingEditPage` | Mengubah temuan dan mengelola bukti |
| `FindingDetailPage` | Detail temuan dan galeri bukti |

**Perilaku**

- **Daftar:** chip filter berisi “All” dan kategori aktif dari admin, berwarna sesuai kategori. Data dimuat dengan `PagedLoader` lewat `GET /api/findings` (`operational=true`, ditambah `categoryName` bila ada filter). Kartu menampilkan judul, deskripsi, badge kategori, tombol Edit (untuk Quality Manager atau pelapor sendiri), dan Details. FAB tampil untuk peran yang `canCreateFinding`.  
- **Form buat:** Title (5–150 karakter), Reporter (hanya baca; diisi nama auditor atau nama pengguna), Category (wajib), Department (dropdown, atau terkunci bila datang dari checklist), Description (10–1000 karakter), dan Evidence (kamera atau galeri, boleh banyak). `clauseRef` bersifat opsional dan tidak punya kolom input di form.  
- **Penyimpanan:** `POST /api/findings`, lalu bukti diunggah satu per satu (`POST /api/uploads/finding/{id}`). Kegagalan unggah per file diabaikan agar pembuatan finding tidak ikut gagal. Form menutup dengan membawa `Finding` hasilnya, dan daftar dimuat ulang.  
- **Form ubah:** tampilan serupa. Bukti lama dari server dapat dihapus (dengan konfirmasi, `DELETE /api/uploads/{fileId}`) dan bukti baru dapat ditambahkan. Tombol aktif hanya bila ada perubahan dan form valid; bila form valid tetapi tidak ada perubahan, SnackBar “No changes to save.” muncul. Parameter `lockFields` mengunci departemen saat dibuka dari checklist.  
- **Detail:** judul, deskripsi, tiga thumbnail bukti dengan penanda `+N` untuk sisanya, galeri layar penuh yang bisa digeser dan di-zoom, reporter, departemen (alias lama seperti `Produksi` dan `QC` dinormalisasi), dan tanggal.  
- **Warna kategori:** `FindingCategoryStyle` memakai warna dari backend (`hexaCode`). Warna bawaan: Major NC merah, Minor NC oranye, OFI dan Observation biru; kategori lain memakai palet cadangan.  
- Repository juga menyediakan `updateFindingStatus` (`PATCH /api/findings/{id}/status`) dan `deleteFinding` (`DELETE /api/findings/{id}`); keduanya tidak terhubung ke UI pada kode yang dianalisis.

### 7.5 CAPA (`packages/capa`)

**Tujuan.** Menindaklanjuti temuan lewat tindakan korektif dan preventif, dari pembuatan sampai penutupan.

**Entity `Capa`:** `id`, `findingId`, `findingCategory`, `findingTitle`, `rootCause`, `correctiveAction`, `preventiveAction`, `picId`, `picName`, `deadline`, `status`, `isClosed`, `createdAt`, `closedAt`.

**Pemetaan field form ke data**

| Label di form | Field entity dan JSON | Catatan |
| :---- | :---- | :---- |
| Title | `rootCause` | Tampil sebagai judul kartu dan halaman detail |
| Description | `preventiveAction` | Tidak ditampilkan di halaman detail |
| Action | `correctiveAction` | Tampil sebagai “ACTION” di detail |
| Findings | `findingId` | Menjadi path `POST /api/capas/finding/{findingId}` |
| Person In Charge | `picId` | Dipilih dari `GET /api/users/pic-candidates` |
| Date | `deadline` | Dikirim dalam format `yyyy-MM-dd` |

**Halaman**

| Halaman | Fungsi |
| :---- | :---- |
| `CapaListPage` | Daftar CAPA dengan dropdown status pada setiap kartu |
| `CapaFormPage` | Membuat CAPA dari temuan yang belum memiliki CAPA |
| `CapaDetailPage` | Detail: judul, PIC, finding, action, tenggat, dan status |

**Perilaku**

- **Daftar:** `PagedLoader` memanggil `GET /api/capas` dengan `operational=true`. Border kartu mengikuti warna kategori finding. Perubahan status memicu `CapaStatusUpdated` (daftar dimuat ulang) atau `CapaStatusUpdateFailed` (SnackBar, lalu muat ulang agar dropdown kembali ke nilai di server).  
- **Hak ubah status:** `canManageCapa` (Quality Manager dan Auditor Internal), atau PIC yang bersangkutan bila `canFillOwnCapa`. Peran yang tidak mengelola CAPA tidak melihat status terminal di dropdown. CAPA yang sudah berstatus terminal ditampilkan sebagai chip hanya-baca.  
- **Penyimpanan status:** `CapaBloc` memeriksa `CapaStatusStyle.isTerminal(status)`. Bila terminal, aplikasi memanggil closeout (`POST /api/capas/{id}/closeout` dengan `isEffective: true`, catatan otomatis “Auto-closed from list status update”, dan `verifiedById` dari `user_id`). Bila bukan, `PATCH /api/capas/{id}/status` dengan ID status (atau angka lama 0–3 bila registry status belum termuat).  
- **Form:** Title minimal 5 karakter, Findings (dari `GET /api/findings/without-capa`), Description dan Action masing-masing minimal 10 karakter, PIC, dan tenggat (bawaan hari ini; pilihan mulai hari ini sampai 2030). Setelah `CapaCreated`, halaman menutup dengan hasil `true` dan daftar dimuat ulang.  
- **Status dinamis:** nama, warna, urutan, dan penanda terminal berasal dari `GET /api/system-config/capa-statuses`. Cadangan bila belum termuat: Open, In Progress, Pending Verification, dan Closed (terminal).  
- Use case `UpdateCapa` dan endpoint `PUT /api/capas/{id}` sudah ada di lapisan data, tetapi use case tersebut tidak terdaftar di DI dan belum dipakai UI.

### 7.6 SPC (`packages/spc`)

**Tujuan.** Menganalisis kapabilitas proses dari data pengukuran dalam file Excel. Seluruh perhitungan (mean, UCL/LCL, Cp, Cpk, dan penentuan status) dilakukan backend; mobile hanya mengirim input dan menampilkan hasil.

**Entity utama**

- `SpcStatus`: `capable`, `marginal`, `notCapable`, `unstable`. Nilai API: `Process Capable`, `Marginal`, `Not Capable`, `Process Unstable`. Status yang tidak dikenal dipetakan ke `unstable` supaya anomali terlihat, bukan diam-diam dihitung sebagai capable.  
- `SpcPeriod`: `3m`, `6m`, `1y`, `all` (label 3 Month, 6 Month, 1 Year, All Time). Chart tren hanya menawarkan tiga periode pertama.  
- `SpcAnalysisResult`: `id`, `parameterName`, `description`, `mean`, `standardDeviation`, `ucl`, `lcl`, `lsl`, `usl`, `cp`, `cpk`, `status`, `isStable`, `dataCount`, `analyzedAt`, `data`, `target`, `unit`, `message`.  
- `SpcAnalysisSummary` (untuk daftar), `SpcAnalysisTrend` (jumlah per status per bulan), dan `SpcStatusSummary` (hitungan per status untuk dashboard).

**Halaman**

| Halaman | Fungsi |
| :---- | :---- |
| `SpcPage` | Tren analisis per bulan (bar bertumpuk dengan pemilih periode), kartu “New SPC Analysis”, dan 3 analisis terbaru |
| `NewSpcAnalysisPage` | Form analisis baru |
| `AnalysisResultPage` | Hasil lengkap: Mean, Status, Cp, Cpk, dan control chart |
| `AnalysisDetailPage` | Memuat hasil berdasarkan ID lalu menampilkannya dengan `AnalysisResultPage` |
| `AnalysesHistoryPage` | Seluruh analisis dengan filter status dan periode (bawaan All Time), infinite scroll |

**Alur analisis baru**

1. Pilih file `.xlsx` atau `.xls` lewat `file_picker`; backend hanya menerima dua ekstensi itu.  
2. Isi Parameter Name, Target Value, dan Unit (dropdown dari `GET /api/admin/spc-units`). LSL dan USL terisi otomatis sebagai target ± 0.5 dan tidak dapat diedit.  
3. “Analyze” mengirim `POST /api/spc/analyze` (multipart: `file`, `lsl`, `usl`, `productName`, `target`, `unit`, `description`). Nama field `productName` mengikuti signature backend meskipun di aplikasi disebut parameter name.  
4. Selama upload, halaman tidak dapat ditutup (`PopScope`).  
5. Bila berhasil, halaman menutup dengan membawa `SpcAnalysisResult`. `SpcPage` memuat ulang tren dan daftar, lalu membuka `AnalysisResultPage`.

**Tampilan hasil**

- Control chart (`ControlChart`, digambar dengan `CustomPainter` tanpa library chart) menampilkan titik pengukuran serta garis UCL (hijau), CL atau mean (biru), dan LCL (merah). Titik di luar batas kendali berwarna merah.  
- Bila backend mengirim `ucl` dan `lcl` bernilai 0 (data tidak cukup), halaman menampilkan pesan dari server sebagai pengganti chart.  
- `GET /api/spc/{id}` tidak mengembalikan data mentah, sehingga chart hanya tersedia tepat setelah analisis dibuat; di halaman detail muncul penjelasannya.  
- `target` dan `unit` tersimpan di server tetapi belum dikembalikan oleh `SpcResultDto`, sehingga satuan pada kartu Mean masih kosong.

**Agregasi di sisi mobile**

- **Tren bulanan** (`GetSpcTrends`): mengambil seluruh riwayat periode terpilih lalu mengelompokkannya per bulan menurut zona waktu sistem (`AppClock`). Bulan tanpa data tetap tampil sebagai bar kosong. Chart dapat digeser bila bulan lebih dari enam.  
- **Recent analyses** (`GetRecentAnalyses`): 3 analisis terbaru dari rentang satu tahun.  
- **Ringkasan dashboard** (`GetSpcStatusSummary`): mengambil riwayat 3 bulan, menyaring ke 30 hari terakhir, lalu menghitung status **terbaru tiap parameter** (parameter yang dianalisis berkali-kali dihitung sekali), sehingga jumlah keempat status selalu sama dengan total “Parameters monitored”. Parameter `days` maksimum 90 karena sumber datanya periode 3 bulan.

**Logika status** (dari rumus pada data tiruan `_showMockResult`, yang menurut komentar kode meniru `SpcController` di backend):

- Proses **Unstable** bila ada titik di luar UCL atau LCL.  
- Bila stabil: Cpk kurang dari 1.00 berarti **Not Capable**; Cpk kurang dari 1.33 berarti **Marginal**; selain itu **Capable**.  
- UCL \= mean \+ 3σ; LCL \= mean \- 3σ; Cp \= (USL \- LSL) / (6σ); Cpk \= min((USL \- mean) / 3σ, (mean \- LSL) / 3σ).

## 8\. Package Pendukung

### 8.1 `core`

| Komponen | Fungsi |
| :---- | :---- |
| `AppColors` | Token warna aplikasi (lihat bagian 11\) |
| `AppClock` | Zona waktu dan format tanggal sistem (lihat 4.6) |
| `DepartmentStyle` | Normalisasi nama departemen, registry nama dan warna dari backend, dan warna cadangan berbasis hash nama |
| `CapaStatusStyle` | Registry status CAPA (nama, warna, urutan, terminal), label, dan warna latar |
| `FormGuard`, `CharLimitHint`, `GuardedErrorText`, `BlockedTapDetector` | Validasi form (lihat 4.8) |
| `CustomBottomNavbar` | Navigasi bawah empat tab: Dashboard, Audits, Findings, CAPA |
| `PdfThumbnailWidget` | Thumbnail halaman pertama PDF (`pdfx`, resolusi 1/3 agar hemat memori) |

`DepartmentStyle.normalize` menyeragamkan alias lama: `produksi` dan `production` menjadi `Production`; `qc`, `quality control`, dan `quality manager` menjadi `Quality Control`. Nama yang tidak dikenal dikembalikan apa adanya, dengan warna dari palet cadangan.

### 8.2 `core_services`

| Kelas | Tanggung jawab |
| :---- | :---- |
| `ApiService` | Klien Dio, interceptor token, `fixImageUrl`, `englishErrorMessage` (lihat 9.1) |
| `AuthService` | Login, registrasi, OTP, reset password, profil, foto, ganti email dan password, logout |
| `DashboardService` | Ringkasan, skor kepatuhan, jadwal, laporan, dan tren kualitas untuk dashboard |
| `DepartmentService` | Departemen, standar ISO, dan template checklist |
| `SystemConfigService` | Zona waktu dan format tanggal, dengan cache lokal |
| `ProfileService` | KPI dan aktivitas terbaru pengguna |
| `QualityScoreService` | Tren skor kualitas per tahun dan skor terbaru |
| `ReportPdfService` | Mengambil, menyimpan, membuka, dan mengunduh PDF laporan audit |
| `NotificationService` | Notifikasi unduhan; mengetuknya membuka file |
| `UserRole`, `PasswordPolicy` | Peran, hak akses, dan kebijakan password |
| `PagedResult`, `Pagination`, `PagedLoader` | Paginasi (lihat 4.5) |
| `ChecklistTemplateInfo` | Model template checklist dengan pencocokan ISO dan departemen yang toleran |

Catatan: `ReportPdfService.download` menyimpan ke `/storage/emulated/0/Download` (cadangan: direktori eksternal aplikasi, lalu direktori dokumen aplikasi), menambahkan akhiran `(1)`, `(2)` bila nama file sudah ada, lalu menampilkan notifikasi pada channel `download_channel_v2`. `ChecklistTemplateInfo` menyeragamkan kunci pencocokan: `ISO 14001:2015` dan `ISO14001` sama-sama menjadi `iso14001`; `Produksi` dan `Production` menjadi `production`; `QC` menjadi `qualitycontrol`.

## 9\. Konvensi Umum API

| Aspek | Ketentuan |
| :---- | :---- |
| Base URL | `ApiService.baseUrl` (`https://api.qualitrack.my.id`) |
| Autentikasi | Header `Authorization: Bearer {token}` ditambahkan interceptor bila `auth_token` tersimpan |
| Format | JSON; unggahan memakai `multipart/form-data` |
| Timeout | Koneksi 10 detik dan penerimaan 10 detik, berlaku untuk semua request |
| Sesi habis | Respons 401 selain endpoint login memicu logout otomatis (bagian 5.3) |
| Paginasi | Endpoint bertanda (berhalaman) dibaca lewat `getPage` atau `getAllPages`, sehingga wajib mengirim header `x-total-count` dan `x-total-pages` (bagian 4.5) |
| Log debug | Pada mode debug, interceptor mencetak method dan path request, respons, dan error (bukan body atau token) |
| URL gambar | `ApiService.fixImageUrl` mengubah `localhost`, `127.0.0.1`, dan `10.0.2.2` ke base URL, memaksa HTTPS untuk host sendiri, serta mengubah path relatif menjadi URL absolut |

## 10\. Penyimpanan Lokal

Aplikasi memakai `SharedPreferences` (tidak terenkripsi) untuk data sesi, cache konfigurasi, dan state audit yang sedang berjalan. Tidak ada database lokal.

| Kunci | Diisi oleh | Isi | Dihapus saat |
| :---- | :---- | :---- | :---- |
| `auth_token` | `AuthService.login` | JWT untuk header Authorization | Logout atau respons 401 |
| `user_role` | `login`, `fetchProfile` | Role dari backend | Logout atau 401 |
| `user_name` | `login`, `fetchProfile`, `updateProfile` | Nama lengkap | Logout atau 401 |
| `user_id` | `login` | ID pengguna | Logout atau 401 |
| `user_email` | `login`, `fetchProfile`, `verifyEmailChange` | Email | Logout atau 401 |
| `user_photo` | `fetchProfile`, `updateProfilePhoto` | URL foto profil | Logout atau 401 |
| `system_utc_offset`, `system_tz_label`, `system_date_format` | `SystemConfigService.fetch` | Cache zona waktu, label zona, dan format tanggal | Tidak pernah dihapus |
| `audit_session_{userId}_{scheduleId}` | `AuditChecklistPage` | `sessionId` audit yang sedang berjalan | Logout (semua kunci berawalan `audit_session_`) |
| `audit_session_{userId}_{scheduleId}_state` | `AuditChecklistPage` | `PREVIEW` setelah ringkasan tersimpan | Logout |
| `audit_session_{userId}_{scheduleId}_skip_redirect` | Dibaca `AuditChecklistPage` | Bendera agar tidak diarahkan ke pratinjau | Logout |
| `capa_closed_time_{id}`, `finding_closed_time_{id}` | `DashboardService.getSummary` (lama) | Waktu penutupan lokal | Tidak pernah dihapus |

Catatan: `AuditReportPreviewPage` membersihkan kunci dengan format yang berbeda dari tabel ini; lihat bagian 14\.

## 11\. Design System dan Konvensi UI

### 11.1 Warna

Semua warna didefinisikan sebagai token di `AppColors` (package `core`).

| Kelompok | Token dan nilai |
| :---- | :---- |
| Primer | `primary` `#083B6E`, `primaryLight` `#0C4A84`, `primaryMuted` `#AFC3D7` |
| Latar | `background` `#F3F5F8`, `surface` putih |
| Teks | `textPrimary` `#083B6E`, `textSecondary` `#4B5563`, `textMuted` `#6B7280`, `textDisabled` `#9CA3AF` |
| Garis | `border` `#D9DEE5`, `borderLight` `#E5E7EB` |
| Status | `success` `#027A48`, `successLight` `#E8FFF3`, `danger` `#D92D20`, `dangerLight` `#FFECEB` |
| Aksi dan filter | `action` `#1D52D8`, `filterActive` `#6E97CC`, `filterBackground` `#E9EDF2` |
| Status SPC | `spcCapable` `#22C55E`, `spcMarginal` `#F5B841`, `spcNotCapable` `#E02B20`, `spcUnstable` `#8B5E3C` |
| Departemen bawaan | Production `#E75480`, Packaging `#9570E1`, Warehouse `#1DD8B6`, Quality Control `#4AB4FF` |

Warna departemen, kategori finding, dan status CAPA dari backend menggantikan nilai bawaan. Kode warna dari backend diterima dalam bentuk `#RRGGBB`, `RRGGBB`, `#RGB`, atau `#AARRGGBB`.

### 11.2 Tipografi dan Komponen

- Font Inter lewat `GoogleFonts.inter`. Judul AppBar umumnya berukuran lebar layar dikali 0.06 dengan batas 20–24, tebal 700, berwarna `primary`.  
- Kartu putih dengan sudut membulat 12–20 dan bayangan lembut. Halaman SPC memakai `SpcCard`; halaman lain membuat `Container` dengan dekorasi serupa.  
- Tombol utama berwarna `primary` atau `primaryLight` dengan sudut 8–16. Dialog bersudut 16\.  
- Chip status SPC memakai latar warna status 8% dan border 45%.

### 11.3 Pola Status Layar

| Kondisi | Pola |
| :---- | :---- |
| Memuat pertama | `Skeletonizer` (daftar, dashboard, checklist) atau `CircularProgressIndicator` |
| Refresh | `RefreshIndicator`; data lama tetap tampil |
| Memuat halaman berikutnya | Spinner di akhir daftar; tombol coba lagi bila gagal |
| Error | Ikon `cloud_off`, pesan, dan tombol “Try again” (`SpcSectionPlaceholder` pada SPC) |
| Kosong | Teks pendek, misalnya “No Finding is available” atau “No CAPA is available” |
| Form tidak valid | Tombol tampak nonaktif tetapi dapat ditekan; `FormGuard` menunjuk field yang bermasalah |

### 11.4 Responsivitas

Ukuran dasar memakai `MediaQuery` dengan `clamp` (judul, ikon, tombol), `FittedBox` agar teks mengecil dan tidak terpotong, `LayoutBuilder` untuk tata letak adaptif (grid ringkasan 2 atau 4 kolom dengan ambang 600 px), serta `IntrinsicHeight` agar kartu yang berdampingan sama tinggi.

## 12\. Panduan Pengembangan

### 12.1 Menyiapkan dan Menjalankan

```
flutter doctor     # memastikan Flutter, Android SDK, dan perangkat siap
flutter pub get    # dari root; semua package ikut terselesaikan lewat path dependency
flutter run        # menjalankan di emulator atau perangkat
```

- Untuk menjalankan analisis atau tes satu package secara terpisah, masuk ke folder package lalu jalankan `flutter pub get`, `flutter analyze`, dan `flutter test`.  
- Build rilis: `flutter build apk --release` atau `flutter build appbundle --release`. Versi aplikasi diatur pada `version` di `pubspec.yaml` root (format `nama+build`, saat ini `3.3.0+13`).  
- Ikon aplikasi dibuat dengan `dart run flutter_launcher_icons` (konfigurasi pada blok `flutter_launcher_icons`, sumber `assets/icon/QualiTrack.png`).  
- Pastikan izin platform tersedia sesuai fitur: internet, kamera (bukti foto dan foto profil), notifikasi, dan akses penyimpanan untuk unduhan. File manifest platform tidak termasuk dalam materi yang dianalisis.

### 12.2 Mengganti Server Backend

Ubah `ApiService.baseUrl` di `packages/core_services/lib/services/api_service.dart`. Komentar di file itu mencatat dua URL alternatif backend (`https://api.qualitrack.my.id` dan `https://be.qualitrack.labs.it.pens.ac.id`). `fixImageUrl` juga memakai nilai ini untuk menormalkan URL gambar.

### 12.3 Menambah Fitur Baru

1. Buat package `packages/{fitur}` dengan struktur data, domain, dan presentation (bagian 3.2). Tambahkan dependency ke `core` dan `core_services`, lalu daftarkan package di `pubspec.yaml` root (dan di `dashboard` bila ditampilkan di sana).  
2. Tulis entity, kontrak repository, datasource, model, implementasi repository, dan use case.  
3. Tulis event, state, dan bloc dengan `Equatable`.  
4. Daftarkan semuanya di `lib/injector.dart`: lazy singleton untuk service, datasource, repository, dan use case; factory untuk bloc yang ditutup di `dispose`.  
5. Buat halaman dengan `AppColors`, `GoogleFonts.inter`, `FormGuard` untuk form, dan `PagedLoader` untuk daftar berhalaman.  
6. Ekspor lewat barrel `{fitur}.dart`, lalu hubungkan ke navigasi.  
7. Tambahkan getter hak akses di `UserRole` bila fitur dibatasi peran.

### 12.4 Menambah Endpoint

- Untuk satu permintaan, pakai `apiService.client`. Untuk daftar berhalaman, pakai `getPage` atau `getAllPages` dan pastikan backend mengirim header paginasi.  
- Bungkus pemanggilan dengan `try/catch` dan terjemahkan error lewat `_parseError` milik datasource serta `ApiService.englishErrorMessage`.  
- Parse timestamp dari server dengan `AppClock.parseUtc` dan tampilkan dengan `AppClock.format*`. Gunakan `convert: false` untuk tanggal kalender.  
- Untuk data master baru yang dikelola admin, ikuti pola registry (`DepartmentStyle`, `CapaStatusStyle`, `FindingCategoryStyle`): muat dari backend, daftarkan, lalu sediakan nilai cadangan.

### 12.5 Menambah atau Mengubah Hak Akses

Tambahkan atau ubah getter pada `UserRole` (`packages/core_services/lib/user_role.dart`) dan pakai getter tersebut di UI. Jangan membandingkan string role langsung. Pola lama seperti `userRole.startsWith('Auditor')` menganggap semua peran selain Auditor sebagai Quality Manager, sehingga peran baru otomatis mendapat hak penuh.

### 12.6 Debugging

- Pada mode debug, `ApiService` mencetak method dan path untuk setiap request, respons, dan error.  
- `SystemConfigService` mencetak isi respons config (komentar kode menyebutnya log sementara).  
- Flag `kUseMockAnalysisResult` di `new_spc_page.dart` (bawaan `false`) membuat tombol Analyze langsung menampilkan hasil tiruan tanpa memanggil API; berguna bila backend belum siap.  
- Komentar TODO di `splash_screen.dart` menandai baris bypass login (`return true`) yang sengaja dinonaktifkan.

## 13\. Pengujian

**Kondisi saat ini.** Belum ada pengujian untuk logika nyata. `audit_test.dart`, `auth_test.dart`, dan `dashboard_test.dart` hanya menguji kelas contoh `Calculator`; `core_test.dart`, `core_services_test.dart`, dan `spc_test.dart` kosong. Belum ada `bloc_test` atau `mocktail` di `dev_dependencies`.

**Prioritas yang disarankan**

| Target | Alasan |
| :---- | :---- |
| `AppClock` (`parseUtc`, `formatDate`, parameter `convert`) | Kesalahan zona waktu sulit dilihat secara manual |
| `Pagination.parse` dan `PagedLoader` | Semua daftar bergantung pada kontrak paginasi |
| `UserRole` (pemetaan role dan hak akses) | Kesalahan berdampak pada pembatasan UI |
| `GetSpcTrends` dan `GetSpcStatusSummary` | Logika agregasi yang berjalan di sisi mobile |
| `ChecklistTemplateInfo` (pencocokan ISO dan departemen) | Menentukan checklist yang terbuka |
| `SpcStatusApi.fromApi`, `PasswordPolicy`, `ApiService.fixImageUrl` | Fungsi murni yang mudah diuji |
| Bloc SPC, Audit, dan CAPA | Alur state loading, sukses, dan gagal |

## 14\. Catatan Teknis dan Rekomendasi

Daftar berikut disusun dari pembacaan kode dan perlu diverifikasi tim sebelum dijadikan tugas. Urutan menunjukkan perkiraan dampak.

### 14.1 Perlu Diperiksa Lebih Dulu

| No | Temuan dan dampak | Saran |
| :---- | :---- | :---- |
| 1 | **Dependensi melingkar antara `auth` dan `dashboard`.** `LoginPage` mengimpor `DashboardScreen`, sedangkan `DashboardPage` mengimpor `ProfilePage`. Kedua package sulit dipisah dan diuji sendiri. | Pakai rute bernama `/dashboard` (sudah ada) atau callback untuk navigasi setelah login, dan pindahkan akses profil ke package yang netral |
| 2 | **Kunci sesi audit tidak konsisten.** `AuditReportPreviewPage._finishSession` menghapus `audit_session_{scheduleId}`, sedangkan `AuditChecklistPage` menyimpan `audit_session_{userId}_{scheduleId}`. Kunci sebenarnya dan status `PREVIEW` tidak terhapus setelah audit selesai; baru bersih saat logout. | Satukan pembentukan kunci dalam satu helper |
| 3 | **Handler 401 memakai `pushReplacement`.** Hanya halaman teratas yang diganti, sehingga halaman di bawahnya tetap di stack dan tombol kembali dapat membuka halaman lama tanpa sesi. | Pakai `pushAndRemoveUntil` seperti pada logout manual |
| 4 | **Token JWT disimpan di `SharedPreferences`** tanpa enkripsi. | Pertimbangkan `flutter_secure_storage` |
| 5 | **Timeout 10 detik untuk koneksi dan penerimaan di semua request**, termasuk unggah Excel SPC, unggah foto, dan pembuatan PDF; koneksi lambat berisiko gagal. | Beri timeout lebih panjang per request (`Options`) untuk operasi berat |
| 6 | **Belum ada pengujian untuk logika nyata** (bagian 13). | Mulai dari target prioritas di bagian 13 |

### 14.2 Kualitas dan Konsistensi

| No | Temuan dan dampak | Saran |
| :---- | :---- | :---- |
| 7 | **Batas lapisan dilanggar.** `GetAuditors` bergantung langsung pada datasource; beberapa halaman memanggil datasource lewat GetIt (`FindingRemoteDatasource`, `ChecklistRemoteDatasource`, `SpcRemoteDatasource.getUnits`); `AuditReportPreviewPage` membuat datasource sendiri. | Bungkus lewat repository dan use case |
| 8 | **Teks bantu dan komentar tidak sinkron dengan kode.** Placeholder LSL dan USL berbunyi “Target \- 0.05” dan “Target \+ 0.05” padahal toleransinya 0.5; komentar `getUnits` menyebut `/api/spc-units/dropdown` padahal kode memakai `/api/admin/spc-units`; komentar `AuditorRemoteDatasource` menyebut `/api/auth/auditors` padahal kode memakai `/api/users/auditors`. | Perbaiki placeholder dan komentar |
| 9 | **Field deskripsi SPC tidak punya input.** `_descriptionController` dikirim bila terisi, tetapi tidak dipasang pada form, sehingga `description` selalu kosong. | Tambahkan field atau hapus parameternya |
| 10 | **`ComplianceScoreCard` memakai nilai cadangan `3`** untuk perubahan skor. Bila backend tidak mengirim `previousScore`, kartu menampilkan kenaikan 3% yang tidak berasal dari data. | Sembunyikan chip tren saat `change` bernilai null |
| 11 | **Pemetaan label CAPA membingungkan.** Label “Title” disimpan sebagai `rootCause` dan “Description” sebagai `preventiveAction`; `preventiveAction` tidak tampil di halaman detail. | Samakan nama label dan field, atau tampilkan `preventiveAction` di detail |
| 12 | **Fungsi dan bendera belum tersambung.** `markAuditFinished` hanya mengubah entity lokal (TODO endpoint). Tidak ditemukan pemakaian `markSessionComplete`, use case `UpdateCapa`, `updateFindingStatus`, `deleteFinding`, dan `DashboardService.getSummary`. Bendera `_skip_redirect` dibaca tetapi tidak ditemukan penulisnya. | Hubungkan atau hapus |
| 13 | **Bahasa dan warna tidak seragam.** Sebagian teks UI berbahasa Indonesia atau salah eja (“Kamera”, “Galeri”, “Tambah Evidence”, “Keluar”, “Verivication”, “Forget Password?”), dan banyak warna hardcode (mis. `0xFF0D2B55`, `0xFF003B5C`) berada di luar `AppColors`. | Seragamkan teks dan pakai token warna |
| 14 | **Notifikasi dan unduhan hanya disiapkan untuk Android.** `NotificationService` hanya menginisialisasi `AndroidInitializationSettings`, dan jalur unduhan memakai `/storage/emulated/0/Download`. | Tambahkan pengaturan iOS bila akan dirilis di sana |

### 14.3 Kebersihan Proyek

| No | Temuan dan dampak | Saran |
| :---- | :---- | :---- |
| 15 | **File kosong dan template.** Lima use case dan tiga widget di `finding`, `capa_card.dart`, tiga file tes, barrel `audit.dart`, `auth.dart`, `dashboard.dart`, serta README, CHANGELOG, dan LICENSE pada sebagian besar package masih template atau kosong. | Isi atau hapus |
| 16 | **`pubspec.yaml` root.** `flutter_lints` dan `melos` berada di bawah blok `flutter_launcher_icons` (indentasi salah), sehingga bukan dev dependency. Banyak constraint `any` (`flutter_bloc`, `equatable`, `get_it`, `skeletonizer`, `shared_preferences`, `image_picker`), dan versi `flutter_lints` berbeda antar package (^5 dan ^6). | Rapikan indentasi dan beri constraint versi yang konsisten |

## 15\. Glosarium

| Istilah | Arti |
| :---- | :---- |
| Audit plan | Rencana audit; memuat judul, standar ISO, prioritas, dan jadwal |
| Audit schedule | Jadwal audit: kombinasi tanggal, departemen, dan auditor pada sebuah rencana |
| Audit session | Satu pelaksanaan audit atas jadwal tertentu; menampung jawaban checklist, finding, dan ringkasan |
| Auditee | Pihak yang diaudit (pengguna dengan peran Auditee) |
| Checklist | Daftar pertanyaan audit untuk satu kombinasi standar ISO dan departemen |
| Finding | Temuan audit; dikategorikan Major NC, Minor NC, OFI, Observation, atau kategori lain dari admin |
| Major NC / Minor NC | Non-conformity (ketidaksesuaian) tingkat mayor dan minor |
| OFI | Opportunity for Improvement, peluang perbaikan |
| CAPA | Corrective and Preventive Action, tindakan korektif dan preventif atas temuan |
| PIC | Person in Charge, penanggung jawab CAPA |
| Closeout | Penutupan CAPA beserta verifikasi efektivitasnya |
| Compliance score | Skor kepatuhan per departemen dari hasil audit, dihitung oleh backend |
| Quality score | Skor kualitas per bulan (tren di dashboard dan profil) |
| SPC | Statistical Process Control, pengendalian proses secara statistik |
| UCL / CL / LCL | Upper Control Limit, Center Line (mean), dan Lower Control Limit pada control chart |
| USL / LSL | Upper dan Lower Specification Limit, batas spesifikasi |
| Cp / Cpk | Indeks kapabilitas proses; Cpk juga memperhitungkan posisi mean terhadap batas spesifikasi |
| Quality Manager | Peran dengan hak paling luas di aplikasi mobile (membuat audit, mengelola CAPA, mengubah semua finding) |
| BLoC | Business Logic Component, pola state management berbasis event dan state |
| DI | Dependency Injection, pemasokan dependency lewat service locator (`get_it`) |

