# Infinite Contact Directory

Aplikasi direktori kontak visual berbasis **grid kotak-kotak** dengan susunan **5 kolom per baris** yang mendukung **horizontal & vertical scrolling**, pagination/lazy loading tanpa duplikasi, autentikasi JWT + refresh token rotation, unggah foto profil, pencarian debounced, serta aksi cepat telepon dan media sosial (WhatsApp, Instagram, Facebook, TikTok, Telegram, Email).

Project ini menggunakan arsitektur monorepo yang memisahkan **frontend Flutter (Android)** dan **backend Node.js + Express.js + MongoDB**.

---

## Arsitektur Sistem

```text
[Flutter Android App]
  Riverpod + GoRouter + Dio (Auto Refresh Interceptor) + Flutter Secure Storage
         │
         │ REST API (JSON / multipart/form-data + Bearer JWT)
         ▼
[Node.js + Express.js Backend]
  Helmet + CORS + Rate Limit + Validator + JWT Auth Middleware + Multer
         │
         │ Mongoose ODM
         ▼
[MongoDB Database]
  Collections: users, contacts (indexed by userId, createdAt, fullName, phoneNumber)
```

---

## Teknologi yang Digunakan

### Frontend (Android / Flutter)
- Flutter & Dart (Material Design 3 / `material_ui`)
- **Riverpod** (`flutter_riverpod`) — state management
- **Dio** (`dio`) — HTTP client + single-flight refresh token rotation interceptor
- **Flutter Secure Storage** (`flutter_secure_storage`) — penyimpanan aman token
- **GoRouter** (`go_router`) — routing dengan proteksi status autentikasi
- **url_launcher** — deep link dialer, WhatsApp, Instagram, Facebook, TikTok, Telegram, Email
- **image_picker** — unggah foto dari galeri / kamera
- **cached_network_image** — caching gambar profil pada grid

### Backend
- Node.js & Express.js
- MongoDB & Mongoose
- JWT (`jsonwebtoken`) — access token (15m) + refresh token rotation (7d) dengan reuse detection
- `bcryptjs` — password hashing
- `express-validator` — validasi & sanitasi input
- `helmet`, `cors`, `express-rate-limit`, `morgan`
- `multer` (2.x) — unggah foto profil (JPG/PNG/WebP, maks 5 MB)
- Jest & Supertest + `mongodb-memory-server` — integration testing

---

## Struktur Folder

```text
contact-directory/
├── frontend/
│   ├── lib/
│   │   ├── core/
│   │   │   ├── config/          # AppConfig (API_BASE_URL via --dart-define)
│   │   │   ├── network/         # Dio ApiClient + refresh interceptor + ApiException
│   │   │   ├── router/          # GoRouter + auth redirect guard
│   │   │   ├── storage/         # FlutterSecureStorage wrapper
│   │   │   ├── theme/           # Material 3 light & dark theme
│   │   │   └── utils/           # ContactLauncher, Validators, AvatarColors, Debouncer
│   │   ├── features/
│   │   │   ├── auth/            # Splash, Login, Register, AuthController, AuthRepository
│   │   │   ├── contacts/        # Dashboard, Grid, Detail, Add, Edit, Search, Widgets
│   │   │   └── profile/         # Profile & Settings screen
│   │   ├── app.dart
│   │   └── main.dart
│   ├── test/                    # Unit & widget tests
│   └── android/                 # AndroidManifest + network_security_config
├── backend/
│   ├── src/
│   │   ├── config/              # env.js & database.js
│   │   ├── controllers/         # authController.js & contactController.js
│   │   ├── middleware/          # auth, validate, rateLimiter, upload, errorHandler
│   │   ├── models/              # User.js & Contact.js
│   │   ├── routes/              # authRoutes.js, contactRoutes.js, index.js
│   │   ├── services/            # tokenService.js & contactService.js
│   │   ├── utils/               # ApiError, asyncHandler, apiResponse
│   │   ├── validators/          # authValidators.js & contactValidators.js
│   │   ├── app.js
│   │   └── server.js
│   ├── tests/                   # Jest + Supertest integration tests
│   ├── uploads/                 # Penyimpanan foto lokal (diabaikan git)
│   ├── .env.example
│   ├── Dockerfile
│   └── package.json
├── docs/
│   └── API.md                   # Dokumentasi lengkap REST API
├── docker-compose.yml           # MongoDB 7 + Backend lokal
└── README.md
```

---

## Prasyarat

- **Node.js** `>= 18` dan `npm`
- **MongoDB** (lokal, Docker, atau MongoDB Atlas)
- **Flutter SDK** (`>= 3.47` / teruji di Flutter `3.50.0` & Dart `3.14.0`)
- **Android SDK** & Java `17`/`21` untuk build APK

---

## Instalasi & Menjalankan Backend

### 1. Install dependencies
```bash
cd backend
npm install
```

### 2. Konfigurasi environment variables
Salin `.env.example` menjadi `.env`:
```bash
cp .env.example .env
```

Generate dua secret JWT acak yang **berbeda** (minimal 32 karakter):
```bash
node -e "console.log(require('crypto').randomBytes(48).toString('hex'))"
```

Isi `backend/.env`:
```env
NODE_ENV=development
PORT=5000
MONGODB_URI=mongodb://127.0.0.1:27017/infinite_contact_directory
JWT_ACCESS_SECRET=<secret_acak_pertama>
JWT_REFRESH_SECRET=<secret_acak_kedua>
JWT_ACCESS_EXPIRES_IN=15m
JWT_REFRESH_EXPIRES_IN=7d
CORS_ORIGINS=http://localhost:3000,http://10.0.2.2:5000
```

> **Jangan pernah** meng-commit file `.env` atau memasukkan `MONGODB_URI` / `JWT_*_SECRET` ke dalam source code Flutter.

