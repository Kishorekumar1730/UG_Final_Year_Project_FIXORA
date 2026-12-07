class CompletedJobModel {
  final String id;
  final String title;
  final String category;
  final String customerName;
  final String location;
  final String address;
  final int amountEarned;
  final double rating;
  final bool isToday;
  final String completedAt;

  CompletedJobModel({
    required this.id,
    required this.title,
    required this.category,
    required this.customerName,
    required this.location,
    required this.address,
    required this.amountEarned,
    required this.rating,
    required this.isToday,
    required this.completedAt,
  });

  factory CompletedJobModel.fromJson(Map<String, dynamic> json) {
    final rawAmt = json['amountEarned'] ?? json['final_price'] ?? json['estimated_price'] ?? 0;
    final int earned = rawAmt is num
        ? rawAmt.round()
        : (double.tryParse(rawAmt.toString())?.round() ?? 0);
    final rawAddr = (json['address'] ?? json['pickup_address'] ?? '').toString();
    final rawLoc = (json['location'] ?? (rawAddr.isNotEmpty ? rawAddr.split(',').first : '')).toString();
    final rawCompleted = (json['completedAt'] ?? json['updated_at'] ?? json['created_at'] ?? '').toString();
    final todayPrefix = DateTime.now().toIso8601String().substring(0, 10);
    final bool todayFlag = json['isToday'] is bool
        ? json['isToday'] as bool
        : (rawCompleted.startsWith(todayPrefix));

    return CompletedJobModel(
      id: (json['booking_reference'] ?? json['id'] ?? '').toString(),
      title: (json['service_name'] ?? json['title'] ?? 'Service Job').toString(),
      category: (json['category_name'] ?? json['category'] ?? 'General').toString(),
      customerName: (json['customer_name'] ?? json['customerName'] ?? 'Customer').toString(),
      location: rawLoc,
      address: rawAddr,
      amountEarned: earned,
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      isToday: todayFlag,
      completedAt: rawCompleted,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'customerName': customerName,
      'location': location,
      'address': address,
      'amountEarned': amountEarned,
      'rating': rating,
      'isToday': isToday,
      'completedAt': completedAt,
    };
  }
}
