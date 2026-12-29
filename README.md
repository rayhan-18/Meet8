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

---

## Tugas Pertemuan 12 — Chat ala WhatsApp

* **Nama:** Muhamad Rayhan
* **NIM:** 1124160206
* **Kelas:** TI 24 SE 3
* **Branch frontend:** `tugas_12`
* **Repository frontend:** `rayhan-18/Meet8`
* **Repository backend:** `rayhan-18/backend_api` (branch `main`)

Pada pertemuan ini aplikasi ditambah fitur chat pribadi ala WhatsApp. Pengguna dapat melihat daftar kontak, membuka percakapan dengan pengguna lain, mengirim dan menerima pesan, melihat jumlah pesan belum dibaca, serta melihat status pesan terkirim, sampai, dan dibaca. Pesan disimpan di database backend MySQL, sedangkan Firebase Cloud Messaging dipakai untuk memberi tahu perangkat penerima dan memperbarui tampilan chat.

### Fitur Pertemuan 12

1. **Daftar kontak** untuk mencari pengguna lain berdasarkan nama, email, atau NIM, lalu memulai chat pribadi.
2. **Daftar percakapan** dengan nama lawan bicara, pesan terakhir, waktu pesan terakhir, jumlah pesan belum dibaca, dan status pesan terakhir milik sendiri.
3. **Ruang chat** untuk membaca riwayat pesan, mengirim pesan, memuat pesan lama, dan memperbarui pesan baru.
4. **Status centang pesan** berdasarkan progres penerima: terkirim, sampai di perangkat penerima, dan sudah dibaca.
5. **Badge Chat di dashboard** yang menampilkan total pesan chat belum dibaca.
6. **Notifikasi chat** melalui FCM; mengetuk notifikasi chat membuka ruang chat terkait, dan pesan dari ruang chat yang sedang dibuka tidak ditampilkan sebagai pop-up terpisah.
7. **Unit test chat** untuk model kontak, pesan, percakapan, status centang, dan format waktu.

### File Baru dan Berubah per Step

#### Backend (`backend_api`, branch `main`)

| File | Keterangan |
| :--- | :--- |
| `schema_chat.sql` | Membuat tabel `conversations`, `conversation_members`, dan `messages` |
| `push.py` | Mengirim push FCM ke device pengguna dan membersihkan token yang sudah tidak berlaku |
| `routes/chat_api.py` | Enam endpoint chat pada prefix `/api/me` |

Penyesuaian backend yang sudah ada dilakukan agar blueprint chat terdaftar dan push chat dapat dikirim. File `.env` dan `service-account.json` tidak dimasukkan ke repository.

#### Step 4 — Model dan Service Chat

| File | Keterangan |
| :--- | :--- |
| `lib/models/chat.dart` | Model `ChatUser`, `ChatMessage`, `Conversation`, `ChatList`, `MessagePage`, dan `MessageStatus` |
| `lib/widget/chat_format.dart` | Format jam, waktu daftar chat, dan label tanggal |
| `lib/widget/chat_widgets.dart` | Widget avatar, gelembung pesan, centang, dan label tanggal |
| `lib/api/api_service.dart` | Fungsi kontak, daftar chat, buka chat, ambil pesan, kirim pesan, dan tandai dibaca |
| `lib/models.dart` | Export model chat bersama model yang sudah ada |

#### Step 5 — Layar Chat dan Kontak

| File | Keterangan |
| :--- | :--- |
| `lib/screens/chat_list_screen.dart` | Daftar percakapan dan total pesan belum dibaca |
| `lib/screens/contacts_screen.dart` | Pencarian kontak dan mulai chat |
| `lib/screens/chat_room_screen.dart` | Ruang chat, kirim pesan, polling, dan tandai dibaca |
| `lib/screens/dashboard_screen.dart` | Akses Chat dan badge pesan belum dibaca di dashboard |

#### Step 6 — Notifikasi Chat

| File | Keterangan |
| :--- | :--- |
| `lib/service/notification_service.dart` | Menangani notifikasi chat dan membuka ruang chat dari notifikasi |
| `lib/screens/chat_room_screen.dart` | Menandai ruang chat aktif dan memperbarui pesan dari notifikasi |
| `lib/screens/chat_list_screen.dart` | Memperbarui daftar percakapan saat notifikasi chat masuk |
| `lib/screens/dashboard_screen.dart` | Memperbarui badge Chat saat notifikasi chat masuk |

#### Step 7 — Test dan Dokumentasi

| File | Keterangan |
| :--- | :--- |
| `test/chat_test.dart` | Unit test model chat, status centang, dan format waktu |
| `README.md` | Dokumentasi fitur, endpoint, cara menjalankan, dan checklist pengujian Pertemuan 12 |

### Endpoint Chat

Semua endpoint chat memakai header `Authorization: Bearer <Firebase ID Token>`.

