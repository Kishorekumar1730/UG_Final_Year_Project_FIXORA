import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/shop_model.dart';
import 'firebase_service.dart';

class ShopService {
  static const String colProducts = 'products';
  static const String colShopkeepers = 'shopkeepers';
  static const String colProductRequests = 'product_requests';

  static final List<ShopkeeperModel> initialShopkeepers = [
    const ShopkeeperModel(
      id: 'shop_01',
      name: 'Muthu Electricals & Hardware',
      ownerName: 'Muthu Kumar',
      address: '14, 2nd Avenue, Anna Nagar, Chennai',
      phoneNumber: '+91 98401 23456',
      distance: '1.1 km',
      rating: 4.9,
      isAvailable: true,
      deliveryOptions: ['Pickup from Store', 'Deliver to Job Site (15 min)'],
    ),
    const ShopkeeperModel(
      id: 'shop_02',
      name: 'Sri Balaji AC Spares & Tools',
      ownerName: 'R. Balasubramanian',
      address: 'Shop 8, Metro Complex, Sector 48, Chennai',
      phoneNumber: '+91 94440 98765',
      distance: '1.8 km',
      rating: 4.8,
      isAvailable: true,
      deliveryOptions: ['Pickup from Store', 'Deliver to Job Site (20 min)'],
    ),
    const ShopkeeperModel(
      id: 'shop_03',
      name: 'Metro Plumbing & Sanitary Mart',
      ownerName: 'Karthik Raja',
      address: '77, 4th Main Road, Shenoy Nagar, Chennai',
      phoneNumber: '+91 97911 34567',
      distance: '2.4 km',
      rating: 4.7,
      isAvailable: true,
      deliveryOptions: ['Pickup from Store', 'Deliver to Job Site (25 min)'],
    ),
    const ShopkeeperModel(
      id: 'shop_04',
      name: 'Apex Appliance Parts & Electronics',
      ownerName: 'A. Rahman',
      address: '22, North Usman Road, T. Nagar, Chennai',
      phoneNumber: '+91 98844 56789',
      distance: '3.6 km',
      rating: 4.8,
      isAvailable: true,
      deliveryOptions: ['Pickup from Store', 'Express Courier'],
    ),
  ];

