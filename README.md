# CampKu

Aplikasi Flutter untuk menjelajahi destinasi camping, memesan tenda, dan mengelola booking. Backend memakai Firebase Authentication dan Cloud Firestore.

## Fitur utama

### Pengguna
- Jelajahi destinasi lewat kartu kategori (Gunung, Danau, Sungai, Hutan, Air Terjun) atau cari dengan kata kunci.
- Alur destinasi → camp → tipe tenda, lengkap dengan harga, kapasitas, dan stok.
- Simpan destinasi favorit.
- Booking tenda: pilih tanggal check-in dan jumlah malam.
- **Stok dihitung per tanggal.** Tenda yang penuh di satu tanggal tetap bisa dibooking di tanggal lain.
- Pembayaran dengan **mengunggah foto bukti transfer** (maks. 600 KB). Booking baru berstatus *Menunggu* sampai diperiksa admin.
- Tiket digital di tab Tiket untuk memantau status booking (Menunggu / Disetujui / Ditolak).
- Profil: edit nama dan foto, ubah kata sandi, halaman Bantuan, dan Tentang Aplikasi.
- Sesi login dipulihkan otomatis saat aplikasi dibuka kembali.
- **Asisten CampKu (chatbot)**: tombol chat di Beranda. Lihat bagian *Chatbot* di bawah.

### Admin
- CRUD destinasi, camp, dan tipe tenda (nama, harga, kapasitas, stok, foto) yang tersimpan di Firestore.
- Memeriksa bukti pembayaran, lalu menyetujui atau menolak booking. Menolak otomatis membuka kembali stok tanggalnya.
- Menandai booking **Selesai** dari tiket. Booking hilang dari riwayat dan stok tanggalnya kembali seperti semula.

## Teknologi

- Flutter / Dart (SDK `^3.13.2`)
- Firebase Authentication (email & kata sandi)
- Cloud Firestore, diamankan oleh `firestore.rules`
- Firebase AI Logic (Gemini Developer API) lewat `firebase_ai`, untuk chatbot
- `image_picker` untuk foto profil, foto destinasi, dan bukti pembayaran
- State management sederhana dengan `ChangeNotifier` (tanpa package tambahan)
- Font Poppins, tema biru langit

## Peran & keamanan

- Pendaftaran di aplikasi **selalu membuat akun `user`**.
- Akun `admin` dibuat manual: daftarkan akun di aplikasi, lalu ubah field `role` di dokumen `users/{uid}` menjadi `admin` lewat Firebase Console.
- Aturan Firestore:

| Koleksi            | Baca                           | Tulis                                          |
|--------------------|--------------------------------|------------------------------------------------|
| `users`            | Pemilik akun                   | Pemilik akun (peran & email tidak bisa diubah) |
| `destinations`     | Pengguna yang login            | Admin                                          |
| `camps`            | Pengguna yang login            | Admin                                          |
| `tent_types`       | Pengguna yang login            | Admin                                          |
| `bookings`         | Pengguna yang login            | Buat: pengguna (status awal `menunggu`); ubah/hapus: admin |
| `payment_proofs`   | Pemilik bukti & admin          | Buat: pemilik; hapus: admin                    |

## Menjalankan

Prasyarat: Flutter SDK dan project Firebase sendiri.

```bash
flutter pub get
flutter run
```

### Setup Firebase
1. Buat project Firebase, aktifkan **Authentication** (Email/Password) dan **Cloud Firestore**.
2. Hubungkan aplikasi: `flutterfire configure`. Ini menghasilkan `lib/firebase_options.dart` dan `google-services.json`.
3. Pasang aturan keamanan (perlu login Firebase CLI):

```bash
firebase deploy --only firestore:rules --project <ID_PROJECT_FIREBASE>
```

4. Isi data destinasi, camp, dan tenda lewat akun admin di aplikasi (tab **Kelola**) atau lewat Firebase Console. Aplikasi tidak memuat data contoh, semua data berasal dari Firestore.
5. Buat akun admin seperti dijelaskan di bagian *Peran & keamanan*.
6. (Opsional, untuk chatbot AI) Di Firebase Console buka **AI Services > AI Logic > Get started**, lalu pilih **Gemini Developer API**. Tanpa langkah ini chatbot tetap jalan, tetapi hanya dengan aturan.

## Chatbot

Asisten CampKu memakai pendekatan **hibrida**:

1. **Aturan** (kata kunci dan pola angka) menjawab lebih dulu: rekomendasi tenda dari kalimat seperti "5 orang budget 1 juta". Cepat, gratis, dan jalan tanpa internet.
2. Jika aturan tidak paham, pesan dikirim ke **Gemini** lewat Firebase AI Logic. AI hanya **menerjemahkan kalimat menjadi data** (jumlah orang, budget, malam, kategori), misalnya "kami lima orang bawa satu juta".
3. **Hitungan harga, stok, dan daftar tenda tetap dari kode** (data Firestore). AI tidak menulis jawaban atau harga sendiri, jadi tidak bisa mengarang tenda.
4. Jika AI gagal (offline, kuota habis, waktu habis 10 detik), pengguna mendapat jawaban cadangan biasa.

Chatbot mengingat percakapan selama layar chat terbuka ("danau, budget 100000" lalu "1 orang saja"). Hanya teks pesan yang dikirim ke AI, tanpa nama, email, atau data booking.

Model Gemini diatur di `kGeminiModel` pada `lib/user/services/ai_intent_service.dart`. Daftar model terbaru: <https://firebase.google.com/docs/ai-logic/models>.

> **App Check:** alur AI Logic di Firebase Console dapat mengaktifkan penegakan App Check. Untuk pengembangan, matikan penegakannya di **App Check > APIs > Firebase AI Logic** atau pasang App Check dengan debug provider. Sebelum dirilis ke pengguna, daftarkan provider produksi.

### Tes

```bash
flutter test
```

## Struktur folder singkat

```
lib/
├── main.dart, firebase_options.dart
├── shared/              # Dipakai admin dan pengguna
│   ├── auth/            # Login pengguna, register, layout dan form login
│   ├── data/            # Model data (Destination, Camp, TentType, Booking)
│   ├── services/        # Auth, booking, camp, destinasi, tenda (Firestore)
│   ├── theme/           # Warna, tema, dan dekorasi input
│   └── widgets/         # Komponen UI bersama
├── user/                # Sisi pengguna
│   ├── screens/         # dashboard, booking, chat, profile
│   ├── services/        # Chatbot dan AI (Gemini)
│   └── widgets/         # Kartu destinasi, tombol booking
└── admin/               # Sisi admin
    ├── screens/         # Login admin, kelola destinasi/kategori/camp/tenda, booking
    ├── services/        # Penanganan galat penulisan admin
    └── widgets/         # Tile destinasi admin
test/            # Unit test service dan model (data contoh ada di test/test_data.dart)
firestore.rules  # Aturan keamanan Firestore
```
