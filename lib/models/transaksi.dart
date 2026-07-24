/// Model Transaksi — sesuai tabel: id, price, category, description
class Transaksi {
  final int? id;
  final int price;
  final String category; // 'KasMasuk' atau 'KasKeluar'
  final String description;

  Transaksi({
    this.id,
    required this.price,
    required this.category,
    required this.description,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'price': price,
        'category': category,
        'description': description,
      };

  factory Transaksi.fromMap(Map<String, dynamic> map) => Transaksi(
        id: map['id'] as int?,
        price: map['price'] as int,
        category: map['category'] as String,
        description: map['description'] as String,
      );
}