  static final List<ProductModel> initialProducts = [
    // 1. Electrical
    const ProductModel(
      id: 'prod_elec_01',
      name: 'Havells 16A Single Pole C-Curve MCB',
      category: 'Electrical',
      price: 240,
      unit: 'Piece',
      inStock: true,
      stockCount: 28,
      description:
          'Standard 16 Amp C-curve miniature circuit breaker for domestic & commercial panels.',
      brand: 'Havells',
      iconCode: 'bolt',
    ),
    const ProductModel(
      id: 'prod_elec_02',
      name: 'Finolex 2.5 sq.mm FR PVC Copper Wire (90m)',
      category: 'Electrical',
      price: 2150,
      unit: 'Roll',
      inStock: true,
      stockCount: 14,
      description:
          'Flame retardant 1100V grade pure electrolytic copper conductor wire.',
      brand: 'Finolex',
      iconCode: 'bolt',
    ),
    const ProductModel(
      id: 'prod_elec_03',
      name: 'Legrand 16A 3-Pin Combined Modular Socket',
      category: 'Electrical',
      price: 380,
      unit: 'Piece',
      inStock: true,
      stockCount: 35,
      description:
          'Heavy duty ceramic shielded modular switch & socket combo with shutter safety.',
      brand: 'Legrand',
      iconCode: 'bolt',
    ),
    const ProductModel(
      id: 'prod_elec_04',
      name: 'Schneider 32A Double Pole Isolator MCB',
      category: 'Electrical',
      price: 490,
      unit: 'Piece',
      inStock: true,
      stockCount: 19,
      description:
          'Double pole main supply disconnect isolator switch for AC / geyser DB.',
      brand: 'Schneider',
      iconCode: 'bolt',
    ),

    // 2. Plumbing
    const ProductModel(
      id: 'prod_plumb_01',
      name: 'Supreme 1-inch CPVC Pipe (3 Meters)',
      category: 'Plumbing',
      price: 360,
      unit: 'Pipe',
      inStock: true,
      stockCount: 22,
      description:
          'Chlorinated polyvinyl chloride pipe certified for hot and cold potable water distribution.',
      brand: 'Supreme',
      iconCode: 'water_drop',
    ),
    const ProductModel(
      id: 'prod_plumb_02',
      name: 'Zoloto Heavy Brass Ball Valve 1/2"',
      category: 'Plumbing',
      price: 320,
      unit: 'Piece',
      inStock: true,
      stockCount: 40,
      description:
          'Full bore chrome-plated forged brass ball valve with leak-proof PTFE seat.',
      brand: 'Zoloto',
      iconCode: 'water_drop',
    ),
    const ProductModel(
      id: 'prod_plumb_03',
      name: 'PTFE Teflon Thread Seal Tape (Pack of 5)',
      category: 'Plumbing',
      price: 90,
      unit: 'Pack',
      inStock: true,
      stockCount: 65,
      description:
          'High-density plumber teflon tape for sealing threaded metal and plastic joints.',
      brand: 'Champion',
      iconCode: 'water_drop',
    ),
    const ProductModel(
      id: 'prod_plumb_04',
      name: 'SS Flexible Waste Coupling Hose 1.5"',
      category: 'Plumbing',
      price: 180,
      unit: 'Piece',
      inStock: true,
      stockCount: 30,
      description:
          'Expandable corrugated sink and basin drain coupling with anti-odor trap.',
      brand: 'Viking',
      iconCode: 'water_drop',
    ),

    // 3. HVAC & AC
    const ProductModel(
      id: 'prod_hvac_01',
      name: 'Floron R-32 Eco Refrigerant Can (850g)',
      category: 'HVAC & AC',
      price: 980,
      unit: 'Can',
      inStock: true,
      stockCount: 16,
      description:
          'Zero ODP low GWP high purity air conditioning refrigerant gas.',
      brand: 'Floron',
      iconCode: 'ac_unit',
    ),
    const ProductModel(
      id: 'prod_hvac_02',
      name: 'Tibcon 45uF + 5% AC Run Capacitor 450V',
      category: 'HVAC & AC',
      price: 290,
      unit: 'Piece',
      inStock: true,
      stockCount: 45,
      description:
          'Metallized polypropylene heavy-duty motor run capacitor for 1.5 ton split AC outdoor units.',
      brand: 'Tibcon',
      iconCode: 'ac_unit',
    ),
    const ProductModel(
      id: 'prod_hvac_03',
      name: 'Mandovi 1/4" + 1/2" Insulated Copper Tubes (3m)',
      category: 'HVAC & AC',
      price: 1850,
      unit: 'Set',
      inStock: true,
      stockCount: 12,
      description:
          'Seamless deoxidized high residual phosphorus copper piping with thermal elastomeric sleeve.',
      brand: 'Mandovi',
      iconCode: 'ac_unit',
    ),

    // 4. Appliance Parts
    const ProductModel(
      id: 'prod_app_01',
      name: 'Universal Washing Machine Drain Pump Motor',
      category: 'Appliance Parts',
      price: 650,
      unit: 'Piece',
      inStock: true,
      stockCount: 18,
      description:
          '30W 220V magnetic synchronous pump compatible with LG, Samsung, Whirlpool top load.',
      brand: 'Hanyu OEM',
      iconCode: 'home_repair_service',
    ),
    const ProductModel(
      id: 'prod_app_02',
      name: 'Samsung Top Load V-Belt (Size 19.5)',
      category: 'Appliance Parts',
      price: 210,
      unit: 'Piece',
      inStock: true,
      stockCount: 25,
      description:
          'Heavy duty ribbed drive belt for agitator & pulsator motor coupling.',
      brand: 'Gates',
      iconCode: 'home_repair_service',
    ),
    const ProductModel(
      id: 'prod_app_03',
      name: 'Double Solenoid Water Inlet Valve 12V DC',
      category: 'Appliance Parts',
      price: 420,
      unit: 'Piece',
      inStock: true,
      stockCount: 20,
      description:
          'Dual port cold water automatic filling valve for fully automatic machines.',
      brand: 'OEM Universal',
      iconCode: 'home_repair_service',
    ),

    // 5. Tools
    const ProductModel(
      id: 'prod_tool_01',
      name: 'Mastech Digital Clamp Meter & Multimeter',
      category: 'Tools',
      price: 1450,
      unit: 'Piece',
      inStock: true,
      stockCount: 10,
      description:
          'Auto-ranging 600A AC clamp meter with frequency, continuity buzzer, and thermocouple.',
      brand: 'Mastech',
      iconCode: 'handyman',
    ),
    const ProductModel(
      id: 'prod_tool_02',
      name: 'Taparia 10-inch Heavy Duty Pipe Wrench',
      category: 'Tools',
      price: 490,
      unit: 'Piece',
      inStock: true,
      stockCount: 15,
      description:
          'Drop-forged carbon steel jaws with induction hardened precision teeth.',
      brand: 'Taparia',
      iconCode: 'handyman',
    ),

    // 6. Other
    const ProductModel(
      id: 'prod_oth_01',
      name: 'Steelgrip PVC Insulation Tape (Pack of 10)',
      category: 'Other',
      price: 140,
      unit: 'Pack',
      inStock: true,
      stockCount: 50,
      description:
          'Weatherproof high dielectric strength self-extinguishing electrical tape.',
      brand: 'Steelgrip',
      iconCode: 'category',
    ),
    const ProductModel(
      id: 'prod_oth_02',
      name: 'WD-40 Multi-Use Rust Release Spray (420ml)',
      category: 'Other',
      price: 399,
      unit: 'Can',
      inStock: true,
      stockCount: 24,
      description:
          'Penetrates seized nuts, stops squeaks, displaces moisture, and cleans grime.',
      brand: 'WD-40',
      iconCode: 'category',
    ),
  ];

