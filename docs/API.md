# API Documentation — Infinite Contact Directory

Base URL contoh:
- Localhost (host machine): `http://localhost:5000/api`
- Android Emulator: `http://10.0.2.2:5000/api`
- Perangkat fisik Android (Wi-Fi LAN): `http://<IP_KOMPUTER>:5000/api`
- Produksi: `https://api.domain-anda.com/api`

Semua response mengikuti format JSON konsisten:

```json
{
  "success": true,
  "message": "Pesan deskriptif",
  "data": {},
  "meta": {}
}
```

Error response:

```json
{
  "success": false,
  "message": "Penjelasan error",
  "errors": [
    { "field": "email", "message": "Format email tidak valid" }
  ]
}
```

---

## Health Check

### `GET /health`
Memeriksa status API server (tidak memerlukan autentikasi).

---

## Authentication Endpoints

Rate limit aktif pada `/register`, `/login`, dan `/refresh`.

### `POST /api/auth/register`
Mendaftarkan pengguna baru.

**Body:**
```json
{
  "name": "Andri Irvansyah",
  "email": "andri@example.com",
  "password": "Password123"
}
```
Aturan validasi:
- `name`: 2–80 karakter.
- `email`: format email valid dan unik.
- `password`: minimal 8 karakter, mengandung minimal 1 huruf dan 1 angka.

**Response `201 Created`:**
```json
{
  "success": true,
  "message": "Registrasi berhasil",
  "data": {
    "user": { "id": "...", "name": "...", "email": "...", "createdAt": "...", "updatedAt": "..." },
    "accessToken": "<jwt>",
    "refreshToken": "<jwt>"
  }
}
```

### `POST /api/auth/login`
Login pengguna yang sudah terdaftar.

**Body:**
```json
{
  "email": "andri@example.com",
  "password": "Password123"
}
```
**Response `200 OK`:** sama seperti `/register`.

### `POST /api/auth/refresh`
Memperbarui access token menggunakan refresh token (dengan **refresh token rotation** dan deteksi reuse).

**Body:**
```json
{
  "refreshToken": "<refresh-jwt>"
}
```
**Response `200 OK`:** mengembalikan `user`, `accessToken` baru, dan `refreshToken` baru. Refresh token lama otomatis tidak berlaku.

### `POST /api/auth/logout`
Memerlukan header `Authorization: Bearer <accessToken>`.

**Body (opsional):**
```json
{
  "refreshToken": "<refresh-jwt>"
}
```
Jika `refreshToken` dikirim, hanya sesi tersebut yang dicabut. Jika dikosongkan, seluruh sesi refresh token pengguna dicabut.

### `GET /api/auth/me`
Memerlukan header `Authorization: Bearer <accessToken>`.

Mengembalikan profil pengguna saat ini dan jumlah total kontak (`data.stats.totalContacts`).

---

## Contact Endpoints

Semua endpoint `/api/contacts*` **wajib** menyertakan header `Authorization: Bearer <accessToken>`. Data setiap pengguna terisolasi secara ketat berdasarkan `userId`.

### `GET /api/contacts?page=1&limit=50`
Mengambil daftar kontak milik pengguna dengan pagination deterministik (`createdAt DESC, _id DESC`) untuk mencegah duplikasi.

- `page`: default `1`, minimal `1`.
- `limit`: default `50`, rentang `1–100`.

**Response `200 OK`:**
```json
{
  "success": true,
  "message": "Daftar kontak berhasil diambil",
  "data": [ { "id": "...", "userId": "...", "fullName": "...", "...": "..." } ],
  "meta": {
    "page": 1,
    "limit": 50,
    "total": 125,
    "totalPages": 3,
    "hasNextPage": true,
    "hasPrevPage": false
  }
}
```

### `GET /api/contacts/search?q=keyword&page=1&limit=50`
Mencari kontak berdasarkan `fullName`, `phoneNumber`, `whatsappNumber`, atau `email`. Karakter regex khusus di-escape secara aman.

### `GET /api/contacts/:id`
Mengambil detail satu kontak milik pengguna berdasarkan MongoDB ObjectId.

### `POST /api/contacts`
Menambahkan kontak baru. Mendukung:
- `application/json`
- `multipart/form-data` (untuk menyertakan file foto pada field `photo`, maks 5 MB, JPG/PNG/WebP).

Field:
- `fullName` *(wajib)*
- `phoneNumber`
- `whatsappNumber`
- `instagram`
- `facebook`
- `tiktok`
- `telegram`
- `email`
- `photoUrl` (jika URL eksternal/relatif sudah tersedia)
- `address`
- `notes`

**Response `201 Created`:** mengembalikan objek kontak yang baru dibuat.

### `PUT /api/contacts/:id`
Memperbarui kontak milik pengguna. Mendukung `application/json` dan `multipart/form-data` (field `photo`). Kirim `removePhoto: true` untuk menghapus foto profil yang tersimpan.

### `POST /api/contacts/:id/photo`
Endpoint khusus untuk mengunggah/mengganti foto profil kontak (`multipart/form-data`, field `photo`).

### `DELETE /api/contacts/:id`
Menghapus kontak milik pengguna (serta menghapus file foto lokal dari disk jika ada).
