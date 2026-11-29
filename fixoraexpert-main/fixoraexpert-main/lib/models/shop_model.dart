class ShopkeeperModel {
  final String id;
  final String name;
  final String ownerName;
  final String address;
  final String phoneNumber;
  final String distance;
  final double rating;
  final bool isAvailable;
  final List<String> deliveryOptions;

  const ShopkeeperModel({
    required this.id,
    required this.name,
    required this.ownerName,
    required this.address,
    required this.phoneNumber,
    required this.distance,
    this.rating = 4.8,
    this.isAvailable = true,
    this.deliveryOptions = const ['Pickup from Store', 'Deliver to Job Site'],
  });

  factory ShopkeeperModel.fromMap(Map<String, dynamic> map, String id) {
    return ShopkeeperModel(
      id: id,
      name: map['name'] ?? 'Local Hardware Store',
      ownerName: map['ownerName'] ?? 'Store Manager',
      address: map['address'] ?? 'Anna Nagar, Chennai',
      phoneNumber: map['phoneNumber'] ?? '+91 98401 23456',
      distance: map['distance'] ?? '1.2 km',
      rating: (map['rating'] as num?)?.toDouble() ?? 4.8,
      isAvailable: map['isAvailable'] ?? true,
      deliveryOptions: (map['deliveryOptions'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const ['Pickup from Store', 'Deliver to Job Site'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'ownerName': ownerName,
      'address': address,
      'phoneNumber': phoneNumber,
      'distance': distance,
      'rating': rating,
      'isAvailable': isAvailable,
      'deliveryOptions': deliveryOptions,
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ShopkeeperModel &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}

class ProductModel {
  final String id;
  final String name;
  final String category;
  final int price;
  final String unit;
  final bool inStock;
  final int stockCount;
  final String description;
  final String brand;
  final String iconCode;

  const ProductModel({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    this.unit = 'Piece',
    this.inStock = true,
    this.stockCount = 20,
    required this.description,
    required this.brand,
    this.iconCode = 'bolt',
  });

  factory ProductModel.fromMap(Map<String, dynamic> map, String id) {
    return ProductModel(
      id: id,
      name: map['name'] ?? 'Spare Part',
      category: map['category'] ?? 'Other',
      price: (map['price'] as num?)?.toInt() ?? 100,
      unit: map['unit'] ?? 'Piece',
      inStock: map['inStock'] ?? true,
      stockCount: (map['stockCount'] as num?)?.toInt() ?? 15,
      description: map['description'] ?? '',
      brand: map['brand'] ?? 'FIXORA Verified',
      iconCode: map['iconCode'] ?? 'build',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'category': category,
      'price': price,
      'unit': unit,
      'inStock': inStock,
      'stockCount': stockCount,
      'description': description,
      'brand': brand,
      'iconCode': iconCode,
    };
  }
}

class ProductRequestItem {
  final String productId;
  final String name;
  final int price;
  int quantity;
  final String unit;

  ProductRequestItem({
    required this.productId,
    required this.name,
    required this.price,
    required this.quantity,
    this.unit = 'Piece',
  });

  int get itemTotal => price * quantity;

  factory ProductRequestItem.fromMap(Map<String, dynamic> map) {
    return ProductRequestItem(
      productId: map['productId'] ?? '',
      name: map['name'] ?? '',
      price: (map['price'] as num?)?.toInt() ?? 0,
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      unit: map['unit'] ?? 'Piece',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'name': name,
      'price': price,
      'quantity': quantity,
      'unit': unit,
    };
  }
}

class ProductRequestModel {
  final String id;
  final String technicianId;
  final String technicianName;
  final String shopkeeperId;
  final String shopkeeperName;
  final String? jobId;
  final List<ProductRequestItem> products;
  final int totalAmount;
  final String
      status; // 'Requested', 'Accepted', 'Preparing', 'Ready / Out for Delivery', 'Completed'
  final String deliveryType;
  final DateTime createdAt;
  final String pickupOtp;
  final bool isOtpVerified;
  final DateTime? verifiedAt;

  const ProductRequestModel({
    required this.id,
    required this.technicianId,
    required this.technicianName,
    required this.shopkeeperId,
    required this.shopkeeperName,
    this.jobId,
    required this.products,
    required this.totalAmount,
    this.status = 'Requested',
    this.deliveryType = 'Pickup from Store',
    required this.createdAt,
    this.pickupOtp = '4829',
    this.isOtpVerified = false,
    this.verifiedAt,
  });

  ProductRequestModel copyWith({
    String? status,
    String? pickupOtp,
    bool? isOtpVerified,
    DateTime? verifiedAt,
  }) {
    return ProductRequestModel(
      id: id,
      technicianId: technicianId,
      technicianName: technicianName,
      shopkeeperId: shopkeeperId,
      shopkeeperName: shopkeeperName,
      jobId: jobId,
      products: products,
      totalAmount: totalAmount,
      status: status ?? this.status,
      deliveryType: deliveryType,
      createdAt: createdAt,
      pickupOtp: pickupOtp ?? this.pickupOtp,
      isOtpVerified: isOtpVerified ?? this.isOtpVerified,
      verifiedAt: verifiedAt ?? this.verifiedAt,
    );
  }

  factory ProductRequestModel.fromMap(Map<String, dynamic> map, String id) {
    return ProductRequestModel(
      id: id,
      technicianId: map['technicianId'] ?? '',
      technicianName: map['technicianName'] ?? 'Technician',
      shopkeeperId: map['shopkeeperId'] ?? '',
      shopkeeperName: map['shopkeeperName'] ?? 'Shopkeeper',
      jobId: map['jobId'],
      products: (map['products'] as List<dynamic>?)
              ?.map(
                  (e) => ProductRequestItem.fromMap(e as Map<String, dynamic>))
              .toList() ??
          [],
      totalAmount: (map['totalAmount'] as num?)?.toInt() ?? 0,
      status: map['status'] ?? 'Requested',
      deliveryType: map['deliveryType'] ?? 'Pickup from Store',
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      pickupOtp: map['pickupOtp']?.toString() ?? '4829',
      isOtpVerified: map['isOtpVerified'] == true,
      verifiedAt: map['verifiedAt'] != null
          ? DateTime.tryParse(map['verifiedAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'technicianId': technicianId,
      'technicianName': technicianName,
      'shopkeeperId': shopkeeperId,
      'shopkeeperName': shopkeeperName,
      'jobId': jobId,
      'products': products.map((p) => p.toMap()).toList(),
      'totalAmount': totalAmount,
      'status': status,
      'deliveryType': deliveryType,
      'createdAt': createdAt.toIso8601String(),
      'pickupOtp': pickupOtp,
      'isOtpVerified': isOtpVerified,
      'verifiedAt': verifiedAt?.toIso8601String(),
    };
  }
}
