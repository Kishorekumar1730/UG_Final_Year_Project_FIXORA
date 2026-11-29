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
    return CompletedJobModel(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      category: json['category'] ?? '',
      customerName: json['customerName'] ?? '',
      location: json['location'] ?? '',
      address: json['address'] ?? '',
      amountEarned: json['amountEarned'] ?? 0,
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      isToday: json['isToday'] ?? false,
      completedAt: json['completedAt'] ?? '',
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
