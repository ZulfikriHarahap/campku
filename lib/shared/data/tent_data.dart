/// Tipe tenda yang bisa dipilih di sebuah camp (FR-05, FR-09).
class TentType {
  const TentType({
    required this.id,
    required this.campId,
    required this.name,
    required this.price,
    required this.capacity,
    required this.stock,
  });

  /// Kunci unik tipe tenda.
  final String id;

  /// Id camp tempat tipe tenda ini ditawarkan.
  final String campId;

  final String name;

  /// Harga sewa per malam, dalam rupiah.
  final int price;

  /// Kapasitas maksimum, dalam jumlah orang.
  final int capacity;

  /// Jumlah tenda yang tersedia untuk dibooking.
  final int stock;

  factory TentType.fromMap(String id, Map<String, dynamic> m) => TentType(
        id: id,
        campId: m['campId'] as String,
        name: m['name'] as String,
        price: (m['price'] as num).toInt(),
        capacity: (m['capacity'] as num).toInt(),
        stock: (m['stock'] as num).toInt(),
      );

  Map<String, dynamic> toMap() => {
        'campId': campId,
        'name': name,
        'price': price,
        'capacity': capacity,
        'stock': stock,
      };

  String get priceLabel => 'Rp ${_thousands(price)} / malam';
  String get capacityLabel => 'Muat $capacity orang';

  TentType copyWith({
    String? id,
    String? campId,
    String? name,
    int? price,
    int? capacity,
    int? stock,
  }) {
    return TentType(
      id: id ?? this.id,
      campId: campId ?? this.campId,
      name: name ?? this.name,
      price: price ?? this.price,
      capacity: capacity ?? this.capacity,
      stock: stock ?? this.stock,
    );
  }

  static String _thousands(int n) {
    final s = n.toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
      b.write(s[i]);
    }
    return b.toString();
  }
}
