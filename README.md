# Baggit. — GPS Luggage Tracker

**Baggit** adalah aplikasi pelacak koper dan barang bawaan berbasis **Flutter (Material 3 Expressive)** yang terintegrasi dengan **Firebase Realtime Database** untuk pembacaan posisi GPS real-time, **Backend Node.js/Express** untuk autentikasi serta backup cloud, dan **OpenStreetMap** untuk visualisasi peta interaktif.

> **Status Platform:** Proyek ini telah dikonfigurasi dan diuji untuk **Android**. Konfigurasi dasar untuk **iOS** (`Info.plist`) sudah tersedia, namun **belum diuji di perangkat/simulator iOS**.

---

## Fitur Utama

* **Pelacakan Real-Time (Firebase RTDB):** Memantau koordinat GPS, jumlah satelit, status *online/offline*, dan waktu pembaruan terakhir dari modul pelacak.
* **Peta Interaktif & Rute:** Menampilkan posisi pengguna dan beberapa koper sekaligus menggunakan OpenStreetMap (`flutter_map`) dengan dukungan mode gelap, serta pintasan navigasi ke Google Maps/Apple Maps.
* **Safe Zone (Geofence):** Mendukung dua mode perlindungan:
  * **Ikuti Pengguna (`followUser`):** Alarm berbunyi jika koper menjauh dari lokasi HP melebihi radius aman (5–50 m).
  * **Hanya Koper (`fixedBag`):** Mengunci posisi awal koper; alarm berbunyi jika koper berpindah keluar dari titik tersebut.
* **Pencarian Presisi (Precision Finding):** Kompas arah real-time berbasis sensor *accelerometer* dan *magnetometer* untuk menuntun Anda langsung ke lokasi koper dengan umpan balik haptik saat jarak ≤ 5 meter.
* **Peringatan Kritis (Alarm Sistem):** Notifikasi darurat prioritas tinggi, getaran, dan alarm sistem penuh saat koper melanggar batas geofence (dengan implementasi native `MethodChannel` di Android).
* **Riwayat Perjalanan & Catat Titik Manual:** Menyimpan jejak lokasi otomatis berdasarkan interval (5 detik – 5 menit) dengan filter tanggal (Semua, Hari Ini, 7 Hari, 30 Hari), *reverse geocoding* nama lokasi, serta fitur pencatatan titik manual.
* **Autentikasi & Cloud Backup:** Mendukung registrasi, login, edit profil beserta foto, mode offline/tamu, serta backup & restore data koper/preferensi ke server backend.
* **Material 3 Expressive UI:** Mendukung tema terang/gelap, skema warna dinamis/expressive, dan komponen custom berbasis *shape morphing*.

---

## Arsitektur & Struktur File

### Aplikasi Flutter
* `lib/main.dart` — Entry point aplikasi, `BaggitApp`, dan `SplashScreenHandler`.
* `lib/theme/baggit_theme.dart` — Token desain Material 3 Expressive (`BaggitMotion`, `BaggitShapes`, `BaggitStatusColors`).
* `lib/widgets/expressive_widgets.dart` — Komponen UI reusable (`BaggitShapeBadge`, `BaggitExpressiveLoader`, `BaggitStatusChip`, `BaggitGroupedCard`, `BaggitPrimaryButton`).
* `lib/config_services.dart` — Layanan `FirebaseGpsService`, `ReverseGeocodingService` (Nominatim dengan cache), `SystemAlarmService`, `AuthManager`, `UserLocationManager`, dan `ThemeManager`.
* `lib/models_managers.dart` — Model data (`LuggageModel`, `TripHistoryEntry`, `GeofenceMode`) dan `LuggageManager`.
* `lib/auth_onboarding_screens.dart` — Layar Login, Register, Onboarding, Profil Koper, dialog server, dan *color picker*.
* `lib/tracking_screens.dart` — Layar Daftar Koper, Detail Koper, Pengaturan Geofence, Pencarian Presisi, Riwayat Perjalanan, dan Peringatan Kritis.
* `lib/settings_screen.dart` — Layar Setelan (profil, tema, server backend, backup cloud, info tim, logout).
* `test/widget_test.dart` — Unit/widget test untuk layar utama dan peringatan kritis.

### Native Platform
* `android/app/src/main/AndroidManifest.xml` — Izin lokasi, notifikasi, wake lock, full-screen intent, dan foreground service.
* `android/app/src/main/kotlin/.../MainActivity.kt` — Implementasi native `MethodChannel` (`com.example.baggit/system_alarm`) untuk alarm sistem, getaran, dan saluran notifikasi darurat.
* `android/app/src/main/res/xml/network_security_config.xml` — Pembatasan trafik HTTP cleartext (hanya diizinkan untuk `localhost`, `127.0.0.1`, dan `10.0.2.2`).
* `ios/Runner/Info.plist` — Deskripsi izin kamera, galeri, lokasi, dan sensor gerak/kompas (*belum diuji di iOS*).