| Method | Endpoint | Fungsi |
| :--- | :--- | :--- |
| `GET` | `/api/me/contacts` | Mengambil daftar kontak, dapat dicari dengan query `search` |
| `GET` | `/api/me/chats` | Mengambil daftar percakapan dan total pesan belum dibaca |
| `POST` | `/api/me/chats` | Membuka chat pribadi dengan pengguna lain atau membuat chat baru bila belum ada |
| `GET` | `/api/me/chats/{id}/messages` | Mengambil pesan dalam percakapan, termasuk pesan baru dan pesan lama |
| `POST` | `/api/me/chats/{id}/messages` | Mengirim pesan ke percakapan |
| `PATCH` | `/api/me/chats/{id}/read` | Menandai pesan dalam percakapan sebagai sudah dibaca |

### Cara Menjalankan Pertemuan 12

1. Jalankan MySQL, misalnya melalui Laragon, lalu import `schema_chat.sql` dari repository `backend_api` ke database `kampus_notif` bila tabel chat belum ada.
2. Jalankan backend Flask dari repository `backend_api` pada port `5000`.
3. Untuk pengujian dari HP fisik, jalankan ngrok:

   ```bash
   ngrok http 5000 --url https://strongman-outthink-python.ngrok-free.dev
   ```

4. Ambil branch frontend:

   ```bash
   git fetch origin
   git switch tugas_12
   git pull origin tugas_12
   ```

5. Install dependency, periksa kode, dan jalankan test:

   ```bash
   flutter pub get
   flutter analyze
   flutter test
   ```

6. Jalankan aplikasi:

   ```bash
   flutter run
   ```

Base URL bawaan untuk web adalah `http://localhost:5000`. Base URL bawaan untuk perangkat non-web adalah domain ngrok di atas. Base URL lain dapat diberikan saat menjalankan aplikasi:

```bash
flutter run --dart-define=API_BASE_URL=https://contoh-domain-api
```

Untuk pengujian chat dibutuhkan dua akun yang sudah login dan tersinkron ke backend, misalnya dua HP fisik atau satu HP fisik dan satu emulator. Kedua akun harus sudah terdaftar sebagai pengguna backend agar muncul sebagai kontak.

### Checklist Pengujian Pertemuan 12

- [ ] `flutter analyze` menghasilkan `No issues found`.
- [ ] `flutter test` meloloskan seluruh test, termasuk `test/chat_test.dart`.
- [ ] Backend Flask berjalan dan endpoint chat dapat diakses melalui base URL yang dipakai aplikasi.
- [ ] Akun pertama dan akun kedua berhasil login dan muncul di daftar kontak satu sama lain.
- [ ] Pencarian kontak berdasarkan nama, email, atau NIM menampilkan hasil yang sesuai.
- [ ] Membuka kontak membuat atau membuka chat pribadi yang sama dari kedua akun.
- [ ] Akun pertama mengirim pesan dan pesan tampil di ruang chat akun pertama.
- [ ] Akun kedua menerima pesan yang sama di ruang chat dan daftar percakapan.
- [ ] Jumlah pesan belum dibaca dan badge Chat bertambah sebelum pesan dibuka.
- [ ] Membuka ruang chat mengosongkan jumlah belum dibaca untuk percakapan tersebut.
- [ ] Status pesan berubah dari terkirim menjadi sampai, lalu menjadi sudah dibaca setelah lawan membuka chat.
- [ ] Mengirim pesan berurutan tidak membuat pesan dobel dan urutan pesan tetap benar.
- [ ] Memuat pesan lama menampilkan riwayat sebelumnya tanpa menghilangkan pesan terbaru.
- [ ] Notifikasi FCM chat tampil saat aplikasi penerima berada di background.
- [ ] Mengetuk notifikasi chat membuka ruang chat yang benar.
- [ ] Pesan dari ruang chat yang sedang dibuka tidak menampilkan pop-up terpisah.
- [ ] Logout dan login kembali tidak menghilangkan riwayat percakapan.

## Tugas Pertemuan 13 — Pelacak Lari GPS

Pertemuan 13 menambahkan menu **Lari** di Dashboard: peta OpenStreetMap, tombol **Start / Jeda / Lanjut / Finish**, jarak GPS, waktu lari tanpa jeda, pace kini 30 detik terakhir, pace rata-rata, nama jalan, ringkasan dengan pace tiap kilometer, tombol **Simpan**, serta halaman **Riwayat** dan detail jalur. Riwayat disimpan per user di server melalui repository `backend_api`, sehingga tetap ada saat login di perangkat lain. Admin dapat melihat riwayat lari semua user di web admin melalui menu **Lari**.

### Fitur Pertemuan 13

