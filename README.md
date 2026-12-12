# Meet8 - Firebase Auth & Cloud Messaging (FCM)

Aplikasi Flutter dengan autentikasi Firebase, penyimpanan FCM Token ke Cloud Firestore, manajemen subscription topic, serta web pengirim notifikasi FCM HTTP v1 berbasis PHP.

* **Nama:** Muhamad Rayhan
* **NIM:** 1124160206
* **Mata Kuliah:** Aplikasi Mobile
* **Repository:** `rayhan-18/Meet8`
* **Branch:** `backend`

---

## Fitur Utama

1. **Autentikasi Firebase**: Login dan registrasi akun menggunakan Email & Password.
2. **Tugas 1 — Detail Notifikasi Dinamis**: Halaman `Detail Notifikasi` otomatis menampilkan ikon keranjang belanja (`Icons.shopping_cart`) berwarna hijau jika payload data berisi `kategori=promo`.
3. **Tugas 2 — Manajemen Topic (`kelas`)**: Tombol **Subscribe** dan **Unsubscribe** di halaman utama untuk mengatur penerimaan broadcast notifikasi topic `kelas`.
4. **Tugas 3 — Notifikasi Gambar Banner**: Mendukung pengiriman dan tampilan gambar banner pada panel notifikasi Android saat aplikasi berjalan di *background*.
5. **Tugas 4 — Sinkronisasi Token ke Firestore**: Menyimpan `uid`, `email`, `fcm_token`, dan `updated_at` secara otomatis ke koleksi `users/{uid}` di Cloud Firestore setelah user login maupun saat token diperbarui.
6. **Backend Sender PHP**: Antarmuka web lokal (`backend/index.php`) untuk mengirim notifikasi FCM HTTP v1 menggunakan autentikasi JWT Service Account.

---

## Struktur Folder Tambahan

```text
meet8/
├── backend/
│   ├── .htaccess               # Memblokir akses publik ke file .json
│   ├── index.php               # Web pengirim notifikasi FCM (HTTP v1)
│   └── service-account.json    # Kunci Firebase Admin SDK (di-ignore di Git)
├── docs/
│   └── screenshots/            # Folder penyimpanan bukti screenshot pengujian
└── lib/
    ├── fcm_token_card.dart
    ├── firebase_options.dart
    ├── main.dart
    ├── notification_detail_screen.dart
    └── notification_service.dart
```

---

## Cara Menjalankan Aplikasi Flutter

1. Install seluruh dependency:
   ```bash
   flutter pub get
   ```
2. Jalankan aplikasi di perangkat Android atau emulator:
   ```bash
   flutter run
   ```

---

## Cara Menjalankan Backend PHP

1. Unduh file kunci private dari **Firebase Console → Project settings → Service accounts → Generate new private key**.
2. Simpan file tersebut ke dalam folder `backend/` dengan nama `service-account.json`.
3. Jalankan server lokal PHP dari folder root proyek:
   ```bash
   php -S localhost:8000 -t backend
   ```
4. Buka `http://localhost:8000` di browser.

---

## Tahapan Pengerjaan (Branch `backend`)

1. **Inisialisasi Branch & Proteksi Kunci Rahasia**
   * Membuat branch baru `backend` dari `main`.
   * Menambahkan folder `backend/`, file `backend/.htaccess`, dan mendaftarkan `backend/service-account.json` ke `.gitignore`.
2. **Implementasi Backend PHP (`backend/index.php`)**
   * Membangun web pengirim notifikasi FCM HTTP v1 menggunakan PHP cURL dan penandatanganan JWT (`RS256`).
3. **Tugas 1 (`lib/notification_detail_screen.dart`)**
   * Menambahkan kondisi `data['kategori'] == 'promo'` untuk mengubah ikon halaman detail menjadi `Icons.shopping_cart` berwarna hijau.
4. **Tugas 2 (`lib/notification_service.dart` & `lib/main.dart`)**
   * Menambahkan method `subscribeKelas()` dan `unsubscribeKelas()` beserta tombol kontrol status di halaman utama.
5. **Tugas 3 & Tugas 4 (`cloud_firestore`, `lib/notification_service.dart`, & `lib/main.dart`)**
   * Menambahkan method `simpanTokenFirestore()` untuk menyimpan token ke dokumen `users/{uid}` setelah login dan menguji tampilan gambar banner pada mode *background*.

---

## Hasil Pengujian (Tugas 1 – 4 & Backend PHP)

