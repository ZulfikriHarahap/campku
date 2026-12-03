import 'package:campku/shared/data/destinations_data.dart';

/// Camp yang tersedia di sebuah destinasi (FR-04).
class Camp {
  const Camp({
    required this.id,
    required this.name,
    required this.destinationSlug,
  });

  /// Kunci unik camp, dipakai untuk relasi ke [TentType].
  final String id;
  final String name;

  /// Slug [Destination] tempat camp ini berada.
  final String destinationSlug;

  factory Camp.fromMap(String id, Map<String, dynamic> m) => Camp(
        id: id,
        name: m['name'] as String,
        destinationSlug: m['destinationSlug'] as String,
      );

  Map<String, dynamic> toMap() =>
      {'name': name, 'destinationSlug': destinationSlug};
}
