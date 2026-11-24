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

### Admin
- CRUD destinasi, camp, dan tipe tenda (nama, harga, kapasitas, stok, foto) yang tersimpan di Firestore.
- Memeriksa bukti pembayaran, lalu menyetujui atau menolak booking. Menolak otomatis membuka kembali stok tanggalnya.
- Menandai booking **Selesai** dari tiket. Booking hilang dari riwayat dan stok tanggalnya kembali seperti semula.

## Teknologi

- Flutter / Dart (SDK `^3.13.2`)
- Firebase Authentication (email & kata sandi)
- Cloud Firestore, diamankan oleh `firestore.rules`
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

4. Isi data contoh (destinasi, camp, tenda) **sekali saja**:

```bash
flutter run --dart-define=SEED=true
```

5. Buat akun admin seperti dijelaskan di bagian *Peran & keamanan*.

### Tes

```bash
flutter test
```

## Struktur folder singkat

```
lib/
├── data/        # Model data (Destination, Camp, TentType, Booking)
├── services/    # Auth, Firestore, booking, camp, destinasi, tenda, seed (ChangeNotifier)
├── screens/     # Tampilan per fitur (auth, dashboard, booking, admin, profile)
├── widgets/     # Komponen UI yang dipakai berulang
└── theme/       # Warna, tema, dan dekorasi input bersama
test/            # Unit test service dan model
firestore.rules  # Aturan keamanan Firestore
```