| No | Skenario Uji | Input / Aksi | Hasil Pengujian | Status |
| :--- | :--- | :--- | :--- | :--- |
| 1 | **Backend PHP Sender** | Menjalankan `php -S localhost:8000 -t backend` dan mengirim payload notifikasi ke FCM | Web form berjalan normal, token OAuth2 berhasil dibuat, dan FCM mengembalikan `Status: 200` | Berhasil |
| 2 | **Tugas 1 — Ikon Kategori Promo** | Mengirim notifikasi dengan data tambahan `kategori=promo` lalu mengetuk notifikasi | Halaman `Detail Notifikasi` menampilkan ikon keranjang belanja (`Icons.shopping_cart`) berwarna hijau | Berhasil |
| 3 | **Tugas 2 — Subscribe & Unsubscribe Topic** | Menekan tombol **Unsubscribe** lalu kirim ke topic `kelas`, kemudian tekan **Subscribe** dan kirim ulang | Saat status `Nonaktif` notifikasi tidak masuk ke device; saat status `Aktif` notifikasi kembali masuk | Berhasil |
| 4 | **Tugas 3 — Gambar Banner Background** | Aplikasi diposisikan di *background*, lalu kirim notifikasi dengan mengisi kolom **URL Gambar** | Gambar banner tampil di panel notifikasi Android saat kartu notifikasi di-expand | Berhasil |
| 5 | **Tugas 4 — Simpan Token ke Firestore** | Login ke aplikasi menggunakan akun terdaftar (`mr0031689@gmail.com`) | Dokumen `users/{uid}` otomatis terbentuk di Cloud Firestore berisi `email`, `uid`, `fcm_token`, dan `updated_at` | Berhasil |

---

## Dokumentasi Screenshot Uji Coba

### 1. Web FCM Sender (PHP) — `localhost:8000`
Pengiriman notifikasi berbasis FCM HTTP v1 menggunakan form PHP lokal menghasilkan response `Status: 200`.

![Web FCM Sender PHP](docs/screenshots/image1.png)

### 2. Tugas 1 — Detail Notifikasi Kategori `promo`
Saat payload data memiliki `kategori=promo`, ikon pada halaman detail otomatis berubah menjadi keranjang belanja hijau.

![Detail Notifikasi Promo](docs/screenshots/image2.png)

### 3. Tugas 2 — Kontrol Subscribe & Unsubscribe Topic `kelas`
Pengaturan langganan topic `kelas` langsung dari halaman utama aplikasi sehingga penerima broadcast dapat diaktifkan atau dinonaktifkan.

![Unsubscribe Topic Kelas](docs/screenshots/image3.png)

![Subscribe Topic Kelas](docs/screenshots/image4.png)

### 4. Tugas 3 — Tampilan Gambar Banner di Panel Notifikasi (Background)
Saat aplikasi berjalan di *background*, gambar dari field `URL Gambar` ditampilkan pada panel notifikasi Android.

![Notifikasi Gambar Background](docs/screenshots/image5.png)

### 5. Tugas 4 — Penyimpanan FCM Token di Cloud Firestore (`users/{uid}`)
Setelah user berhasil login, `fcm_token` beserta metadata akun tersimpan otomatis ke dokumen `users/{uid}` di Cloud Firestore.

![Firestore Users Token](docs/screenshots/image6.png)

---

---

## Tugas Pertemuan 11 — Integrasi Flutter ke Backend API

* **Nama:** Muhamad Rayhan
* **NIM:** 1124160206
* **Kelas:** TI 24 SE 3
* **Branch:** `tugas_11`
* **Repository frontend:** `rayhan-18/Meet8`
* **Repository backend:** `rayhan-18/backend_api`

Pada pertemuan ini aplikasi Flutter dirapikan dan diintegrasikan ke backend API. Login Firebase diteruskan ke backend menggunakan Firebase ID Token, token FCM didaftarkan sebagai device, profil pengguna dapat dilihat dan diperbarui, notifikasi dapat dibaca melalui kotak masuk, dan device dihapus dari backend saat logout.

### Fitur Pertemuan 11