  static final List<ProductRequestModel> _localRequests = [
    ProductRequestModel(
      id: 'REQ-SP-101',
      technicianId: 'FXR-1026',
      technicianName: 'Jerry',
      shopkeeperId: 'shop_01',
      shopkeeperName: 'Muthu Electricals & Hardware',
      jobId: 'REQ-0231',
      products: [
        ProductRequestItem(
          productId: 'prod_elec_03',
          name: 'Legrand 16A 3-Pin Combined Modular Socket',
          price: 380,
          quantity: 2,
        ),
        ProductRequestItem(
          productId: 'prod_oth_01',
          name: 'Steelgrip PVC Insulation Tape (Pack of 10)',
          price: 140,
          quantity: 1,
        ),
      ],
      totalAmount: 900,
      status: 'Ready / Out for Delivery',
      deliveryType: 'Deliver to Job Site (15 min)',
      createdAt: DateTime.now().subtract(const Duration(minutes: 25)),
      pickupOtp: '5842',
      isOtpVerified: false,
    ),
  ];

  static Future<List<ProductModel>> getProducts(
      {String? category, String? query}) async {
    try {
      final snap =
          await FixoraFirebaseService.firestore.collection(colProducts).get();
      if (snap.docs.isNotEmpty) {
        final list =
            snap.docs.map((d) => ProductModel.fromMap(d.data(), d.id)).toList();
        return _filterProducts(list, category, query);
      }
    } catch (e) {
      debugPrint('[ShopService] Firestore getProducts fallback to local: $e');
    }
    return _filterProducts(initialProducts, category, query);
  }

  static List<ProductModel> _filterProducts(
      List<ProductModel> list, String? category, String? query) {
    return list.where((p) {
      final matchCat = category == null ||
          category.isEmpty ||
          category.toLowerCase() == 'all' ||
          p.category.toLowerCase() == category.toLowerCase();
      final matchQuery = query == null ||
          query.isEmpty ||
          p.name.toLowerCase().contains(query.toLowerCase()) ||
          p.brand.toLowerCase().contains(query.toLowerCase()) ||
          p.description.toLowerCase().contains(query.toLowerCase());
      return matchCat && matchQuery;
    }).toList();
  }

