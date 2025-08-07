class SaleItem {
    final int id;
  final String item;
  final double price;
  final int timestamp;
  final String imageUrl;

  SaleItem({
    required this.id,
    required this.item,
    required this.price,
    required this.timestamp,
    required this.imageUrl,
  });

  factory SaleItem.fromJson(Map<String, dynamic> json) {
    return SaleItem(
      id: json['id'],
      item: json['item'] ?? '',
      price: (json['price'] as num).toDouble(),
      timestamp: json['timestamp'],
      imageUrl: json['imageUrl'] ?? '',
    );
  }

  String get formattedDate {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