### 3. Konfigurasi MongoDB
Pilih salah satu:
- **MongoDB Lokal:** pastikan service `mongod` aktif di port `27017`.
- **Docker Compose:** jalankan `docker compose up -d` dari root repository untuk menyalakan MongoDB 7 dan backend sekaligus.
- **MongoDB Atlas:** buat cluster gratis di Atlas, lalu tempel connection string `mongodb+srv://...` ke `MONGODB_URI` di `backend/.env`.

### 4. Jalankan backend
```bash
# Development (auto-reload)
npm run dev

# Production
npm start
```
Periksa health check di: `http://localhost:5000/health`.

### 5. Jalankan test backend
```bash
npm test
```
Test mencakup register, password hashing bcrypt, login/wrong password, JWT verification, refresh token rotation + reuse detection, logout, CRUD kontak + upload foto + cleanup file, isolasi data antar user, pagination 125 kontak tanpa duplikasi, dan pencarian dengan escaping regex.

---

## Menjalankan Frontend Flutter

### 1. Install dependencies
```bash
cd frontend
flutter pub get
```

### 2. Konfigurasi Base URL API Android (PENTING!)
Jangan menggunakan `localhost` pada Android emulator atau HP fisik karena `localhost` merujuk ke perangkat Android itu sendiri, bukan komputer server Anda.

| Lingkungan | Nilai `API_BASE_URL` |
|---|---|
| Emulator Android Studio | `http://10.0.2.2:5000/api` *(default)* |
| Emulator Genymotion | `http://10.0.3.2:5000/api` |
| Perangkat Fisik Android (Wi-Fi LAN) | `http://<IP_LAN_KOMPUTER>:5000/api` |
| Produksi (VPS / Cloud) | `https://api.domain-anda.com/api` |

> Untuk **perangkat fisik dengan HTTP LAN lokal**, tambahkan IP komputer Anda ke `frontend/android/app/src/main/res/xml/network_security_config.xml` (atau gunakan HTTPS/tunnel seperti ngrok/Cloudflare Tunnel). Build produksi disarankan selalu memakai **HTTPS**.

### 3. Jalankan aplikasi
```bash
# Emulator Android Studio
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5000/api

# Perangkat fisik Android (ganti dengan IP komputer Anda)
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:5000/api
```

### 4. Jalankan analisis & test Flutter
```bash
flutter analyze
flutter test
```

---

## Build APK Android

### APK Debug
```bash
cd frontend
flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:5000/api
```
Output: `frontend/build/app/outputs/flutter-apk/app-debug.apk`.

### APK Demo Offline
```bash
cd frontend
flutter build apk --debug --dart-define=DEMO_MODE=true
```
Masuk menggunakan `demo@example.com` / `Demo1234`. Mode ini menyediakan 15 kontak contoh dan operasi kontak/pencarian lokal tanpa backend atau internet. Kontak dan perubahan demo hanya tersimpan selama aplikasi aktif; data akan kembali ke contoh awal setelah aplikasi dimulai ulang.

### APK Release
```bash
cd frontend
flutter build apk --release --dart-define=API_BASE_URL=https://api.domain-anda.com/api
```
Output: `frontend/build/app/outputs/flutter-apk/app-release.apk`.

> **Catatan Signing Release:** saat ini `buildTypes.release` masih memakai debug signing key agar bisa langsung diuji build-nya. Sebelum publikasi ke Google Play, konfigurasikan keystore release Anda sendiri melalui `android/key.properties` (sudah masuk `.gitignore`).

---

## Dokumentasi API

Dokumentasi lengkap semua endpoint autentikasi dan kontak tersedia di [docs/API.md](docs/API.md).

Ringkasan endpoint utama:
- `POST /api/auth/register`
- `POST /api/auth/login`
- `POST /api/auth/refresh`
- `POST /api/auth/logout`
- `GET /api/auth/me`
- `GET /api/contacts?page=1&limit=50`
- `GET /api/contacts/search?q=`
- `GET /api/contacts/:id`
- `POST /api/contacts` *(JSON / multipart `photo`)*
- `PUT /api/contacts/:id` *(JSON / multipart `photo`)*
- `POST /api/contacts/:id/photo` *(multipart `photo`)*
- `DELETE /api/contacts/:id`

---

## Troubleshooting

1. **Android tidak bisa terhubung ke backend (`connectionError`):**
   - Pastikan backend berjalan di `0.0.0.0:5000` (sudah dikonfigurasi di `src/server.js`).
   - Pastikan menggunakan `10.0.2.2` untuk emulator Android Studio, bukan `localhost`.
   - Jika memakai HP fisik, pastikan HP dan komputer satu jaringan Wi-Fi serta firewall mengizinkan port `5000`.
2. **Cleartext HTTP ditolak Android:**
   - Secara default produksi hanya mengizinkan HTTPS. Tambahkan domain/IP dev di `android/app/src/main/res/xml/network_security_config.xml` atau gunakan HTTPS.
3. **Backend gagal start (`Missing required environment variables`):**
   - Pastikan `backend/.env` sudah dibuat dari `.env.example` dan `JWT_ACCESS_SECRET` / `JWT_REFRESH_SECRET` sudah diisi.
4. **MongoDB gagal terhubung:**
   - Periksa status `mongod` lokal (`sudo systemctl status mongod`) atau pastikan IP Anda sudah di-whitelist pada MongoDB Atlas.
5. **Tombol WhatsApp / IG / TikTok / Telegram tidak terbuka:**
   - Pastikan aplikasi terkait terpasang di HP Android (atau browser tersedia untuk fallback URL `https://`). Konfigurasi `<queries>` di `AndroidManifest.xml` sudah disiapkan.