1. **Konfigurasi API terpusat** melalui `ApiConfig`, termasuk base URL web, base URL ngrok untuk perangkat fisik, dan penggantian base URL melalui `API_BASE_URL`.
2. **ApiService** untuk login backend, mengambil dan memperbarui profil, mendaftarkan dan menghapus device, mengambil notifikasi, menandai satu notifikasi dibaca, dan menandai semua notifikasi dibaca.
3. **Model terpisah** untuk profil pengguna dan notifikasi.
4. **AuthWrapper** untuk menentukan halaman login atau dashboard berdasarkan status autentikasi Firebase.
5. **Dashboard** dengan status akun, jumlah notifikasi belum dibaca, tombol Info Pengguna, Edit Profil, Kotak Masuk, token FCM, kontrol topic kelas, dan logout.
6. **Info Pengguna** untuk menampilkan email, NIM, program studi, angkatan, nomor telepon, role, dan status akun dari backend.
7. **Edit Profil** untuk memperbarui data pengguna melalui backend.
8. **Kotak Masuk** dengan filter semua atau belum dibaca, detail notifikasi, tandai dibaca, dan tandai semua dibaca.
9. **NotificationService** untuk izin notifikasi, token FCM, penyimpanan token ke Firestore, topic kelas, notifikasi foreground, dan pembukaan detail notifikasi.

### Struktur Folder Pertemuan 11

```text
lib/
├── api/
│   ├── api_config.dart
│   └── api_service.dart
├── models/
│   ├── app_notification.dart
│   └── user_profile.dart
├── screens/
│   ├── dashboard_screen.dart
│   ├── inbox_screen.dart
│   ├── login_screen.dart
│   ├── notification_detail_screen.dart
│   ├── profile_screen.dart
│   └── user_info_screen.dart
├── service/
│   └── notification_service.dart
├── widget/
│   ├── auth_wrapper.dart
│   └── fcm_token_card.dart
├── firebase_options.dart
└── main.dart
```

File lama di root `lib/` dipertahankan sebagai export atau alias menuju struktur baru agar import lama tetap kompatibel dan tidak ada implementasi ganda.

### Endpoint yang Dipakai Flutter

| Method | Endpoint | Fungsi |
| :--- | :--- | :--- |
| `POST` | `/api/me/login` | Login atau sinkronisasi pengguna ke backend |
| `GET` | `/api/me` | Mengambil profil pengguna |
| `PUT` | `/api/me` | Memperbarui profil pengguna |
| `POST` | `/api/me/devices` | Mendaftarkan token FCM sebagai device |
| `DELETE` | `/api/me/devices` | Menghapus device saat logout |
| `GET` | `/api/me/notifications` | Mengambil daftar notifikasi |
| `POST` | `/api/me/notifications/{id}/read` | Menandai satu notifikasi dibaca |
| `POST` | `/api/me/notifications/read-all` | Menandai semua notifikasi dibaca |

Endpoint pengguna memakai header `Authorization: Bearer <Firebase ID Token>`.

### Cara Menjalankan

1. Jalankan backend Flask dari repository `backend_api` pada port `5000`.
2. Untuk pengujian dari HP fisik, jalankan ngrok:

   ```bash
   ngrok http 5000 --url https://strongman-outthink-python.ngrok-free.dev
   ```

3. Ambil branch frontend:

   ```bash
   git fetch origin
   git switch tugas_11
   git pull origin tugas_11
   ```

4. Install dependency dan periksa kode:

   ```bash
   flutter pub get
   flutter analyze
   flutter test
   ```

5. Jalankan aplikasi:

   ```bash
   flutter run
   ```

Base URL bawaan untuk web adalah `http://localhost:5000`. Base URL bawaan untuk perangkat non-web adalah domain ngrok di atas. Base URL lain dapat diberikan saat menjalankan aplikasi:

```bash
flutter run --dart-define=API_BASE_URL=https://contoh-domain-api
```

### Checklist Pengujian Pertemuan 11

- [x] `flutter analyze` menghasilkan `No issues found`.
- [x] `flutter test` meloloskan 5 test.
- [ ] Login Firebase berhasil dan pengguna tersinkron ke backend.
- [ ] Token FCM terdaftar sebagai device di backend.
- [ ] Dashboard menampilkan jumlah notifikasi belum dibaca.
- [ ] Info Pengguna menampilkan profil dari backend.
- [ ] Edit Profil berhasil menyimpan perubahan.
- [ ] Kotak Masuk menampilkan notifikasi dan filter belum dibaca bekerja.
- [ ] Membuka notifikasi mengubah statusnya menjadi dibaca.
- [ ] Tandai semua dibaca mengosongkan badge belum dibaca.
- [ ] Logout menghapus device aktif dari backend dan kembali ke halaman login.