  static Future<List<ShopkeeperModel>> getShopkeepers() async {
    try {
      final snap = await FixoraFirebaseService.firestore
          .collection(colShopkeepers)
          .get();
      if (snap.docs.isNotEmpty) {
        return snap.docs
            .map((d) => ShopkeeperModel.fromMap(d.data(), d.id))
            .toList();
      }
    } catch (e) {
      debugPrint('[ShopService] Firestore getShopkeepers fallback: $e');
    }
    return initialShopkeepers;
  }

  static Future<Map<String, dynamic>> createProductRequest(
      ProductRequestModel req) async {
    _localRequests.insert(0, req);
    try {
      await FixoraFirebaseService.firestore
          .collection(colProductRequests)
          .doc(req.id)
          .set(req.toMap());
      return {'success': true, 'requestId': req.id};
    } catch (e) {
      debugPrint(
          '[ShopService] Firestore save product request fallback to local: $e');
      return {'success': true, 'requestId': req.id, 'offline': true};
    }
  }

  static Future<List<ProductRequestModel>> getTechnicianRequests(
      String technicianId) async {
    try {
      final snap = await FixoraFirebaseService.firestore
          .collection(colProductRequests)
          .where('technicianId', isEqualTo: technicianId)
          .get();
      if (snap.docs.isNotEmpty) {
        return snap.docs
            .map((d) => ProductRequestModel.fromMap(d.data(), d.id))
            .toList();
      }
    } catch (e) {
      debugPrint('[ShopService] Firestore getTechnicianRequests fallback: $e');
    }
    return _localRequests
        .where((r) => r.technicianId == technicianId || technicianId.isEmpty)
        .toList();
  }

  static Stream<List<ProductRequestModel>> streamTechnicianRequests(
      String technicianId) {
    try {
      return FixoraFirebaseService.firestore
          .collection(colProductRequests)
          .where('technicianId', isEqualTo: technicianId)
          .snapshots()
          .map((snap) {
        if (snap.docs.isEmpty) {
          return _localRequests
              .where(
                  (r) => r.technicianId == technicianId || technicianId.isEmpty)
              .toList();
        }
        return snap.docs
            .map((d) => ProductRequestModel.fromMap(d.data(), d.id))
            .toList();
      });
    } catch (_) {
      return Stream.value(_localRequests
          .where((r) => r.technicianId == technicianId || technicianId.isEmpty)
          .toList());
    }
  }

  static Future<void> updateRequestStatus(
      String requestId, String newStatus) async {
    final idx = _localRequests.indexWhere((r) => r.id == requestId);
    if (idx != -1) {
      _localRequests[idx] = _localRequests[idx].copyWith(status: newStatus);
    }
    try {
      await FixoraFirebaseService.firestore
          .collection(colProductRequests)
          .doc(requestId)
          .update({
        'status': newStatus,
      });
    } catch (e) {
      debugPrint('[ShopService] Firestore update request status error: $e');
    }
  }

  static Future<Map<String, dynamic>> verifyHandoverOtp({
    required String requestId,
    required String enteredOtp,
  }) async {
    final idx = _localRequests.indexWhere((r) => r.id == requestId);
    if (idx == -1) {
      return {'success': false, 'message': 'Request not found'};
    }
    final req = _localRequests[idx];
    if (req.pickupOtp != enteredOtp.trim()) {
      return {
        'success': false,
        'message': 'Incorrect OTP! Please enter the 4-digit verification code.'
      };
    }

    final updated = req.copyWith(
      status: 'Completed',
      isOtpVerified: true,
      verifiedAt: DateTime.now(),
    );
    _localRequests[idx] = updated;

    try {
      await FixoraFirebaseService.firestore
          .collection(colProductRequests)
          .doc(requestId)
          .update({
        'status': 'Completed',
        'isOtpVerified': true,
        'verifiedAt': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      debugPrint('[ShopService] Firestore verify OTP note: $e');
    }

    return {'success': true, 'request': updated};
  }
}
