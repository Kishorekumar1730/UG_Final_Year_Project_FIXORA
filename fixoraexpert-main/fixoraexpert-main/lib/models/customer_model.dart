import '../core/utils/crypto_util.dart';

class CustomerModel {
  final String id;
  final String fullName;
  final String email;
  final String mobileNumber;
  final String passwordHash;
  final String address;
  final double rating;
  final String createdAt;

  CustomerModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.mobileNumber,
    required this.passwordHash,
    required this.address,
    this.rating = 5.0,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'fullName': fullName,
        'email': email,
        'mobileNumber': mobileNumber,
        'passwordHash': passwordHash,
        'address': address,
        'rating': rating,
        'createdAt': createdAt,
      };

  factory CustomerModel.fromJson(Map<String, dynamic> json) => CustomerModel(
        id: json['id'] ?? '',
        fullName: json['fullName'] ?? '',
        email: json['email'] ?? '',
        mobileNumber: json['mobileNumber'] ?? '',
        passwordHash:
            json['passwordHash'] ?? CryptoUtil.hashPassword('customer123'),
        address: json['address'] ?? '',
        rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
        createdAt: json['createdAt'] ?? DateTime.now().toIso8601String(),
      );
}
