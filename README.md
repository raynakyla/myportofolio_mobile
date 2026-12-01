# MyPortfolio Mobile

[![CI · Assignment 9](https://github.com/raynakyla/myportofolio_mobile/actions/workflows/main.yaml/badge.svg?branch=task%2Ftugas-9)](https://github.com/raynakyla/myportofolio_mobile/actions/workflows/main.yaml?query=branch%3Atask%2Ftugas-9)

MyPortfolio Mobile adalah aplikasi portofolio Flutter yang dikembangkan sejak Tutorial 8 PBP. Aplikasi ini terhubung ke API Django untuk membaca dan menambah Project dan Experience. [Backend Assignment 9](https://github.com/raynakyla/myportofolio/tree/task/tugas-9).

Mulai dari [panduan Windows](#menjalankan-aplikasi), [verifikasi end-to-end](#verifikasi-end-to-end-lokal), atau [refleksi Assignment 9](#assignment-9).

## Identitas

- **Nama:** Rayna Kayla Rayvanka
- **NPM:** 2506657283
- **Kelas:** PBP F

## Fitur yang Sudah Tersedia

- Home menampilkan identitas dan lima kartu aksi. Kartu dan drawer memakai tujuan navigasi bertipe.
- Daftar dan detail Experience dapat dibuka tanpa login. Daftar mendukung refresh dan retry. Detail mengambil data terbaru berdasarkan UUID.
- Daftar dan detail Project dapat dibuka tanpa login.
- Add Experience dan Add Project meminta login. Django hanya mengizinkan superuser membuat entri. Dialog sukses menampilkan data yang dikonfirmasi server.
- Login dan logout memakai API token DRF. Sesi disimpan dalam memori aplikasi.
- Halaman Experience memakai antarmuka berbahasa Inggris dan panel kaca. Playfair Display dan DM Sans dibundel sebagai aset lokal.

## Prasyarat

- Git dan PowerShell di Windows.
- Flutter stable **3.47.9** dengan Dart **3.13.7**. Tambahkan direktori `flutter\bin` ke PATH. [Arsip Flutter SDK](https://docs.flutter.dev/install/archive).
- Google Chrome untuk web, atau Android Studio dengan Android SDK, command-line tools, dan satu emulator.
- Python untuk menjalankan backend Django lokal. Backend diperlukan untuk mencoba koleksi, detail, dan penyimpanan.

## Menjalankan Aplikasi

Dari PowerShell, clone branch Assignment 9 dan siapkan dependency serta serializer.

```powershell
Set-Location ~
git clone --branch task/tugas-9 https://github.com/raynakyla/myportofolio_mobile.git
Set-Location myportofolio_mobile
flutter --version
flutter doctor
flutter pub get --enforce-lockfile
dart run build_runner build --delete-conflicting-outputs
flutter devices
```

Pada `build_runner` **2.17.1** yang dipatok oleh lockfile, flag warisan `--delete-conflicting-outputs` diterima tetapi diabaikan dengan peringatan. Perintah tanpa flag, `dart run build_runner build`, menjalankan generator yang sama dan dipakai di CI. Generate ulang setelah perubahan model. `project.g.dart` dan `experience.g.dart` diabaikan Git.

### Android emulator

Mulai backend dengan panduan [verifikasi lokal](#verifikasi-end-to-end-lokal), lalu nyalakan emulator dari Android Studio. Jalankan `flutter doctor --android-licenses` jika diagnosis Flutter meminta persetujuan lisensi. Ganti ID emulator contoh dengan ID dari `flutter devices`.

```powershell
flutter run -d emulator-5554 "--dart-define=API_BASE_URL=http://10.0.2.2:8000"
```

`10.0.2.2` adalah alamat host dari emulator Android dan nilai bawaan development aplikasi. Manifest debug mengizinkan HTTP untuk Django lokal.

### Chrome

Dengan backend lokal hidup, jalankan dari root repositori Flutter.

```powershell
flutter run -d chrome --web-port 3000 "--dart-define=API_BASE_URL=http://127.0.0.1:8000"
```

Django development mengizinkan origin web `http://localhost:3000` dan `http://127.0.0.1:3000`. `API_BASE_URL` dikompilasi ke aplikasi dan harus berupa origin, misalnya `http://127.0.0.1:8000`. Aplikasi menambahkan rute `/api/v1/…` sendiri. Untuk APK release dan perangkat fisik, gunakan origin HTTPS Django yang dapat dijangkau perangkat. [Konfigurasi release](#cicd-assignment-9).

Bagian tutorial di bawah mencatat versi historis proyek. Gunakan petunjuk Assignment 9 di atas untuk menjalankan branch saat ini.

## Fondasi Tutorial 10: Dependensi, URL API, dan Model Project

Tahap ini menambahkan `http`, `provider`, dan `json_annotation`, serta dev
dependency `build_runner` dan `json_serializable`. Versi hasil resolusi disimpan
di `pubspec.lock`. GET daftar/detail dijelaskan pada bagian berikutnya.
Integrasi provider, login, dan Save Project dijelaskan pada bagian berikutnya.

`lib/config/api_config.dart` membaca `API_BASE_URL` melalui deklarasi kompilasi
`--dart-define`. Nilai default adalah `http://10.0.2.2:8000`, yaitu alamat host
komputer dari emulator Android. Nilai ini berisi origin backend, tanpa
`/api/v1/`; `ApiConfig.projectsUri` membentuk `/api/v1/projects/`.

Contoh berikut menggunakan **PowerShell Windows** dari direktori repo Flutter:

```powershell
Set-Location C:\myportofolio_mobile
flutter pub get
# Pilih ID emulator dari flutter devices; emulator-5554 hanya contoh.
flutter devices
flutter run -d emulator-5554
# Untuk Chrome, gunakan localhost dan port web tetap sesuai CORS backend.
flutter run -d chrome --web-port 3000 --dart-define=API_BASE_URL=http://localhost:8000
```

Hentikan proses `flutter run` sebelumnya dengan `q` sebelum memilih target lain.
Perubahan `--dart-define` memerlukan run/build ulang. Deklarasi ini mengikuti
[konfigurasi kompilasi Dart](https://dart.dev/libraries/core/environment-declarations).
Origin bukan kredensial; jangan menaruh token atau password di deklarasi ini.

Manifest Android debug sudah memiliki izin `INTERNET`; HTTP lokal diizinkan
melalui `usesCleartextTraffic` hanya pada manifest debug. Konfigurasi ini tidak
mengaktifkan HTTP pada manifest main/release. Backend hanya dibaca pada tahap
ini. Sebelum pengujian jaringan emulator pada tahap integrasi berikutnya,
konfigurasi development Django perlu mengizinkan host `10.0.2.2` melalui
`ALLOWED_HOSTS`; konfigurasi backend saat audit belum memuat host tersebut.
Preview Experience dan unit test model dapat dijalankan tanpa backend.

`lib/models/project.dart` mendefinisikan `Project` dengan `@JsonSerializable`.
Model membaca respons JSON datar dengan field `id`, `title`, `description`,
`category`, `role`, `skills`, `thumbnail`, `project_url`, `is_featured`,
`star_count`, `is_starred`, dan `starred_by_names`. `ProjectCategory` tetap
diimpor dari `project_data.dart`, dengan nilai `web`, `product`, dan `creative`.
`ProjectDraft`, form, dialog, dan navigasi tidak diganti oleh model API ini.

`Project.toJson()` hanya menghasilkan delapan field input serializer. `id`,
`star_count`, `is_starred`, dan `starred_by_names` dibaca dari respons tetapi
dikecualikan dari body POST melalui `JsonKey(includeToJson: false)`. URL kosong
atau null dinormalisasi menjadi string kosong karena backend menerima URL
kosong, bukan null. Field opsional yang hilang/null memakai default: URL dan
nama pemberi star `''`, flag `false`, jumlah star `0`, serta `id` nullable.
Field wajib dan kategori yang tidak valid tetap ditolak saat parsing. Pemetaan
ini mengikuti [dokumentasi JsonKey](https://pub.dev/documentation/json_annotation/latest/json_annotation/JsonKey-class.html).

File `*.g.dart` diabaikan oleh Git dan dikecualikan dari analisis statis.
Jalankan generator setelah `flutter pub get` pada checkout baru dan ulangi
setelah mengubah model atau anotasi. Commit hanya source dan tes:

```powershell
dart run build_runner build
dart format lib test
flutter analyze --no-pub
flutter test --no-pub
```

## Tutorial 10: GET Project

`lib/services/api_client.dart` menyediakan GET publik melalui
`ApiConfig.projectsUri`. `ApiClient(client: ...)` menerima `http.Client`,
termasuk `MockClient` untuk tes tanpa server. Respons harus berupa array JSON
datar yang seluruh elemennya cocok dengan model `Project`; daftar kosong tidak
diganti dengan data contoh. Timeout default adalah 15 detik.

`ApiException` membedakan kegagalan HTTP (dengan `statusCode`), respons/JSON
tidak sesuai, dan koneksi/timeout. Pesan publik tidak memuat body server,
HTML, atau detail exception internal. Pemilik client HTTP yang diinjeksi
bertanggung jawab menutupnya; `ApiClient.close()` menutup client bawaannya.

```powershell
flutter test --no-pub test/api_client_test.dart test/project_model_test.dart
```

## Daftar dan Detail Project

Daftar Project dibuka dari Home atau drawer. `ProjectListPage` menyimpan future
di state dan hanya mengambil ulang data saat retry/refresh atau client diganti.
`FutureBuilder` menampilkan loading, kosong, error ramah dengan Coba Lagi, dan
daftar sebenarnya. Pull-to-refresh tetap tersedia saat kosong/error melalui
`AlwaysScrollableScrollPhysics`; ikon Muat ulang proyek juga tersedia untuk
desktop. Kembali dari detail mempertahankan daftar dan posisi scroll.

Kartu memakai `PortfolioGlassPanel`, highlight atas, gradasi icy pink/lavender,
aksen kuning, serta feedback hover/focus/pressed tanpa blur per kartu. Detail
menampilkan deskripsi penuh, kategori, peran, keahlian, status pilihan,
apresiasi, pemberi bintang, dan tautan bila valid. Thumbnail kosong/gagal memakai
fallback. `url_launcher` membuka tautan HTTP/HTTPS; skema lain tidak dijalankan.
Detail memakai snapshot hasil GET daftar; buka ulang/refresh daftar untuk data
terbaru. Dari konfirmasi Save, aksi Lihat daftar proyek membuka daftar
dengan GET baru.

Untuk mencoba backend lokal, jalankan Django pada terminal PowerShell terpisah:

```powershell
Set-Location C:\myportofolio
$env:PRODUCTION = 'False'
.\env\Scripts\python.exe manage.py runserver
```

Lalu jalankan Flutter dari repo mobile dengan origin CORS development yang cocok:

```powershell
Set-Location C:\myportofolio_mobile
flutter run -d chrome --web-port 3000 --dart-define=API_BASE_URL=http://localhost:8000
```

Buka Lihat Proyek, pilih kartu, kembali, dan muat ulang. Jika backend kosong,
halaman menampilkan keadaan kosong tanpa data contoh. Tes otomatis dapat
dijalankan tanpa Django: `flutter test --no-pub`. Pada Windows, penggunaan
plugin native seperti `url_launcher` juga memerlukan dukungan symlink untuk
target desktop; pengujian runtime Chrome tidak membuktikan build Android atau
Windows desktop sudah diverifikasi.

Verifikasi tahap GET/layar: `flutter analyze --no-pub` bersih dan seluruh
73 tes lulus (termasuk 8 tes HTTP dan 13 tes layar baru). Uji Chrome dengan
Django lokal mengonfirmasi GET 200, Home → daftar → detail → Back, refresh,
fallback thumbnail, dan layout jendela sempit/lebar. Keadaan kosong,
error/retry, pull-to-refresh, teks 200%, serta kegagalan launcher diuji secara
otomatis. Tautan eksternal belum dibuka dalam uji manual, dan build Android
serta Windows desktop belum diuji.

## Autentikasi Tutorial 10

Fondasi sesi Tutorial 10 menyediakan `ApiClient.obtainToken(username, password)`
dan `logout(token)`, dengan JSON login, header Token untuk logout, serta validasi
respons/token DRF. Error yang ditampilkan tidak memuat password, token, body HTML,
atau detail server. `AuthState` adalah ChangeNotifier yang disediakan bersama
ApiClient melalui provider; injeksi `MyApp(apiClient: ...)` tetap didukung.
Token hanya disimpan dalam memori dan hilang saat aplikasi dimulai ulang.
Logout segera membersihkan state lokal walaupun pencabutan server gagal.
Pembatalan login mengabaikan respons yang datang belakangan.

`LoginPage` memvalidasi field wajib, menyembunyikan password, menonaktifkan
submit selama request, dan menampilkan indikator serta error ramah. Login yang
berhasil mengembalikan `true`; Batal/Back mengembalikan hasil gagal tanpa
membuka form tujuan. `ensureLoggedIn(context)` langsung berhasil untuk sesi
aktif, atau menunggu hasil layar Login. Semua akses Tambah Project dari Home
dan drawer menggunakan guard yang sama. Penutupan drawer memakai Scaffold,
bukan pop halaman. Home dan drawer menampilkan Login/Logout secara reaktif.
Logout kembali ke Home dan tetap membersihkan sesi lokal saat server gagal.

Layar Login memakai panel kaca, highlight tepi, font lokal, dan gradasi pastel
yang sama. Keyboard dan teks 200% dapat digulir agar field/tombol tetap terjangkau.
Tidak ada penyimpanan token ke disk, auto-login setelah restart, atau pencatatan
kredensial. Error memakai pesan aman. Django menentukan siapa yang diizinkan
menyimpan proyek melalui pemeriksaan superuser.

```powershell
flutter test --no-pub test/auth_api_test.dart test/auth_state_test.dart test/auth_widgets_test.dart
flutter analyze --no-pub
flutter test --no-pub
flutter run -d chrome --web-port 3000 --dart-define=API_BASE_URL=http://localhost:8000
```

Untuk uji manual yang berhasil, isi kredensial sendiri di form Login menggunakan
akun Django lokal. Jangan memasukkan password/token ke chat, log, atau source.
Sesudah masuk, periksa perubahan aksi menjadi Logout dan akses form Project;
logout lalu periksa bahwa akses tersebut meminta login lagi. Refresh penuh
browser/hot restart menghapus sesi dalam memori.

Verifikasi autentikasi: format dan analyzer bersih; seluruh 111 tes lulus,
termasuk 23 tes API/state dan 15 tes widget autentikasi baru. Login berhasil,
gagal, dibatalkan saat request berjalan, guard Home/drawer, perubahan aksi sesi,
logout gagal, serta layout 200% dengan ruang keyboard diuji otomatis. Django
lokal berhasil berjalan; peluncuran Flutter Chrome pada port 3000 dicoba,
tetapi koneksi web debug service berakhir dengan timeout. Login/logout manual
belum terverifikasi. Computer-use juga dihentikan otomatis karena URL browser
Windows tidak dapat dipastikan untuk pemeriksaan kebijakan. Tidak ada
kredensial nyata yang digunakan atau dicatat.

## Menyimpan Project melalui API

Save mengirim lima isian form yang sudah divalidasi ke `POST /api/v1/projects/`
dengan token aktif. URL opsional dikirim sebagai string kosong. Selama
request berlangsung, tombol menampilkan progres dan mencegah submit ganda.
Respons `201` menampilkan konfirmasi dari data Django, mengosongkan form, dan
menyediakan aksi **Lihat daftar proyek** untuk memuat ulang daftar.

Isian dipertahankan ketika login dibatalkan atau penyimpanan gagal. Jika
Django menolak token, sesi lokal dibersihkan. **Login ulang** memulihkan sesi,
dan pengguna dapat menekan Save kembali. Jika akun tidak punya izin
superuser, aplikasi menampilkan alasan dan mempertahankan sesi. Jika hasil
penyimpanan tidak dapat dikonfirmasi karena masalah koneksi atau respons,
periksa daftar sebelum mencoba menyimpan lagi.

## CI/CD Tutorial 10

Pada Tutorial 10, job manual menggunakan Flutter 3.47.9 untuk mengambil dependency dari lockfile, menghasilkan serializer, memeriksa format, menjalankan analyzer, dan menjalankan tes. Cakupan dilaporkan dengan mengecualikan `*.g.dart` tanpa ambang kelulusan. Assignment 9 mengganti job pemeriksaan dengan reusable workflow dan mempertahankan job APK serta versi toolchain.

## Verifikasi End-to-End Lokal

Gunakan clone backend baru di direktori terpisah agar pengujian memakai SQLite lokal. Jalankan perintah berikut di PowerShell.

```powershell
Set-Location ~
git clone --branch task/tugas-9 https://github.com/raynakyla/myportofolio.git myportofolio-qa
Set-Location myportofolio-qa
python -m venv env
$djangoPython = '.\env\Scripts\python.exe'
& $djangoPython -m pip install -r requirements.txt
$env:PRODUCTION = 'False'
& $djangoPython manage.py migrate
& $djangoPython manage.py test
& $djangoPython manage.py createsuperuser --username studio-owner
& $djangoPython manage.py shell -c "from django.contrib.auth import get_user_model; get_user_model().objects.create_user(username='studio-reader')"
& $djangoPython manage.py changepassword studio-reader
& $djangoPython manage.py runserver 127.0.0.1:8000
```

Pada Django, GET daftar dan detail Experience bersifat publik. Ketiga endpoint Experience memakai `TokenAuthentication` lebih dahulu, lalu `SessionAuthentication`. Create melalui `POST /api/v1/experiences/` hanya tersedia untuk superuser. Token pengguna biasa dapat login tetapi POST mendapat HTTP 403. Sesi web tetap memakai cookie Django dan CSRF untuk request yang mengubah data.

1. Jalankan Flutter di emulator atau Chrome dengan origin lokal di atas. Dalam keadaan logout, buka **View Experiences**. Setelah entri dibuat, ulangi dalam keadaan logout dan buka **View details** untuk memeriksa GET detail publik.
2. Pilih **Add Experience**, login sebagai `studio-owner`, isi judul unik, cerita, dan kategori. Tekan **Save experience**. Cocokkan UUID pada dialog **Experience saved.** dengan detail setelah memilih **View experiences**. Untuk memeriksa GET langsung, salin UUID ke perintah PowerShell berikut. Kedua GET dapat dijalankan tanpa header autentikasi.

   ```powershell
   $api = 'http://127.0.0.1:8000/api/v1'
   $experienceId = Read-Host 'UUID yang ditampilkan dialog sukses'
   Invoke-RestMethod "$api/experiences/"
   Invoke-RestMethod "$api/experiences/$experienceId/"
   ```

3. Logout, lalu login sebagai `studio-reader`. Coba Save Experience dengan isian valid. SnackBar izin harus muncul, isi form tetap tersedia, dan sesi tetap aktif. Logout sebelum beralih ke akun superuser.
4. Login lagi sebagai `studio-owner` di Flutter dan siapkan draft baru dengan judul unik. Sebelum menekan Save, cabut token akun yang sama dari terminal kedua. DRF menggunakan token yang sama untuk akun tersebut sampai logout mencabutnya. Perintah berikut meminta password secara interaktif dan menyimpan token dalam variabel tanpa mencetaknya.

   ```powershell
   $api = 'http://127.0.0.1:8000/api/v1'
   $owner = Get-Credential -UserName 'studio-owner' -Message 'Akun Django lokal'
   $loginBody = @{
     username = $owner.UserName
     password = $owner.GetNetworkCredential().Password
   } | ConvertTo-Json
   try {
     $authResult = Invoke-RestMethod "$api/auth/token/" -Method Post -ContentType 'application/json' -Body $loginBody
     $headers = @{ Authorization = "Token $($authResult.token)" }
     (Invoke-WebRequest "$api/auth/logout/" -Method Post -Headers $headers -UseBasicParsing).StatusCode
   } finally {
     Remove-Variable owner, loginBody, authResult, headers -ErrorAction SilentlyContinue
   }
   ```

   Hasil logout adalah HTTP 204. Tekan Save di Flutter untuk memicu HTTP 401. Batalkan login sekali untuk memeriksa bahwa draft masih ada. Pilih Save lagi untuk membuka login, lalu masuk. Tekan **Save experience** sekali lagi untuk mengirim draft. Koleksi harus menampilkan satu entri dengan judul uji tersebut.

## CI/CD Assignment 9

[Workflow CI](.github/workflows/main.yaml) berjalan saat push ke `main` atau `task/tugas-9`, dan saat pull request. Job `build` memanggil `flutter_package.yml@v2` dari Very Good Workflows. Setup memeriksa lockfile, menjalankan `flutter pub get --enforce-lockfile`, dan menghasilkan kedua serializer sebelum reusable workflow memeriksa format, menganalisis `lib` dan `test`, serta menjalankan tes dengan urutan acak. Laporan cakupan mencakup `lib` dan mengecualikan `**/*.g.dart`. Ambang kelulusan **95%** memberi ruang untuk variasi runner dari baseline Very Good CLI lokal **96,86%** (1.880 dari 1.941 baris kode yang ditulis di `lib`). [Sumber reusable workflow v2](https://github.com/VeryGoodOpenSource/very_good_workflows/blob/v2/.github/workflows/flutter_package.yml).

Setelah `build` sukses, `build_apk` menyiapkan Flutter 3.47.9, JDK 17, Android SDK 36, Build Tools 36.0.0, dan NDK 28.2.13676358. Job tersebut mengambil dependency secara terkunci dan menghasilkan serializer lagi di checkout-nya sendiri. APK dirakit dalam mode release dan memakai konfigurasi tanda tangan debug yang sudah ada. Upload gagal jika `build/app/outputs/flutter-apk/app-release.apk` tidak ditemukan.

### Origin API untuk APK release

Alamat PWS yang tercantum di konfigurasi Django adalah [rayna-kayla-myportofolio.pws.cs.ui.ac.id](https://rayna-kayla-myportofolio.pws.cs.ui.ac.id/). Saat diperiksa, endpoint HTTPS `/api/v1/experiences/` dan `/api/v1/projects/` mengembalikan **404**. Branch Django Assignment 9 tersedia di GitHub. Deploy API pada origin HTTPS belum terverifikasi.

Setelah deployment Assignment 9 tersedia, periksa kedua endpoint GET publik dan pastikan responsnya HTTP 200 dengan JSON. Di repositori **mobile**, buka **Settings → Secrets and variables → Actions → Variables → New repository variable**. Isi nama `API_BASE_URL` dan nilainya dengan origin HTTPS yang telah diverifikasi, tanpa `/api/v1/`, query, atau informasi login. Workflow memasukkan origin ini dengan `--dart-define=API_BASE_URL`. Jika variabel kosong, workflow tetap memverifikasi kompilasi dan mengeluarkan peringatan. Artifact saat itu adalah **APK build-only** dengan origin placeholder `https://example.invalid`. [Panduan variabel GitHub Actions](https://docs.github.com/en/actions/how-tos/write-workflows/choose-what-workflows-do/use-variables#creating-configuration-variables-for-a-repository).

### Mengunduh APK

1. Push commit ke branch `task/tugas-9` untuk memicu CI.
2. Buka **Actions → CI**, pilih run untuk commit tersebut, dan pastikan kedua job sukses.
3. Pada **Artifacts**, unduh **app-release-apk** dan ekstrak `app-release.apk`. Simpan tautan branch dan run yang sesuai untuk submission. [Panduan unduh artifact](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/download-workflow-artifacts).
4. Jika origin API sudah dikonfigurasi dan APK berhasil dibuat ulang, instal APK pada perangkat uji. Periksa **View Experiences** dan buka satu detail dari perangkat. Pengujian perangkat fisik belum dilakukan pada milestone ini.

## Struktur Penting

| Lokasi | Fungsi |
| --- | --- |
| `lib/main.dart` | Entry point, tema, named routes, dan injeksi `ApiClient` serta `AuthState`. |
| `lib/screens/` | Home, login, daftar/detail/form Experience, serta daftar/detail/form Project. |
| `lib/models/experience.dart`, `lib/models/experience_data.dart` | Model JSON Experience, draft tervalidasi, dan kategori Django. |
| `lib/models/project.dart`, `lib/models/project_data.dart` | Model JSON dan kategori Project. |
| `lib/services/api_client.dart`, `lib/config/api_config.dart` | GET dan POST melalui HTTP, klasifikasi `ApiException`, serta origin dan rute API. |
| `lib/auth/` | Sesi token dalam memori, guard login, dan logout. |
| `lib/widgets/`, `lib/theme/` | Drawer bertipe, kartu aksi, brand panel, komponen kaca, konten detail, dialog konfirmasi, dan palet. |
| `assets/fonts/` | Font Playfair Display, DM Sans, atribusi, dan lisensi. |
| `test/` | Tes model, API dengan `MockClient`, navigasi, layout, pemuatan data, dan pemulihan sesi. |
| `android/`, `web/` | Konfigurasi platform Android dan web. |
| `pubspec.yaml`, `pubspec.lock` | Dependensi, versi terkunci, dan registrasi aset. |
| `.github/workflows/main.yaml` | Pemeriksaan Flutter dan pembuatan artifact APK. |

Pada Tutorial 9 tahap 5, `menu.dart` dipindah menjadi `screens/home_page.dart`, dan `portfolio_style.dart` dipisah menjadi palet warna dan widget panel glass. Pada perbaikan Tugas 8, kartu aksi dan metadatanya diekstrak ke `widgets/portfolio_action_card.dart`. Hero dan `InfoCard` khusus Home masih berada di file Home.

## Pemeriksaan Kode

Setelah menginstal dependency dan menjalankan generator, jalankan perintah berikut dari root repositori Flutter.

```powershell
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-pub
flutter test --no-pub --coverage
git diff --check
git check-ignore -- lib/models/project.g.dart lib/models/experience.g.dart
```

Pada verifikasi Assignment 9, **199 tes Flutter** dan **111 tes Django** lulus. Angka Flutter mencakup unit test dan widget test. Pengujian end-to-end terpisah menjalankan Flutter melalui HTTP lokal ke Django dengan SQLite sementara. Hasil tersebut adalah hasil lokal. Hasil GitHub Actions dan APK harus dilihat pada run untuk commit CI yang dikirim. Sebagai catatan historis, pemeriksaan Tugas 8 melaporkan 36 tes Flutter lulus.

## Font dan Lisensi

Tipografi aplikasi mobile menggunakan font open source dari repositori resmi
Google Fonts. Pilihan ini merupakan penyesuaian visual baru untuk aplikasi
mobile dan bukan font asli yang digunakan oleh situs Django.

- [Playfair Display](https://github.com/google/fonts/tree/main/ofl/playfairdisplay)
  dipakai untuk hero heading, judul bagian, dan brand. Lisensi lengkapnya ada
  di [assets/fonts/playfair_display/OFL.txt](assets/fonts/playfair_display/OFL.txt).
- [DM Sans](https://github.com/google/fonts/tree/main/ofl/dmsans) dipakai untuk
  body, informasi, tombol, label, dan SnackBar. Lisensi lengkapnya ada di
  [assets/fonts/dm_sans/OFL.txt](assets/fonts/dm_sans/OFL.txt).

Kedua font menggunakan SIL Open Font License 1.1. Catatan detail aset dan weight
yang digunakan tersedia di [assets/fonts/README.md](assets/fonts/README.md).

## Tutorial 9

Pada tahap ini saya melanjutkan Home dari Tugas 7 menjadi aplikasi yang bisa
berpindah halaman dan menerima isian Experience. Pengerjaannya bertahap:
halaman awal form, drawer, input dan validasi, ringkasan, perapian folder,
polish tampilan, lalu pengujian dan dokumentasi. Data masih lokal di halaman;
tombol Save belum mengirim apa pun ke Django.

### Sumber instruksi dan penyesuaian proyek

Acuan yang saya baca adalah
[Tutorial 09: Flutter Navigation, Layouts, Forms, and Input Elements](https://pbp.cs.ui.ac.id/tutorial/tutorial-9.html)
pada situs resmi **PBP Gasal 2026/2027**.

Contoh Tutorial 9 memakai **Tambah Proyek**. Pada implementasi awal saya
menambahkan **Tambah Experience** untuk bagian Pengalaman pada portofolio.
Dalam pengerjaan Tugas 8, alur **Tambah Project** dipulihkan sebagai aksi dan
halaman tersendiri. Sekarang keduanya tersedia di Home dan drawer. Penjelasan
berikut mengikuti perilaku kode saat ini.

### Alur navigasi dan drawer

- Di Home, kartu **Tambah Experience** membuka `ExperienceFormPage`, sedangkan
  **Tambah Project** membuka `ProjectFormPage`. Callback `ItemCard` memanggil
  `openPortfolioDestination()`, yang memakai
  `Navigator.of(context).pushNamedAndRemoveUntil()` dengan predicate
  `(route) => route.isFirst`. Nama route `/experience/add` dan `/project/add`
  terdaftar di `MaterialApp.routes`; Home tetap berada di bawah satu form.
- Drawer yang sama berisi **Home**, **Tambah Experience**, dan **Tambah Project**
  pada ketiga halaman. Ikon menu ada di kiri Home;
  pada form, Back tetap di kiri dan ikon menu ada di kanan.
- Memilih halaman yang sedang aktif hanya menutup drawer melalui
  `Scaffold.of(context).closeDrawer()`.
- Dari form, pilihan Home memakai `popUntil((route) => route.isFirst)` untuk
  kembali ke Home yang sudah ada. Dengan begitu, bolak-balik lewat drawer
  tidak membuat banyak salinan halaman.
- Berpindah antarform membuang route form sebelumnya dan mempertahankan Home.
  Isian form yang ditinggalkan tidak disimpan sebagai draft permanen.
- Back saat drawer terbuka menutup drawer terlebih dahulu. Back dari form
  kembali ke Home. `Navigator.pop()` pada dialog hanya menutup dialog.

Isian tetap ada ketika drawer ditutup atau dialog ditutup. Jika pengguna
keluar dari form ke Home lalu membuka form lagi, halaman dan state form baru
dibuat; isian lama tidak disimpan sebagai draft permanen.

### Input dan validasi

Field mengikuti model `Experience` pada proyek Django lokal
`C:\myportofolio\main\models.py` yang diperiksa saat implementasi:

| Input | Aturan saat ini |
| --- | --- |
| Judul | Wajib setelah `trim()`, maksimal 255 karakter. |
| Deskripsi | Wajib setelah `trim()`; boleh beberapa baris. |
| Kategori | Wajib memilih Career, Organizations, Community, Competition, Personal Project, atau Certification. |
| URL thumbnail | Opsional; jika diisi harus URL HTTP/HTTPS yang valid, maksimal 200 karakter. |
| Tanggal mulai | Opsional, dengan format `YYYY-MM-DD HH:mm` dalam UTC. Tersedia pemilih tanggal dan waktu. |
| Masih berlangsung | Aktif secara default. Mengaktifkannya mengosongkan dan menonaktifkan tanggal akhir. |
| Tanggal akhir | Diperlukan jika status masih berlangsung dimatikan. Harus tanggal/waktu valid dan tidak boleh sebelum tanggal mulai jika tanggal mulai diisi. |

Di model Django, nama field URL adalah `thumbnail`, bukan `thumbnail_url`.
`started_at` pada versi model yang diperiksa sudah opsional, bukan lagi
`auto_now_add`. `is_ongoing` merupakan properti yang dihitung dari kosongnya
`ended_at`, sehingga snapshot Flutter juga menghitungnya dengan cara itu.

`GlobalKey<FormState>` dibuat sekali di state halaman. Saat Save ditekan,
`FormState.validate()` menjalankan validator. Jika gagal, kode membaca
`hasError` dari `form.fields` untuk menemukan error pertama, lalu memakai
`Scrollable.ensureVisible()` agar field itu terjangkau, tanpa menjalankan
validasi kedua untuk mencarinya. Setelah percobaan Save, perubahan isian
memicu validasi kembali; rebuild biasa tidak memicu satu putaran tambahan.
Jika semuanya valid, teks
dirapikan di snapshot `ExperienceDraft` dan ringkasan dibuka. Controller form
tidak dikosongkan. Jika isian diedit lagi, snapshot lama ditandai tidak berlaku
dan Save berikutnya menyiapkan snapshot baru.

Form Project menggunakan field wajib `title`, `description`, `category`, `role`,
dan `skills`. Judul, peran, dan keahlian masing-masing dibatasi 255 karakter;
teks kosong atau hanya spasi ditolak. Pilihannya adalah Web Development (`web`),
Product & UX (`product`), dan Creative Work (`creative`). Project saat ini masih
memakai `validateGranularly()` untuk memvalidasi sekaligus menemukan field salah.
Field URL dan status featured Project belum ditampilkan pada form ini.

Label tetap terlihat saat field terisi. Field disusun satu kolom dalam panel
dengan lebar maksimum 720 px; `SingleChildScrollView` membuat bagian bawah
form dan Save tetap bisa dijangkau ketika ruang berkurang. Warna, font lokal,
panel glass, latar, dan tombol aksi dipakai bersama agar tampilannya konsisten.

### Dialog ringkasan

Setelah validasi berhasil, `showDialog()` membuka `ExperienceSummaryDialog`
yang membangun `AlertDialog` berjudul **Ringkasan Experience**.
Isinya berasal dari snapshot yang baru dibuat: judul, deskripsi, label kategori,
URL thumbnail, tanggal mulai, status berlangsung, dan tanggal akhir. Nilai
opsional kosong ditulis **Tidak diisi**, sedangkan tanggal akhir pengalaman
yang masih berlangsung ditulis **Belum berakhir — masih berlangsung**.
Tanggal yang terisi memakai format `YYYY-MM-DD HH:mm UTC`.

Dialog menggunakan panel glass yang cukup opak. Kontennya bisa digulir dan
tombol Tutup berada di luar area gulir. Setelah dialog ditutup, pengguna bisa
memeriksa atau mengoreksi isian yang sama. Tulisan preview lokal menjelaskan
bahwa data belum dikirim ke server; tidak ada klaim berhasil tersimpan di Django.

Form Project memakai `showDialog()` dengan `ProjectSummaryDialog`, juga berupa
`AlertDialog`, untuk menampilkan judul, deskripsi, kategori, peran, dan keahlian.
Tombol Tutup mengembalikan pengguna ke form Project dengan isian yang sama.
Kedua dialog adalah preview lokal.

### Cara mencoba

1. Jalankan `flutter pub get`, lalu `flutter run -d chrome` dari folder proyek.
2. Dari Home, buka kartu Tambah Experience. Coba Back, lalu buka form dari
   drawer. Ulangi perpindahan Home dan form beberapa kali.
3. Tekan Save tanpa mengisi apa pun. Error judul, deskripsi, dan kategori
   harus muncul, tanpa dialog.
4. Coba judul berisi spasi saja, URL `bukan-url`, tanggal `2026-02-30 10:00`,
   atau tanggal akhir sebelum tanggal mulai. Periksa error di field terkait.
5. Isi judul dan deskripsi, pilih kategori, lalu biarkan pilihan opsional kosong
   dengan status Masih berlangsung aktif. Save harus menampilkan ringkasan.
6. Tutup dialog dan pastikan isian masih sama. Coba matikan Masih berlangsung,
   isi tanggal mulai/akhir UTC yang valid, lalu Save lagi.
7. Masukkan deskripsi beberapa paragraf. Coba pada lebar 390 px dan 1280 px,
   gulir isi dialog sampai bawah, dan pastikan Tutup tetap terjangkau.
8. Gunakan Tab/Shift+Tab dan Enter untuk memeriksa fokus keyboard. Di desktop,
   coba hover dan klik Save; di HP, periksa form saat keyboard nyata tampil.
9. Buka Tambah Project dari Home dan drawer. Coba Save kosong, lalu isi judul,
   deskripsi, kategori, peran, dan keahlian. Periksa kelima nilai di ringkasan,
   tutup dialog, lalu kembali ke Home atau pindah ke Experience lewat drawer.

Daftar ini adalah panduan mencoba aplikasi; belum semuanya merupakan catatan
pengujian manual yang sudah selesai.

### Pengujian dan batas implementasi

- Pada tahap sebelumnya terdapat 23 tes lulus; setelah pemulihan Project dan
  perbaikan rubrik Experience, hasil terakhir menjadi 36 tes lulus. Cakupannya
  termasuk lebar 320/390/1280 px,
  teks 200%, inset keyboard, fokus keyboard, input salah/valid, dialog panjang,
  serta retensi isian. Pemeriksaan tersebut bukan pengganti keyboard HP nyata.
- Pemeriksaan visual build terbaru di Chrome belum selesai karena kontrol
  komputer dihentikan dengan Escape. Hasil tes otomatis di atas tidak dianggap
  sebagai bukti pemeriksaan visual Chrome yang sudah selesai.
- Belum ada API, autentikasi, database, penyimpanan lintas sesi, atau daftar
  Project/Experience yang diperbarui setelah Save. Lihat Proyek dan Logout masih SnackBar.
- Keyboard mobile nyata dan perilaku Back sistem Android/iOS tetap memerlukan
  pengujian pada perangkat atau emulator yang sesuai.

## Riwayat dan Refleksi

- **Tutorial 8.** Proyek Flutter dibuat di repositori mobile ini. Halaman utama
  dipisahkan ke `menu.dart` (sekarang `lib/screens/home_page.dart`), lalu diisi
  identitas, tiga aksi dengan SnackBar, dan font lokal.
- **Tugas 7.** Layout ponsel dirapatkan supaya aksi pertama lebih mudah terlihat.
  Di desktop, tepi AppBar, hero, dan grid disejajarkan. Kartu aksi bisa bertambah
  tinggi saat teks membungkus. Tema kaca pastel diperhalus dengan permukaan icy
  pink, butter yellow, dan lavender serta umpan balik hover, tekan, dan fokus
  keyboard.
- **Tutorial 09.** Navigasi Home ke form, drawer bersama, input/validator, dan
  dialog ringkasan ditambahkan bertahap. Implementasi awal berfokus pada
  Experience; alur Project kemudian dipulihkan saat pengerjaan Tugas 8.
- **Tugas 8 (2026/2027).** Form Experience dipertahankan sebagai halaman
  `StatefulWidget` tersendiri dengan `Form` dan `GlobalKey<FormState>`.
  Project dan Experience dapat dibuka dari kartu Home maupun drawer. Save
  Experience memakai `validate()` dan `AlertDialog`, kartu aksi dipisah ke
  `widgets/`, dan tes diperluas. Save kedua form masih berupa preview lokal;
  data belum disimpan ke Django. Hasil tes tidak membuktikan pemeriksaan
  browser/perangkat terbaru atau pengumpulan tugas sudah selesai.

Jawaban Tugas 7 berikut dipertahankan sebagai catatan tahap tersebut. Untuk
perubahan form, lokasi kartu aksi, dan navigasi yang sekarang dipakai, lihat
[Tugas 8](#tugas-8) serta bagian Tutorial 9 di atas.

### Tugas 7

1. **Apa itu widget tree dan bagaimana hubungan parent–child bekerja?**

   Widget tree adalah susunan widget yang menjelaskan bagaimana antarmuka
   dibentuk. Saya membacanya mulai dari `runApp(const MyApp())`. `MyApp`
   membangun `MaterialApp`, yang memakai `MyHomePage` sebagai `home`.
   `MyHomePage` lalu membangun `Scaffold` dengan `AppBar` di atas dan
   `Stack` sebagai isi halaman.

   Parent menyusun dan memberi batas ruang ke child. Misalnya, di dalam
   `ItemCard`, `Row` menyusun kotak ikon, label, dan panah secara mendatar.
   `Expanded` memberi label sisa lebar yang tersedia sehingga teks bisa
   membungkus saat ukuran font diperbesar. Widget seperti `Padding` menerima
   satu `child`, sedangkan `Row` dan `Column` menerima daftar `children`.
   [Panduan antarmuka Flutter](https://docs.flutter.dev/ui)

2. **Widget apa saja yang dipakai di aplikasi ini?**

   Daftar ini mengikuti konstruktor widget di `lib/main.dart` dan
   `lib/screens/home_page.dart`. Keduanya memakai `package:flutter/material.dart`,
   dan `main.dart` juga mengimpor `screens/home_page.dart`.

   **Widget buatan proyek**

   - `MyApp` membangun aplikasi dan mengatur tema serta halaman awal.
   - `MyHomePage` menyusun AppBar, latar, hero, dan menu aksi.
   - `_HeroCard` membungkus sapaan, bio, dan bagian identitas.
   - `_PastelOrb` menggambar aksen gradasi bulat di latar.
   - `InfoCard` menampilkan satu pasangan label dan nilai, misalnya NPM.
   - `ItemCard` membangun satu kartu aksi dari data `ItemHomepage`.

   **Widget Flutter untuk tampilan dan interaksi**

   - `MaterialApp` menyiapkan aplikasi Material, tema, dan halaman awal.
   - `Scaffold` menyediakan kerangka halaman dengan slot `appBar` dan `body`.
   - `AppBar` menampilkan tulisan “Rayna.” dan “MYPORTFOLIO” di bagian atas.
   - `Text` menampilkan judul, bio, identitas, label menu, dan pesan.
   - `Icon` menampilkan ikon aksi dan panah pada kartu.
   - `OutlinedButton` menangani aktivasi kartu dan memberi umpan balik saat
     diarahkan, ditekan, atau mendapat fokus keyboard.
   - `SnackBar` menampilkan pesan singkat yang mengambang ketika aksi dipilih.

   **Widget Flutter untuk layout dan dekorasi**

   - `Stack` menumpuk gradasi latar, ornamen, dan konten halaman.
   - `Positioned` menempatkan ornamen di dalam `Stack`, sedangkan
     `Positioned.fill` membuat latar gradasi mengisi area `Stack`.
   - `DecoratedBox` melukis gradasi dan bayangan, misalnya pada hero dan kartu
     aksi.
   - `Container` menggabungkan ukuran, padding, dan dekorasi, misalnya pada
     AppBar dan kartu identitas.
   - `IgnorePointer` membuat ornamen latar mengabaikan input pointer.
   - `SafeArea` memberi jarak aman dari area sistem, seperti indikator navigasi.
   - `SingleChildScrollView` membuat isi halaman bisa digulir secara vertikal
     saat ruangnya kurang.
   - `Padding` memberi jarak di sekeliling konten utama.
   - `Center` memusatkan isi AppBar dan blok konten secara horizontal.
   - `ConstrainedBox` membatasi ukuran, misalnya lebar maksimum konten dan
     tinggi minimum kartu aksi.
   - `Column` menyusun isi halaman atau isi kartu identitas secara vertikal.
   - `Row` menyusun elemen secara horizontal, misalnya ikon, label, dan panah.
   - `SizedBox` memberi jarak antarelemen atau menentukan ukuran tertentu.
   - `Expanded` membagi sisa ruang di dalam `Row`, misalnya untuk label aksi.
   - `LayoutBuilder` membaca batas ukuran dari parent untuk menentukan susunan
     kartu identitas dan jumlah kolom menu.
   - `Wrap` menata kartu dalam beberapa baris sesuai lebar yang tersedia.

   `ItemHomepage` adalah model data untuk nama, ikon, dan warna kartu.
   `ThemeData` dan `BoxDecoration` adalah konfigurasi tampilan. Kode mengakses
   `MediaQuery` dan `ScaffoldMessenger` melalui metode yang menerima
   `context`. Pembahasan cara memakainya ada di jawaban nomor 5.

3. **Apa fungsi `MaterialApp` dan mengapa sering dipakai di akar aplikasi?**

   `MaterialApp` menyiapkan hal-hal yang dipakai bersama oleh halaman Material,
   seperti tema, navigasi dasar, dan `ScaffoldMessenger` untuk SnackBar.
   Karena pengaturan ini dipakai oleh widget di bawahnya, masuk akal untuk
   menaruhnya dekat akar aplikasi. Di proyek ini, `MyApp` adalah widget yang
   diberikan ke `runApp()`, dan hasil `build()`-nya adalah `MaterialApp`.

   Di `main.dart`, `useMaterial3: true` mengaktifkan Material 3. Skema warna
   pastel dan font utama DM Sans ditetapkan di `ThemeData`, lalu `home`
   memilih `MyHomePage` sebagai halaman awal. Widget seperti
   `Scaffold` dan `OutlinedButton` mendapat pengaturan Material dari sana.
   Judul tertentu memilih Playfair Display lewat `TextStyle` di halaman.
   [Dokumentasi MaterialApp](https://api.flutter.dev/flutter/material/MaterialApp-class.html)

4. **Kapan memakai `StatelessWidget` dan `StatefulWidget`?**

   Saya memakai `StatelessWidget` jika tampilan bisa dibangun dari data yang
   diterima dan kondisi di sekitarnya. Contohnya, `InfoCard` menerima label
   dan nilai, lalu menyesuaikan padding dengan lebar layar. Widget stateless
   bisa dibangun ulang saat konfigurasinya atau data yang dibacanya dari
   `context` berubah.

   `StatefulWidget` cocok jika tampilan perlu menyimpan data yang berubah
   selama widget masih aktif. Misalnya, jika nanti ada formulir proyek dengan
   isian yang berubah, nilai lokalnya bisa disimpan di objek `State` terpisah.
   `setState()` memberi tahu Flutter untuk membangun ulang bagian tersebut
   setelah state berubah.

   `MyHomePage` tetap stateless karena identitas dan daftar menunya tetap.
   Ketika kartu ditekan, callback `onPressed` pada `ItemCard` meminta
   `ScaffoldMessenger` menampilkan SnackBar. Pengelolaan pesan dilakukan oleh
   `ScaffoldMessenger`, dan umpan balik tekan serta fokus ditangani oleh
   `OutlinedButton`. Halaman bisa merespons pengguna tanpa menyimpan state
   lokal sendiri. [StatelessWidget](https://api.flutter.dev/flutter/widgets/StatelessWidget-class.html)
   · [StatefulWidget](https://api.flutter.dev/flutter/widgets/StatefulWidget-class.html)

5. **Apa itu `BuildContext` dan bagaimana dipakai di `build()`?**

   `BuildContext` adalah pegangan ke posisi widget di dalam widget tree.
   Posisi ini penting karena Flutter bisa mencari informasi atau layanan dari
   ancestor widget tersebut. Parameter `context` pada `build()` menunjuk ke
   widget yang sedang membangun bagian antarmukanya.

   Di `MyHomePage.build()`, `MediaQuery.sizeOf(context).width` dipakai untuk
   memilih padding dan tinggi AppBar saat lebar layar di bawah 600 piksel logis.
   Di `_HeroCard`, `MediaQuery.textScalerOf(context)` membantu menentukan
   apakah NPM dan kelas masih muat berdampingan. Saat tombol ditekan,
   `ScaffoldMessenger.of(context)` memakai context dari `ItemCard.build()`
   untuk menemukan messenger di atasnya. Callback kemudian menghapus
   SnackBar aktif dan menampilkan pesan yang baru.
   [Dokumentasi BuildContext](https://api.flutter.dev/flutter/widgets/BuildContext-class.html)

6. **Apa bedanya hot reload, hot restart, dan full restart?**

   - **Hot reload** memuat perubahan kode Dart dan membangun ulang widget
     sambil mempertahankan state yang sedang berjalan. `main()` dan
     `initState()` pada state yang sudah ada tidak dipanggil ulang. Ini cocok
     untuk mencoba perubahan padding atau warna kartu di `screens/home_page.dart` saat
     aplikasi sedang berjalan dalam mode debug.
   - **Hot restart** memulai ulang aplikasi Flutter dari `main()` dan
     menghapus state di memori. Saat objek `State` baru dibuat dan dipasang,
     `initState()`-nya dijalankan. Kode aplikasi di `lib/` belum punya
     implementasi `initState()`. Contoh yang relevan untuk proyek ini adalah
     mengganti widget yang diberikan ke `runApp()` di `main()`.
   - **Full restart** berarti menghentikan aplikasi lalu menjalankan
     `flutter run` lagi. Ini diperlukan, misalnya, untuk melihat perubahan
     kode Kotlin di `MainActivity.kt` saat menjalankan target Android.
     [Dokumentasi hot reload Flutter](https://docs.flutter.dev/tools/hot-reload)

### Tugas 8

Refleksi ini untuk Tugas Individu 8 PBP semester 2026/2027 dan mengikuti kode
yang sekarang ada di branch `task/tugas-8`.

1. **Apa perbedaan `Navigator.push()`, `Navigator.pushReplacement()`, dan
   `Navigator.pop()`, serta bagaimana saya memakainya untuk berpindah halaman?**

   Saya memahami navigasi sebagai tumpukan halaman. `Navigator.push()`
   menambahkan route baru di atas halaman sekarang, sehingga halaman sebelumnya
   masih bisa dituju dengan Back. `Navigator.pushReplacement()` mengganti route
   paling atas, jadi route yang diganti tidak lagi menjadi tujuan Back.
   `Navigator.pop()` melepas route teratas; route itu bisa berupa halaman atau
   dialog.

   Di aplikasi saya sekarang, kartu Tambah Experience dan Tambah Project
   memanggil `openPortfolioDestination()`. Helper ini memakai
   `Navigator.of(context).pushNamedAndRemoveUntil()` dengan predicate
   `(route) => route.isFirst`, sesuai route yang didaftarkan di `main.dart`.
   Jadi contoh konsep `push()` di atas bukan pemanggilan literal dari kartu
   pada versi sekarang: implementasinya menambahkan form tujuan sekaligus
   membuang form lama jika saya sedang berpindah antarform, sambil menjaga
   Home tetap ada di dasar tumpukan.

   Pilihan Home di drawer menutup drawer lalu memanggil
   `Navigator.of(context).popUntil((route) => route.isFirst)`. Home yang sudah
   ada dipakai lagi. Memilih tujuan yang sedang aktif cukup menutup drawer.
   Tombol Tutup pada dialog memakai `Navigator.of(context).pop()` sehingga
   saya kembali ke form dengan isian yang sama. `pushReplacement()` belum
   dipakai dalam alur ini. Sebagai contoh hipotetis, metode itu bisa mengganti
   halaman login setelah autentikasi berhasil; fitur login belum ada di proyek
   ini.

2. **Bagaimana `Scaffold`, `AppBar`, dan `Drawer` menjaga struktur halaman
   tetap konsisten?**

   Saya memakai `Scaffold` sebagai kerangka Home, form Project, dan form
   Experience. `AppBar` menyediakan judul serta tombol navigasi. Properti
   `drawer` pada ketiganya memasang `PortfolioDrawer` yang sama, dengan pilihan
   Home, Tambah Experience, dan Tambah Project. Di Home ikon drawer berada di
   kiri; di form ada Back di kiri dan ikon drawer di kanan. Susunan ini
   membantu saya tetap menyediakan jalan kembali tanpa membuat ulang menu
   pada setiap halaman.

   Salah satu warna yang benar-benar dipakai bersama adalah
   `PortfolioColors.cream`, yaitu `Color(0xFFFFF9F3)`. Warna ini menjadi latar
   Scaffold dan AppBar lewat tema di `main.dart`, serta latar drawer. Panel,
   tombol, dan latar juga memakai widget bersama supaya icy pink, soft yellow,
   lavender, Playfair Display, dan DM Sans terasa konsisten di seluruh alur.

3. **Mengapa saya memilih layout form ini, dan apa peran jarak serta widget
   scrolling ketika ruang layar terbatas?**

   Saya memilih `Column` satu kolom supaya urutan mengisi field mudah diikuti
   di HP. Pada layar lebar, `ConstrainedBox` membatasi panel form sampai 720 px
   agar kolom input tidak terlalu panjang. `Padding` memberi ruang dari tepi
   layar dan panel, sedangkan `SizedBox` memberi jarak antarjudul, field,
   kelompok waktu/status, dan Save. Dengan jarak itu, pesan error tetap punya
   tempat tanpa menempel pada input berikutnya.

   `Column` tidak menyediakan scrolling, jadi saya membungkus isi form dengan
   `SingleChildScrollView` di dalam `SafeArea`. Ketika keyboard mengurangi
   ruang yang tersedia pada Scaffold, bagian bawah form bisa digulir agar Save
   tetap terjangkau. Drag pada area gulir juga bisa menutup keyboard. Drawer
   memakai `ListView`, dan konten ringkasan di dalam `AlertDialog` memakai
   `SingleChildScrollView`. Tombol Tutup ada pada `actions`, di luar area gulir
   konten, sehingga deskripsi panjang tidak menyembunyikan tombol tersebut.
   Perilaku ruang keyboard diuji dengan inset pada widget test; saya masih
   perlu memeriksanya pada perangkat nyata.

4. **Apa fungsi `GlobalKey<FormState>`, `validator`, dan `validate()` saat
   Save, serta mengapa tipe input belum cukup untuk memastikan data valid?**

   `GlobalKey<FormState>` saya pahami sebagai pegangan ke state `Form`.
   Di `ExperienceFormPage`, key dibuat sekali sebagai field state halaman,
   sehingga tidak dibuat ulang setiap `build()`. Setiap `validator`
   mengembalikan pesan error jika input salah, atau `null` jika sudah benar.
   Saat Save ditekan, kode mengambil state lewat key lalu memanggil
   `form.validate()` untuk memeriksa seluruh field.

   Kalau hasilnya `false`, dialog tidak dibuka. Kode membaca `hasError` pada
   `form.fields`, lalu menggulir ke field salah pertama dengan
   `Scrollable.ensureVisible()`. Pencarian error memakai hasil pemeriksaan
   tadi, jadi tidak perlu memanggil `validateGranularly()` setelah `validate()`.
   Setelah percobaan Save, perubahan isian memicu validasi lagi agar error bisa
   diperbarui. Jika semua lolos, kode membuat `ExperienceDraft` dengan teks
   yang sudah di-`trim()`, lalu `showDialog()` menampilkan semua nilai dalam
   `AlertDialog`. Controller tetap menyimpan isian pengguna setelah dialog
   ditutup.

   Contoh input yang ditolak adalah judul berisi spasi saja, karena hasil
   `trim()` kosong. Tanggal `2026-02-30 10:00` juga ditolak karena 30 Februari
   tidak ada; judul di atas 255 karakter dan thumbnail `bukan-url` juga tidak
   lolos. `keyboardType` URL atau tanggal hanya membantu saya mengetik.
   Pengguna masih bisa menempelkan teks yang salah, sehingga keyboard dan tipe
   input tidak menggantikan validator. Pada form Project, API validasinya masih
   `validateGranularly()`; penjelasan pemanggilan literal `validate()` di atas
   merujuk pada Experience. Save keduanya tetap berupa preview lokal dan belum
   menyimpan data ke Django.

### Assignment 9

1. **Mengapa memakai `@JsonSerializable(fieldRename: FieldRename.snake)` dan `@JsonKey(includeToJson: false)`?**

   Saya ingin aturan JSON ada di model `Experience`, supaya form cukup mengubah `ExperienceDraft` yang sudah divalidasi menjadi objek bertipe. Generator mengubah `startedAt` dan `endedAt` ke `started_at` dan `ended_at` sesuai kontrak Django. Kalau saya merakit `Map` di widget dan salah mengirim `startedAt`, tanggal yang saya isi bisa tidak tersimpan sebagai `started_at`. `id`, `starCount`, dan `isStarred` tetap bisa dibaca dari respons. Anotasi `includeToJson: false` membuat ketiganya tidak ikut terkirim saat membuat Experience karena nilainya ditentukan server.

2. **Mengapa membuat Future di `initState()` dan memakai `ApiException`?**

   Saya menyimpan Future dari `getExperiences()` atau `getExperience(id)` di state halaman. `build()` bisa dipanggil lagi, misalnya setelah ukuran layar berubah. Kalau GET dipanggil di sana, satu halaman bisa mengirim banyak request dan kembali ke keadaan loading padahal pengguna tidak meminta refresh. Future baru dibuat saat refresh atau retry, atau ketika input request yang relevan berubah. `ApiException` membuat UI bisa membedakan daftar kosong yang sah, koneksi gagal, entri 404, dan respons rusak. Pada operasi Save, klasifikasi ini juga membedakan 401 yang butuh pemulihan sesi dan 403 yang berarti akun tidak punya izin. `null` saja tidak cukup untuk menentukan tindakan UI.

3. **Apa bedanya `SessionAuthentication` dengan `TokenAuthentication` dan mengapa keduanya dipakai?**

   Pada alur web Django Tutorial 04/07, browser mengirim cookie sesi setelah login, dan request yang mengubah data melalui sesi perlu token CSRF. Pada Tutorial 10, Flutter meminta token DRF lewat endpoint login dan mengirim `Authorization: Token <key>` untuk operasi tulis. Ini lebih cocok untuk klien Flutter yang tidak bergantung pada sesi login browser. Backend tetap mengaktifkan sesi untuk pengguna web. Di endpoint Experience, token diperiksa sebelum sesi agar token yang dicabut mendapat 401 dan form dapat membuka login ulang. Izin tetap diperiksa terpisah. Pengguna biasa dengan token valid mendapat 403 saat mencoba create, sedangkan superuser bisa menyimpan. GET daftar dan detail tetap bisa dikirim tanpa autentikasi.

4. **Apa tugas `build` dan `build_apk`, dan mengapa `*.g.dart` masuk `.gitignore`?**

   Di `.github/workflows/main.yaml`, `build` memanggil Very Good Workflows. Workflow mengambil checkout dan memasang Flutter serta dependency. Saya memakai input `setup` untuk memeriksa lockfile, mengambil dependency terkunci, dan menghasilkan serializer. Setelah itu reusable workflow memeriksa format, menjalankan analyzer, lalu menjalankan tes dan menegakkan cakupan minimum 95% di `lib` setelah file generated dikecualikan. `build_apk` menunggu pemeriksaan itu selesai, memasang toolchain Android, lalu menjalankan generator lagi karena job ini punya checkout sendiri. Job membangun APK release dan mengunggahnya sebagai `app-release-apk`. File `*.g.dart` masuk `.gitignore` supaya perubahan serializer berasal dari model dan generator yang versinya tercatat di lockfile. Dengan begitu, file generated yang basi tidak ikut ter-commit. CI tetap membutuhkan file tersebut karena deklarasi `part` di Dart merujuk ke hasil generator.

## Penggunaan AI

### Penggunaan AI pada Assignment 9

Saya menggunakan ChatGPT untuk penjelasan konsep, menyusun roadmap, menyiapkan prompt, menentukan arah desain, dan meninjau laporan implementasi. Saya meminta bantuan Codex untuk memeriksa kedua repositori, mengimplementasikan autentikasi backend, menghubungkan Flutter ke API, mengerjakan komponen UI, menulis tes, menyiapkan CI, dan menyusun dokumentasi.

Saya membagi prompt menjadi milestone, mulai dari audit dan persiapan branch, lalu kontrak API, list/detail, form terautentikasi, verifikasi integrasi, dan terakhir CI serta README. Saya melakukan commit Git sendiri. Salah satu koreksi yang dapat dilihat pada implementasi adalah urutan autentikasi Experience agar token yang sudah dicabut menghasilkan 401 sambil mempertahankan alur sesi web. Pada pemeriksaan render, judul Experience di layar 320 px dengan teks 200% sempat terpotong di tengah kata. Ukuran heading disesuaikan dan hasilnya diperiksa ulang.

Verifikasi mencakup tes otomatis Flutter dan Django serta alur Flutter melalui HTTP lokal ke database SQLite sementara. Kode dan dokumentasi yang dibantu AI tetap perlu saya pahami dan tinjau. Tes bisa melewatkan kondisi tertentu, dan hasil lokal belum menunjukkan perilaku APK di perangkat fisik atau status deployment PWS.

### Catatan Tutorial 8 dan Tugas 7

Catatan dan hasil pemeriksaan berikut berasal dari tahap Tutorial 8/Tugas 7.
Status build terbaru untuk Tugas 8 dijelaskan pada bagian tersendiri di bawah.

ChatGPT membantu menjelaskan tugas dan konsep Flutter serta menyiapkan prompt
pengerjaan bertahap. Pada Tutorial 8, Codex ikut mengerjakan refactor,
implementasi tampilan, dan pengujian. Pada Tugas 7, Codex memeriksa repositori,
menyiapkan branch, mengedit kode layout responsif dan tampilan kaca sesuai
arahan desain saya, mengaudit hasil terhadap checklist, dan membantu menyusun
refleksi README berdasarkan kode serta dokumentasi Flutter.

Hasilnya diperiksa dengan `flutter analyze --no-pub` tanpa temuan dan
`flutter test --no-pub` dengan tiga tes lulus, termasuk tes pesan setiap aksi.
Preview Chrome diperiksa pada 320 × 640, 1440 × 900, dan skala teks 200% di
layar sempit. Preview juga dipakai untuk mengecek warna kartu, fokus keyboard,
dan ketiga pesan SnackBar.

**Ringkasan prompt untuk Codex**

- Audit baseline Tutorial 8 dan siapkan branch Tugas 7.
- Rapikan layout di layar sempit dan desktop, lalu perhalus tampilan kaca
  pastel serta umpan balik interaksi kartu.
- Cocokkan implementasi dengan checklist Tugas 7, lalu susun jawaban refleksi
  dengan contoh dari kode yang benar-benar dipakai.

### Bantuan AI pada Tutorial 9

Untuk Tutorial 9 saya memakai ChatGPT untuk membantu menyiapkan arahan dan
Codex untuk mengerjakan perubahan langsung pada repositori. Saya menentukan
urutan tahap, arah desain, batas perubahan, serta keputusan untuk melakukan
commit/push sendiri. Codex membantu membaca kode, membuat halaman dan drawer,
menulis input/validator serta dialog, merapikan folder/import, memoles widget
dan tema, menambahkan tes, lalu menyusun dokumentasi berdasarkan kode dan
instruksi resmi yang bisa diakses.

Ringkasan log prompt yang dipakai:

1. Koreksi baseline: hasil Tugas 7 baru memiliki Home; buat navigasi ke halaman
   awal Tambah Experience dan Back.
2. Tambahkan drawer bersama tanpa menumpuk salinan Home atau form.
3. Periksa model Django lokal, lalu buat field dan validasi yang sesuai;
   siapkan data valid di state tanpa mengirim ke server.
4. Tampilkan snapshot valid dalam dialog ringkasan dan pertahankan isian
   setelah dialog ditutup.
5. Kelompokkan halaman, widget, data, dan tema; perbarui import tanpa mengubah
   perilaku.
6. Samakan UI pastel glass, font lokal, aksesibilitas, dan state interaksi;
   periksa dengan analisis serta tes.
7. Periksa build terbaru di Chrome dan sumber resmi Tutorial 9, lalu
   dokumentasikan fitur, cara mencoba, serta batas implementasi yang sebenarnya.

Ini adalah ringkasan arahan dari percakapan pengerjaan, bukan tautan transkrip
chat lengkap yang sudah dipublikasikan. Atribusi Tutorial 8 dan Tugas 7 di atas
tetap dipertahankan.

Ada koreksi yang penting selama prosesnya. Prompt awal sempat menganggap
drawer dan form sudah ada, padahal baseline baru Home; asumsi itu dikoreksi
sebelum fitur dibuat. Pencarian sumber juga sempat menemukan arsip 2025/2026,
lalu sumber diganti ke situs resmi 2026/2027 setelah tautan yang benar diketahui.
Karena itu, sumber dan perilaku aplikasi tetap diperiksa sebelum penjelasan
Tutorial 9 dimasukkan ke README.

Validasi dan navigasi diperiksa dengan tes otomatis, tetapi tes tidak
membuktikan tampilan Chrome atau keyboard HP nyata sudah diperiksa. Pemeriksaan
visual tahap 6 terhenti ketika kontrol komputer dihentikan dengan Escape;
hasil itu tidak ditulis sebagai pemeriksaan visual yang selesai. Percobaan
berikutnya juga terhenti, sehingga pemeriksaan visual build terbaru tetap
dicatat belum selesai. Dokumentasi ini membedakan hasil tes otomatis, perilaku
yang terlihat dari kode, dan hal yang masih perlu dicoba langsung.

### Bantuan AI pada Tugas 8

Untuk Tugas 8, ChatGPT membantu saya memahami instruksi dan menyiapkan prompt
bertahap. Codex membaca kode Flutter serta model Django lokal, mengimplementasikan
dan mengaudit form Project/Experience, memperbaiki navigasi bersama, mencocokkan
detail dengan rubrik, serta menambahkan dan menjalankan tes. Saya meninjau
hasilnya, menentukan arah desain pastel glass, dan memberi arahan tentang
lingkup perubahan serta perilaku yang perlu dipertahankan. Pada tahap dokumentasi
ini, Codex juga membantu mencocokkan README dengan implementasi.

Strateginya saya bagi menjadi pemulihan fitur, audit rubrik, lalu dokumentasi.
Setiap prompt meminta pemeriksaan kode lebih dulu, batas perubahan yang jelas,
dan hasil yang bisa ditinjau. Pada tahap kode, README milik saya diminta tetap
utuh; pada tahap README ini, kode aplikasi diminta tidak diubah. API persistence,
staging, commit, dan push tidak termasuk pekerjaan yang saya minta pada tahap
tersebut.

**Ringkasan prompt Tugas 8 — bukan transkrip verbatim:**

1. Baca kode Flutter, tes, navigasi, tema, dan model Project Django yang nyata.
   Pulihkan Tambah Project di Home/drawer serta form terpisah dengan validasi
   dan dialog preview lokal, sambil menjaga Experience serta desain yang ada.
2. Audit Experience terhadap persyaratan Tugas 8: Save harus memanggil
   `FormState.validate()`, ringkasan memakai `AlertDialog`, error pertama tetap
   terjangkau, dan isian tidak hilang setelah dialog ditutup. Pindahkan kartu
   aksi ke `lib/widgets/`, tambah tes yang relevan, lalu jalankan analisis dan
   seluruh tes.
3. Baca dan pertahankan edit README yang sudah ada. Lengkapi struktur proyek,
   petunjuk clone/setup CMD, progres mingguan, empat refleksi Tugas 8, dan
   pengungkapan AI berdasarkan kode; jangan ubah aplikasi atau menjalankan
   ulang tes hanya untuk dokumentasi.

Ada dua koreksi yang konkret. Alur Tambah Project sempat tergantikan oleh
Experience, sehingga saya meminta Project dipulihkan sebagai tujuan terpisah.
Selain itu, ringkasan Experience awalnya memakai custom `Dialog` dan Save
memakai `validateGranularly()`. Audit kemudian menggantinya dengan
`AlertDialog` serta pemanggilan `validate()` agar sesuai dengan persyaratan
literal, sambil tetap memakai hasil error untuk menjangkau field pertama.
Koreksi ini mengingatkan saya bahwa tampilan dan alur yang tampak berjalan
masih perlu diperiksa terhadap detail instruksi.

Hasil implementasi terakhir adalah analisis tanpa temuan dan 36 tes lulus,
seperti dicatat pada [Pemeriksaan Kode](#pemeriksaan-kode). Tes otomatis tidak
membuktikan pemeriksaan visual browser, keyboard HP nyata, atau pengumpulan
tugas sudah selesai. Ringkasan prompt di atas merangkum arahan pengerjaan;
pemeriksaan manual terbaru dan status pengumpulan tetap perlu saya verifikasi
sendiri.

## Referensi Flutter

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)