- Jarak dihitung dari titik GPS memakai rumus Haversine.
- Titik GPS disaring: akurasi di atas 25 meter diabaikan, kecepatan di atas 12 m/s ditolak sebagai lompatan GPS, gerak di bawah 3 meter diabaikan, dan titik pertama setelah Lanjut tidak menambah jarak.
- Split pace tiap kilometer dicari dengan interpolasi linear.
- GPS tetap berjalan saat layar mati memakai foreground service geolocator dengan notifikasi "Sedang lari".
- Selama lari data dihitung dan disimpan di memori HP; saat Simpan, ringkasan dan semua titik dikirim dalam satu request.
- Penyimpanan idempoten memakai `client_id` unik, sehingga kiriman ulang tidak membuat data dobel.
- Waktu dikirim dan disimpan dalam UTC, lalu ditampilkan kembali dalam zona waktu HP.
- Halaman Riwayat memakai pagination `before_id`, dan detail menampilkan jalur lengkap beserta penanda kilometer.

### File Baru dan Berubah

- `pubspec.yaml` dan `pubspec.lock` — paket `geolocator`, `flutter_map`, `latlong2`, dan `geocoding`.
- `android/app/src/main/AndroidManifest.xml` — izin lokasi, foreground service, wake lock, internet, dan query https.
- `lib/models/run.dart` — model titik, split, ringkasan, detail, total, data lari baru, dan fungsi format.
- `lib/models.dart` — export model lari.
- `lib/service/run_tracker.dart` — logika jarak, waktu, jeda, pace, dan split.
- `lib/service/location_service.dart` — izin lokasi, aliran GPS, foreground service, dan nama jalan.
- `lib/api/api_service.dart` — `saveRun`, `getRuns`, `getRun`, dan `deleteRun`.
- `lib/widget/run_widgets.dart` — peta OpenStreetMap, gambar jalur, batang pace, dan widget lari.
- `lib/screens/run_screen.dart` — layar Siap lari, Sedang lari, Jeda, dan Ringkasan.
- `lib/screens/run_history_screen.dart` — daftar Riwayat lari user.
- `lib/screens/run_detail_screen.dart` — detail jalur dan hapus lari.
- `lib/screens/dashboard_screen.dart` — kartu Lari, total jarak, dan tombol Riwayat.
- `test/run_test.dart` — unit test format, Haversine, RunTracker, split, dan parsing JSON.

### Endpoint Lari

- `POST /api/me/runs` — simpan satu lari beserta semua titik GPS.
- `GET /api/me/runs?before_id=&limit=` — riwayat lari saya dan totalnya.
- `GET /api/me/runs/{id}` — detail lari dan jalur lengkap.
- `DELETE /api/me/runs/{id}` — hapus lari.

### Cara Menjalankan Pertemuan 13

1. Jalankan MySQL, misalnya melalui Laragon, lalu import `schema_lari.sql` dari repository `backend_api` ke database `kampus_notif` bila tabel lari belum ada.
2. Jalankan backend Flask dari repository `backend_api` pada port `5000`.
3. Untuk pengujian dari HP fisik, jalankan ngrok:

   ```bash
   ngrok http 5000 --url https://strongman-outthink-python.ngrok-free.dev
   ```

4. Ambil branch frontend:

   ```bash
   git fetch origin
   git switch tugas_13
   git pull origin tugas_13
   ```

5. Install dependency, periksa kode, dan jalankan test:

   ```bash
   flutter pub get
   flutter analyze
   flutter test
   ```

6. Jalankan aplikasi di HP fisik agar GPS sungguhan dapat dipakai:

   ```bash
   flutter run
   ```

Base URL bawaan untuk web adalah `http://localhost:5000`. Base URL bawaan untuk perangkat non-web adalah domain ngrok di atas.

### Checklist Pengujian Pertemuan 13

- [ ] `flutter analyze` tidak menemukan error.
- [ ] `flutter test` meloloskan seluruh test, termasuk `test/run_test.dart`.
- [ ] Backend Flask berjalan dan `schema_lari.sql` sudah di-import ke database `kampus_notif`.
- [ ] Kartu Lari tampil di Dashboard dan membuka pelacak lari.
- [ ] Izin lokasi diminta dan posisi GPS tampil di peta OpenStreetMap.
- [ ] Tombol Start memulai perhitungan jarak, waktu, pace kini, dan pace rata-rata.
- [ ] Jeda menghentikan waktu dan jarak, lalu Lanjut meneruskan lari tanpa menghitung jarak selama jeda.
- [ ] Notifikasi "Sedang lari" tampil dan GPS tetap berjalan saat layar mati.
- [ ] Nama jalan tampil selama lari.
- [ ] Finish menampilkan ringkasan dan pace tiap kilometer.
- [ ] Simpan menyimpan lari ke server dan membuka halaman Riwayat.
- [ ] Riwayat menampilkan total jarak, daftar lari, dan tombol Muat lebih banyak bila data lebih dari satu halaman.
- [ ] Detail lari menampilkan jalur lengkap, penanda kilometer, dan pace tiap kilometer.
- [ ] Hapus lari menghapus data dari Riwayat dan server.
- [ ] Riwayat lari tampil di web admin pada menu Lari.