### Backend API (Node.js / Express)
* `src/server.js` — Server REST API Express dengan `helmet`, `cors`, `express-rate-limit`, autentikasi JWT, dan hash password `bcryptjs`.
* `src/db.js` — Penyimpanan berbasis file JSON (`data/baggit_db.json`) dengan penulisan atomik dan mekanisme *locking* (`withDbLock`).
* `Dockerfile` & `.env.example` — Konfigurasi kontainer Docker (`node:20-alpine`) dan template variabel lingkungan.

---

## Prasyarat

* **Flutter SDK** dengan Dart SDK `^3.13.4`
* **Node.js** v20+ (atau **Docker**) untuk menjalankan server backend
* **Firebase Realtime Database** dengan struktur node `/devices/{GPS_CODE}`:
  ```json
  {
    "devices": {
      "GPS-0001": {
        "gps_code": "GPS-0001",
        "latitude": -7.7956,
        "longitude": 110.3695,
        "satellites": 8,
        "updated_at": 1735050000
      }
    }
  }
  ```

---

## Cara Menjalankan Backend

1. Salin file konfigurasi lingkungan:
   ```bash
   cp .env.example .env
   ```
2. Sesuaikan nilai `JWT_SECRET`, `PORT`, `HOST`, dan `ALLOWED_ORIGINS` di dalam `.env`.
3. Install dependensi dan jalankan server:
   ```bash
   npm install
   npm start
   ```
   Atau gunakan mode pengembangan:
   ```bash
   npm run dev
   ```

### Menjalankan dengan Docker
```bash
docker build -t baggit-backend .
docker run -d -p 8080:8080 --env-file .env -v $(pwd)/data:/app/data baggit-backend
```

### Daftar Endpoint API
| Method | Endpoint | Autentikasi | Keterangan |
| :--- | :--- | :---: | :--- |
| `GET` | `/api/health` | Tidak | Cek status server |
| `POST` | `/api/auth/register` | Tidak | Registrasi akun baru |
| `POST` | `/api/auth/login` | Tidak | Login & mendapatkan JWT |
| `GET` | `/api/auth/me` | Bearer JWT | Ambil profil pengguna aktif |
| `PUT` | `/api/auth/profile` | Bearer JWT | Perbarui nama & foto profil |
| `GET` | `/api/backup` | Bearer JWT | Ambil data backup cloud |
| `POST` / `PUT` | `/api/backup` | Bearer JWT | Simpan data backup cloud |

---

## Cara Menjalankan Aplikasi Flutter

1. Unduh semua paket:
   ```bash
   flutter pub get
   ```
2. Jalankan aplikasi dengan konfigurasi `--dart-define`:
   ```bash
   flutter run \
     --dart-define=FIREBASE_DATABASE_URL=https://nama-proyek-default-rtdb.asia-southeast1.firebasedatabase.app \
     --dart-define=FIREBASE_PROJECT_ID=nama-proyek \
     --dart-define=DEFAULT_GPS_CODE=GPS-0001 \
     --dart-define=BACKEND_SERVER_URL=http://10.0.2.2:8080
   ```
   > Gunakan `http://10.0.2.2:8080` untuk Android Emulator, atau ganti dengan IP lokal/domain VPS server Anda jika menguji di perangkat fisik.
   > Jika Firebase Rules memerlukan token, tambahkan `--dart-define=FIREBASE_AUTH_TOKEN=token_anda`.

3. Build APK Android:
   ```bash
   flutter build apk --release \
     --dart-define=FIREBASE_DATABASE_URL=https://nama-proyek-default-rtdb.asia-southeast1.firebasedatabase.app \
     --dart-define=FIREBASE_PROJECT_ID=nama-proyek \
     --dart-define=BACKEND_SERVER_URL=https://api.domain-anda.com
   ```

4. Menjalankan pengujian widget:
   ```bash
   flutter test
   ```

---

## Catatan Pengujian & iOS

* **Belum diuji di iOS:** Seluruh alur aplikasi—termasuk izin lokasi latar belakang, kompas sensor gerak, pemutaran alarm sistem (saat ini hanya menggunakan implementasi native `MainActivity.kt` di Android dengan *fallback* `SystemSound` dan getaran), serta pembukaan tautan peta eksternal—**belum diuji di perangkat atau simulator iOS**.
* Saat menjalankan di iOS, pastikan Anda telah menyesuaikan konfigurasi *signing* Xcode, `Podfile`, dan menguji perilaku alarm serta *background location* secara langsung di perangkat fisik.

---

## Tim Pengembang (Kelompok 1)

**Informatika**
* Randi Dwi Pradiyanto (`5230411218`)
* Gregorius Andika Panggalo (`5240411147`)
* Muhammad Nabil S. Adji (`5240411150`)
* Novandra Azeta Wijaya (`5240411152`)
* Ahmad Atsnal Lathief (`5240411173`)

**Teknik Komputer**
* Devon Alviantoro (`5251011005`)
* Muhammad Misyal Alauzai (`5251011016`)
* Putra Surya Ramadhan (`5251011025`)
* Razel Jibriel (`5251011026`)