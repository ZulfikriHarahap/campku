import 'package:campku/shared/data/camp_data.dart';
import 'package:campku/shared/data/destinations_data.dart';
import 'package:campku/shared/data/tent_data.dart';

/// Data contoh khusus untuk pengujian (aplikasi sendiri membaca data dari Firestore).

const List<Destination> kDestinations = [
  Destination(
    slug: 'sibayak',
    name: 'Gunung Sibayak',
    category: 'Gunung',
    description:
    'Gunung berapi di atas Berastagi dengan kawah belerang dan sumber air panas. Pendakian ke kawah biasanya memakan 2–4 jam, cocok untuk pemula yang ingin camping di ketinggian.',
  ),
  Destination(
    slug: 'sibuatan',
    name: 'Gunung Sibuatan',
    category: 'Gunung',
    description:
    'Gunung dengan hutan lebat dan jalur pendakian yang menantang. Siapkan stamina dan perlengkapan untuk udara dingin di ketinggian.',
  ),
  Destination(
    slug: 'sinabung',
    name: 'Gunung Sinabung',
    category: 'Gunung',
    description:
    'Gunung berapi aktif yang menjadi ikon Tanah Karo. Area puncaknya sering ditutup karena aktivitas erupsi, jadi cek status terbaru di PVMBG sebelum berencana ke sana.',
  ),
  Destination(
    slug: 'toba',
    name: 'Danau Toba',
    category: 'Danau',
    description:
    'Salah satu danau vulkanik terbesar di dunia, dikelilingi bukit dan pantai. Pulau Samosir punya banyak area camping tepi danau.',
  ),
  Destination(
    slug: 'lau_kawar',
    name: 'Danau Lau Kawar',
    category: 'Danau',
    description:
    'Danau kecil di kaki Gunung Sinabung yang dikenal sebagai area camping dengan udara sejuk dan pemandangan gunung.',
  ),
  Destination(
    slug: 'sidihoni',
    name: 'Danau Sidihoni',
    category: 'Danau',
    description:
    'Danau di Pulau Samosir, yaitu pulau yang berada di tengah Danau Toba. Suasananya tenang untuk camping santai.',
  ),
  Destination(
    slug: 'sipiso_piso',
    name: 'Air Terjun Sipiso-piso',
    category: 'Air Terjun',
    description:
    'Air terjun setinggi sekitar 120 meter di ujung utara Danau Toba. Sediakan waktu untuk menuruni tangga ke dasarnya dan menikmati pemandangan lembah.',
  ),
  Destination(
    slug: 'efrata',
    name: 'Air Terjun Efrata',
    category: 'Air Terjun',
    description:
    'Air terjun berair sejuk yang dikelilingi pepohonan, cocok untuk singgah sambil bermain air.',
  ),
  Destination(
    slug: 'binanga_bolon',
    name: 'Air Terjun Binanga Bolon',
    category: 'Air Terjun',
    description:
    'Air terjun alami di tengah hutan dengan suasana sepi. Bawa alas kaki anti licin untuk jalur menuju air terjun.',
  ),
  Destination(
    slug: 'bahorok',
    name: 'Hutan Bahorok',
    category: 'Hutan',
    description:
    'Kawasan hutan hujan di tepi Sungai Bahorok yang dikenal lewat wisata pengamatan orangutan. Cocok untuk trekking ringan dan camping dekat sungai.',
  ),
  Destination(
    slug: 'leuser',
    name: 'Taman Nasional Gunung Leuser',
    category: 'Hutan',
    description:
    'Bagian dari Warisan Hutan Hujan Tropis Sumatera yang diakui UNESCO, rumah bagi orangutan, harimau, dan gajah Sumatera. Kunjungan biasanya butuh izin dan pemandu.',
  ),
  Destination(
    slug: 'mangrove_serdang',
    name: 'Hutan Mangrove Serdang',
    category: 'Hutan',
    description:
    'Hutan bakau pesisir tempat burung air mencari makan. Datang pagi atau sore agar tidak terlalu panas.',
  ),
  Destination(
    slug: 'alas',
    name: 'Sungai Alas',
    category: 'Sungai',
    description:
    'Sungai berarus deras yang populer untuk arung jeram. Ikuti operator berpengalaman dan selalu pakai pelampung.',
  ),
  Destination(
    slug: 'wampu',
    name: 'Sungai Wampu',
    category: 'Sungai',
    description:
    'Sungai panjang yang mengalir melewati hutan dan kebun. Cocok untuk susur sungai dan camping di tepiannya.',
  ),
  Destination(
    slug: 'bah_bolon',
    name: 'Sungai Bah Bolon',
    category: 'Sungai',
    description:
    'Sungai berair jernih dengan bebatuan di tepiannya. Nyaman untuk berendam dan camping keluarga.',
  ),
];
const List<Camp> kCamps = [
  // ── Gunung ────────────────────────────────
  Camp(id: 'camp_sibayak_raja_berneh', name: 'Camp Raja Berneh', destinationSlug: 'sibayak'),
  Camp(id: 'camp_sibayak_jaridan', name: 'Camp Jaridan', destinationSlug: 'sibayak'),
  Camp(id: 'camp_sibuatan_basecamp', name: 'Basecamp Sibuatan', destinationSlug: 'sibuatan'),
  Camp(id: 'camp_sinabung_basecamp', name: 'Basecamp Sinabung', destinationSlug: 'sinabung'),

  // ── Danau ─────────────────────────────────
  Camp(id: 'camp_toba_tuktuk', name: 'Camp Tuk Tuk', destinationSlug: 'toba'),
  Camp(id: 'camp_toba_lumban_silintong', name: 'Camp Lumban Silintong', destinationSlug: 'toba'),
  Camp(id: 'camp_lau_kawar_tepi', name: 'Camp Tepi Lau Kawar', destinationSlug: 'lau_kawar'),
  Camp(id: 'camp_sidihoni_bukit', name: 'Camp Bukit Sidihoni', destinationSlug: 'sidihoni'),

  // ── Air Terjun ────────────────────────────
  Camp(id: 'camp_sipiso_piso_lembah', name: 'Camp Lembah Sipiso-piso', destinationSlug: 'sipiso_piso'),
  Camp(id: 'camp_efrata_pinggir', name: 'Camp Pinggir Efrata', destinationSlug: 'efrata'),
  Camp(id: 'camp_binanga_bolon_hutan', name: 'Camp Hutan Binanga Bolon', destinationSlug: 'binanga_bolon'),

  // ── Hutan ─────────────────────────────────
  Camp(id: 'camp_bahorok_sungai', name: 'Camp Tepi Sungai Bahorok', destinationSlug: 'bahorok'),
  Camp(id: 'camp_leuser_pos_utama', name: 'Camp Pos Utama Leuser', destinationSlug: 'leuser'),
  Camp(id: 'camp_mangrove_serdang_dermaga', name: 'Camp Dermaga Mangrove', destinationSlug: 'mangrove_serdang'),

  // ── Sungai ────────────────────────────────
  Camp(id: 'camp_alas_start_arung', name: 'Camp Titik Start Arung Jeram', destinationSlug: 'alas'),
  Camp(id: 'camp_wampu_tepian', name: 'Camp Tepian Wampu', destinationSlug: 'wampu'),
  Camp(id: 'camp_bah_bolon_batu', name: 'Camp Batu Bah Bolon', destinationSlug: 'bah_bolon'),
];
const List<TentType> kTentTypes = [
  TentType(id: 'tt_sibayak_raja_berneh_dome', campId: 'camp_sibayak_raja_berneh', name: 'Tenda Dome 2 Orang', price: 75000, capacity: 2, stock: 6),
  TentType(id: 'tt_sibayak_raja_berneh_family', campId: 'camp_sibayak_raja_berneh', name: 'Tenda Keluarga 4 Orang', price: 130000, capacity: 4, stock: 3),

  TentType(id: 'tt_sibayak_jaridan_dome', campId: 'camp_sibayak_jaridan', name: 'Tenda Dome 2 Orang', price: 70000, capacity: 2, stock: 5),
  TentType(id: 'tt_sibayak_jaridan_group', campId: 'camp_sibayak_jaridan', name: 'Tenda Rombongan 6 Orang', price: 180000, capacity: 6, stock: 2),

  TentType(id: 'tt_sibuatan_basecamp_dome', campId: 'camp_sibuatan_basecamp', name: 'Tenda Dome 2 Orang', price: 80000, capacity: 2, stock: 4),
  TentType(id: 'tt_sibuatan_basecamp_family', campId: 'camp_sibuatan_basecamp', name: 'Tenda Keluarga 4 Orang', price: 140000, capacity: 4, stock: 2),

  TentType(id: 'tt_sinabung_basecamp_dome', campId: 'camp_sinabung_basecamp', name: 'Tenda Dome 2 Orang', price: 75000, capacity: 2, stock: 5),
  TentType(id: 'tt_sinabung_basecamp_group', campId: 'camp_sinabung_basecamp', name: 'Tenda Rombongan 6 Orang', price: 190000, capacity: 6, stock: 2),

  TentType(id: 'tt_toba_tuktuk_dome', campId: 'camp_toba_tuktuk', name: 'Tenda Dome 2 Orang', price: 65000, capacity: 2, stock: 8),
  TentType(id: 'tt_toba_tuktuk_family', campId: 'camp_toba_tuktuk', name: 'Tenda Keluarga 4 Orang', price: 120000, capacity: 4, stock: 4),

  TentType(id: 'tt_toba_lumban_silintong_dome', campId: 'camp_toba_lumban_silintong', name: 'Tenda Dome 2 Orang', price: 65000, capacity: 2, stock: 6),
  TentType(id: 'tt_toba_lumban_silintong_family', campId: 'camp_toba_lumban_silintong', name: 'Tenda Keluarga 4 Orang', price: 125000, capacity: 4, stock: 3),

  TentType(id: 'tt_lau_kawar_tepi_dome', campId: 'camp_lau_kawar_tepi', name: 'Tenda Dome 2 Orang', price: 60000, capacity: 2, stock: 6),
  TentType(id: 'tt_lau_kawar_tepi_family', campId: 'camp_lau_kawar_tepi', name: 'Tenda Keluarga 4 Orang', price: 110000, capacity: 4, stock: 3),

  TentType(id: 'tt_sidihoni_bukit_dome', campId: 'camp_sidihoni_bukit', name: 'Tenda Dome 2 Orang', price: 60000, capacity: 2, stock: 4),
  TentType(id: 'tt_sidihoni_bukit_family', campId: 'camp_sidihoni_bukit', name: 'Tenda Keluarga 4 Orang', price: 110000, capacity: 4, stock: 2),

  TentType(id: 'tt_sipiso_piso_lembah_dome', campId: 'camp_sipiso_piso_lembah', name: 'Tenda Dome 2 Orang', price: 70000, capacity: 2, stock: 5),
  TentType(id: 'tt_sipiso_piso_lembah_family', campId: 'camp_sipiso_piso_lembah', name: 'Tenda Keluarga 4 Orang', price: 130000, capacity: 4, stock: 2),

  TentType(id: 'tt_efrata_pinggir_dome', campId: 'camp_efrata_pinggir', name: 'Tenda Dome 2 Orang', price: 55000, capacity: 2, stock: 4),
  TentType(id: 'tt_efrata_pinggir_family', campId: 'camp_efrata_pinggir', name: 'Tenda Keluarga 4 Orang', price: 100000, capacity: 4, stock: 2),

  TentType(id: 'tt_binanga_bolon_hutan_dome', campId: 'camp_binanga_bolon_hutan', name: 'Tenda Dome 2 Orang', price: 55000, capacity: 2, stock: 3),
  TentType(id: 'tt_binanga_bolon_hutan_family', campId: 'camp_binanga_bolon_hutan', name: 'Tenda Keluarga 4 Orang', price: 95000, capacity: 4, stock: 2),

  TentType(id: 'tt_bahorok_sungai_dome', campId: 'camp_bahorok_sungai', name: 'Tenda Dome 2 Orang', price: 70000, capacity: 2, stock: 5),
  TentType(id: 'tt_bahorok_sungai_family', campId: 'camp_bahorok_sungai', name: 'Tenda Keluarga 4 Orang', price: 125000, capacity: 4, stock: 3),

  TentType(id: 'tt_leuser_pos_utama_dome', campId: 'camp_leuser_pos_utama', name: 'Tenda Dome 2 Orang', price: 90000, capacity: 2, stock: 3),
  TentType(id: 'tt_leuser_pos_utama_group', campId: 'camp_leuser_pos_utama', name: 'Tenda Rombongan 6 Orang', price: 220000, capacity: 6, stock: 1),

  TentType(id: 'tt_mangrove_serdang_dermaga_dome', campId: 'camp_mangrove_serdang_dermaga', name: 'Tenda Dome 2 Orang', price: 60000, capacity: 2, stock: 4),
  TentType(id: 'tt_mangrove_serdang_dermaga_family', campId: 'camp_mangrove_serdang_dermaga', name: 'Tenda Keluarga 4 Orang', price: 105000, capacity: 4, stock: 2),

  TentType(id: 'tt_alas_start_arung_dome', campId: 'camp_alas_start_arung', name: 'Tenda Dome 2 Orang', price: 85000, capacity: 2, stock: 4),
  TentType(id: 'tt_alas_start_arung_group', campId: 'camp_alas_start_arung', name: 'Tenda Rombongan 6 Orang', price: 210000, capacity: 6, stock: 2),

  TentType(id: 'tt_wampu_tepian_dome', campId: 'camp_wampu_tepian', name: 'Tenda Dome 2 Orang', price: 75000, capacity: 2, stock: 4),
  TentType(id: 'tt_wampu_tepian_family', campId: 'camp_wampu_tepian', name: 'Tenda Keluarga 4 Orang', price: 130000, capacity: 4, stock: 2),

  TentType(id: 'tt_bah_bolon_batu_dome', campId: 'camp_bah_bolon_batu', name: 'Tenda Dome 2 Orang', price: 65000, capacity: 2, stock: 5),
  TentType(id: 'tt_bah_bolon_batu_family', campId: 'camp_bah_bolon_batu', name: 'Tenda Keluarga 4 Orang', price: 115000, capacity: 4, stock: 3),
];