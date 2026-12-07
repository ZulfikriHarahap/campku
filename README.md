# CampKu

Aplikasi Android berbasis Flutter untuk memesan tenda camping di destinasi alam Sumatera Utara: gunung, danau, sungai, hutan, dan air terjun. Pengguna memilih destinasi, camp, dan tipe tenda, membayar lewat unggah bukti transfer, lalu admin menyetujui booking. Data tersimpan di Firebase (Authentication dan Cloud Firestore).

Repositori: https://github.com/ZulfikriHarahap/campku

## Fitur pengguna

- **Jelajah destinasi:** kartu kategori (Gunung, Danau, Sungai, Hutan, Air Terjun) dan pencarian kata kunci.
- **Alur pemesanan:** destinasi, camp, tipe tenda, lengkap dengan harga, kapasitas, dan stok per tanggal.
- **Booking:** pilih tanggal check-in dan jumlah malam.
- **Pembayaran:** DANA dengan tombol salin nomor, lalu unggah foto bukti transfer. Bank Sumut dan QRIS belum tersedia.
- **Tiket:** memantau status booking (Menunggu, Disetujui, Ditolak).
- **Favorit:** destinasi tersimpan di akun dan tetap ada setelah login ulang.
- **Asisten CampKu:** chatbot rekomendasi tenda, misalnya "5 orang budget 1 juta". Gemini (Firebase AI Logic) hanya membaca maksud kalimat, sedangkan harga dan stok dihitung dari data Firestore.
- **Profil:** ubah nama, foto, dan kata sandi, plus halaman Bantuan dan Tentang aplikasi.
- **Izin foto:** aplikasi meminta persetujuan sebelum membuka galeri.

## Fitur admin

- **Kelola data:** tambah, ubah, dan hapus destinasi, camp, dan tipe tenda (nama, harga, kapasitas, stok, foto).
- **Notifikasi booking:** tab Booking menampilkan lencana merah berisi jumlah booking yang menunggu persetujuan.
- **Verifikasi pembayaran:** memeriksa bukti transfer, lalu menyetujui atau menolak booking. Booking yang ditolak membuka kembali stok tanggalnya.
- **Selesai:** menandai booking selesai agar hilang dari riwayat dan stok kembali seperti semula.

## Teknologi

Flutter (Dart) dengan Material 3, Firebase Authentication, Cloud Firestore, Firebase AI Logic (Gemini), dan GitHub Actions untuk build APK.

## Peran dan keamanan

Pendaftaran di aplikasi selalu membuat akun pengguna. Akun admin ditetapkan manual dengan mengubah field `role` menjadi `admin` di dokumen `users/{uid}` lewat Firebase Console. Aturan Firestore (`firestore.rules`) membuat pengguna hanya membaca datanya sendiri, dan hanya admin yang boleh mengubah destinasi, camp, tenda, serta status booking.

## Menjalankan

```bash
flutter pub get
flutter run
```

Prasyarat: Flutter SDK dan project Firebase sendiri (aktifkan Authentication Email/Password dan Cloud Firestore, jalankan `flutterfire configure`, lalu pasang `firestore.rules`). Isi data destinasi, camp, dan tenda lewat akun admin di tab Kelola. Untuk chatbot AI, aktifkan **AI Logic** di Firebase Console. Tanpa itu chatbot tetap jalan dengan aturan saja.

## Build APK

```bash
flutter build apk --release
```

Hasilnya di `build/app/outputs/flutter-apk/app-release.apk`. Tanpa `android/key.properties`, APK ditandatangani dengan kunci debug. Build otomatis dengan GitHub Actions berjalan saat tag versi di-push, misalnya `git tag v1.0.0` lalu `git push origin v1.0.0`.

## Struktur folder

```
lib/
├── shared/   # Data, service Firestore, tema, dan komponen yang dipakai bersama
├── user/     # Layar, chatbot, dan komponen sisi pengguna
└── admin/    # Layar dan komponen sisi admin
test/         # Unit test
firestore.rules
```
