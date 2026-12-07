# Posyandu Digital — Catatan Kunjungan Posyandu & Lansia (SDG 3)

Aplikasi Flutter Android *offline-first* untuk kader kesehatan kelurahan. Kader mencatat
pemeriksaan dasar ibu hamil/balita/lansia saat kunjungan rumah tanpa sinyal (SQLite), lalu
data diunggah ke Supabase saat kembali online.

## Fitur (sesuai soal Opsi 4)
| Ketentuan | Implementasi |
|---|---|
| Native Splash & Auth | `flutter_native_splash` (logo + warna teal, Android 12 & mode gelap) → `SplashPage` "Layanan Kesehatan Kota" → login/daftar kader (`auth_page.dart`). Isolasi data: `ValueKey(session.user.id)` di `main.dart` + RLS di `schema.sql`. |
| Menu & BottomNav | `NavigationBar` 3 tab (Dasbor, Kunjungan, Profil) dengan `IndexedStack`. Dasbor: **kunjungan hari ini**, **catatan tertunda**, rincian per kategori, tombol cepat **Catat Kunjungan Baru**. |
| CRUD Offline & Snackbar | Form **AlertDialog** (`kunjungan_form_dialog.dart`): inisial warga (judul), hasil pemeriksaan/tensi (isi), kategori, tanggal. Pencarian inisial/catatan + filter kategori. Snackbar simpan/edit/hapus + **UNDO**. |
| Profil & Mode Gelap | Info akun kader, statistik lokal SQLite, tombol sinkronisasi manual, switch Mode Gelap (tersimpan `SharedPreferencesAsync`), logout. |

## Struktur `lib/`
```
main.dart                         startup, tema, Supabase, StreamBuilder sesi + ValueKey
data/kunjungan_model.dart         model + konversi SQLite/Supabase
data/kunjungan_repository.dart    SQLite (dirty, revision, soft delete) + sync upload-then-download
pages/splash_page.dart            splash lanjutan
pages/auth_page.dart              login & daftar kader
pages/main_shell.dart             BottomNav, state terpusat, CRUD, auto-sync (connectivity_plus)
pages/dashboard_page.dart         dasbor
pages/kunjungan_page.dart         daftar + pencarian + filter
pages/profile_page.dart           profil, statistik, sync, tema
widgets/kunjungan_form_dialog.dart  AlertDialog form
widgets/kunjungan_tile.dart       kartu catatan
utils/snackbar_helper.dart        snackbar terpusat
```

## Cara Menjalankan
1. **Supabase**: aktifkan Auth Email, lalu jalankan isi `schema.sql` di SQL Editor.
2. Salin `supabase.json.example` menjadi `supabase.json`, isi `SUPABASE_URL` dan publishable key.
3. Jalankan:
   ```
   flutter pub get
   flutter run --dart-define-from-file=supabase.json
   ```
   (Di VS Code cukup tekan F5 — `.vscode/launch.json` sudah menyertakan argumennya.)
   **Chrome:**
   ```
   flutter run -d chrome --dart-define-from-file=supabase.json
   ```
   SQLite di web memakai `web/sqlite3.wasm` + `web/sqflite_sw.js` (sudah disertakan);
   data lokal tersimpan di IndexedDB browser. Uji offline: DevTools (F12) → Network → *Offline*.
4. Jika logo splash diganti, generate ulang: `dart run flutter_native_splash:create`.

## Build APK
```
flutter build apk --debug --dart-define-from-file=supabase.json
flutter build apk --release --dart-define-from-file=supabase.json
```
Output: `build/app/outputs/flutter-apk/`.

## Skenario Uji Singkat
1. Splash → login Kader A → Dasbor.
2. Mode pesawat → catat kunjungan → muncul di daftar, Snackbar, "Catatan Tertunda" bertambah.
3. Hapus → tekan UNDO → catatan kembali.
4. Matikan mode pesawat → auto-sync / tombol Sinkronkan → tertunda jadi 0.
5. Logout → login Kader B → data Kader A tidak terlihat (RLS + ValueKey).
6. Mode Gelap di Profil → tutup & buka aplikasi → tema tetap.
