import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/colors.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../models/shop_model.dart';
import '../../models/job_request_model.dart';
import '../../services/shop_service.dart';
import '../../services/technician_service.dart';
import '../../services/job_service.dart';
import '../../services/app_localization.dart';

class ShopScreen extends StatefulWidget {
  final bool showBottomNav;

  const ShopScreen({super.key, this.showBottomNav = true});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'All';
  int _activeTab = 0; // 0 = Browse Parts, 1 = My Requests

  List<ProductModel> _products = [];
  List<ShopkeeperModel> _shopkeepers = [];
  List<ProductRequestModel> _myRequests = [];
  bool _isLoading = true;

  // Cart / Request basket
  final Map<String, ProductRequestItem> _cartItems = {};
  String? _selectedShopkeeperId;
  String _selectedDeliveryType = 'Deliver to Job Site';

  final List<String> _categories = [
    'All',
    'Electrical',
    'Plumbing',
    'HVAC & AC',
    'Appliance Parts',
    'Tools',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final tech = await TechnicianService.getCurrentSession();
    final techId = tech?.id ?? 'FXR-1026';

    final products = await ShopService.getProducts(
      category: _selectedCategory,
      query: _searchController.text.trim(),
    );
    final shopkeepers = await ShopService.getShopkeepers();
    final requests = await ShopService.getTechnicianRequests(techId);

    if (!mounted) return;
    setState(() {
      _products = products;
      _shopkeepers = shopkeepers;
      _myRequests = requests;
      if (_selectedShopkeeperId == null && _shopkeepers.isNotEmpty) {
        _selectedShopkeeperId = _shopkeepers.first.id;
      }
      _isLoading = false;
    });
  }

  void _onCategorySelected(String cat) {
    setState(() => _selectedCategory = cat);
    _loadData();
  }

  void _addToCart(ProductModel product) {
    setState(() {
      if (_cartItems.containsKey(product.id)) {
        _cartItems[product.id]!.quantity += 1;
      } else {
        _cartItems[product.id] = ProductRequestItem(
          productId: product.id,
          name: product.name,
          price: product.price,
          quantity: 1,
          unit: product.unit,
        );
      }
    });

    final colors = AppColors.of(context);
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: colors.cardBg,
        duration: const Duration(seconds: 2),
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: AppColors.success, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${product.name} added to request.',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: colors.textPrimary, fontWeight: FontWeight.bold),
              ),
            ),
            TextButton(
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                _showCartBottomSheet();
              },
              child: Text('VIEW BASKET'.tr(context),
                  style: TextStyle(
                      color: colors.copperGold, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  int get _cartTotal =>
      _cartItems.values.fold<int>(0, (sum, item) => sum + item.itemTotal);

  IconData _getProductIcon(String iconCode) {
    switch (iconCode) {
      case 'bolt':
        return Icons.bolt_rounded;
      case 'water_drop':
        return Icons.water_drop_rounded;
      case 'ac_unit':
        return Icons.ac_unit_rounded;
      case 'home_repair_service':
        return Icons.home_repair_service_rounded;
      case 'handyman':
        return Icons.handyman_rounded;
      default:
        return Icons.build_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top Header
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20.0, vertical: 14.0),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colors.copperGold.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(12),
                      border:
                          Border.all(color: colors.copperGold.withOpacity(0.5)),
                    ),
                    child: Icon(Icons.storefront_rounded,
                        color: colors.copperGold, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Spare Parts & Products'.tr(context),
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Order job spares from verified local shops'
                              .tr(context),
                          style: TextStyle(
                              color: colors.textSecondary, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  if (_cartItems.isNotEmpty)
                    InkWell(
                      onTap: _showCartBottomSheet,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          gradient: colors.copperGoldGradient,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: colors.copperGold.withOpacity(0.35),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.shopping_bag_outlined,
                                color: Colors.white, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              '${_cartItems.length}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Divider(color: colors.border, height: 1),

            // Tab Switch: Browse Catalog vs My Requests
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: colors.cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => setState(() => _activeTab = 0),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 8, horizontal: 8),
                          decoration: BoxDecoration(
                            color: _activeTab == 0
                                ? colors.copperGold
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Browse Parts'.tr(context),
                                maxLines: 1,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: _activeTab == 0
                                      ? Colors.white
                                      : colors.textSecondary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: () => setState(() => _activeTab = 1),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 8, horizontal: 8),
                          decoration: BoxDecoration(
                            color: _activeTab == 1
                                ? colors.copperGold
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '${"My Requests".tr(context)} (${_myRequests.length})',
                                maxLines: 1,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: _activeTab == 1
                                      ? Colors.white
                                      : colors.textSecondary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Expanded(
              child: _activeTab == 0
                  ? _buildBrowseTab(colors)
                  : _buildRequestsTab(colors),
            ),

            // Bottom Navigation Bar (if not hosted inside MainShellScreen)
            if (widget.showBottomNav) ...[
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0),
                child: BottomNavBar(currentTab: 'Shop'),
              ),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBrowseTab(ThemeColors colors) {
    return Column(
      children: [
        // Search Bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 4.0),
          child: Container(
            decoration: BoxDecoration(
              color: colors.cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.border),
            ),
            child: TextField(
              controller: _searchController,
              style: TextStyle(color: colors.textPrimary, fontSize: 13.5),
              onChanged: (_) => _loadData(),
              decoration: InputDecoration(
                hintText: 'Search products...'.tr(context),
                hintStyle: TextStyle(
                    color: colors.textSecondary.withOpacity(0.7), fontSize: 13),
                prefixIcon:
                    Icon(Icons.search, color: colors.copperGold, size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear,
                            color: colors.textSecondary, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          _loadData();
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
          ),
        ),

        // Category Horizontal Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
          child: Row(
            children: _categories.map((cat) {
              final isSel = _selectedCategory == cat;
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: ChoiceChip(
                  label: Text(cat.tr(context)),
                  selected: isSel,
                  selectedColor: colors.copperGold.withOpacity(0.25),
                  backgroundColor: colors.cardBg,
                  labelStyle: TextStyle(
                    color: isSel ? colors.copperGold : colors.textSecondary,
                    fontWeight: isSel ? FontWeight.bold : FontWeight.w600,
                    fontSize: 11.5,
                  ),
                  side: BorderSide(
                      color: isSel ? colors.copperGold : colors.border),
                  onSelected: (val) {
                    if (val) _onCategorySelected(cat);
                  },
                ),
              );
            }).toList(),
          ),
        ),

        // Product Cards Grid/List
        Expanded(
          child: _isLoading
              ? Center(
                  child: CircularProgressIndicator(color: colors.copperGold))
              : _products.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.inventory_2_outlined,
                              size: 48, color: colors.textSecondary),
                          const SizedBox(height: 12),
                          Text(
                            'No products found'.tr(context),
                            style: TextStyle(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Try selecting another category or clear search.',
                            style: TextStyle(
                                color: colors.textSecondary, fontSize: 12),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20.0, vertical: 8.0),
                      itemCount: _products.length,
                      itemBuilder: (context, index) {
                        final product = _products[index];
                        final inCart = _cartItems.containsKey(product.id);
                        final qty =
                            inCart ? _cartItems[product.id]!.quantity : 0;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            gradient: colors.cardGradient,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: inCart
                                  ? colors.copperGold.withOpacity(0.7)
                                  : colors.border,
                              width: inCart ? 1.4 : 1.1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black
                                    .withOpacity(colors.isDark ? 0.25 : 0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Product Icon/Avatar
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: colors.primaryDarkTeal
                                      .withOpacity(colors.isDark ? 0.7 : 0.2),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color:
                                          colors.copperGold.withOpacity(0.5)),
                                ),
                                child: Icon(
                                  _getProductIcon(product.iconCode),
                                  color: colors.copperGold,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),

                              // Product Details
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: colors.copperGold
                                                .withOpacity(0.15),
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            product.brand,
                                            style: TextStyle(
                                                color: colors.copperGold,
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            '• ${product.category}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                color: colors.textSecondary,
                                                fontSize: 10),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      product.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: colors.textPrimary,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      product.description,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          color: colors.textSecondary,
                                          fontSize: 11),
                                    ),
                                    const SizedBox(height: 8),

                                    // Price & Stock
                                    Wrap(
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: 8,
                                      runSpacing: 4,
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              '₹${product.price}',
                                              style: TextStyle(
                                                color: colors.copperGold,
                                                fontSize: 15,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            Text(
                                              ' / ${product.unit}',
                                              style: TextStyle(
                                                  color: colors.textSecondary,
                                                  fontSize: 11),
                                            ),
                                          ],
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: AppColors.success
                                                .withOpacity(0.15),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(Icons.check_circle,
                                                  color: AppColors.success,
                                                  size: 10),
                                              const SizedBox(width: 4),
                                              Text(
                                                'In Stock (${product.stockCount})',
                                                style: const TextStyle(
                                                    color: AppColors.success,
                                                    fontSize: 10,
                                                    fontWeight:
                                                        FontWeight.bold),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(width: 10),

                              // Add Button / Counter
                              Column(
                                children: [
                                  if (inCart)
                                    Container(
                                      decoration: BoxDecoration(
                                        color: colors.cardBg,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                            color: colors.copperGold),
                                      ),
                                      child: Column(
                                        children: [
                                          InkWell(
                                            onTap: () => _addToCart(product),
                                            child: Padding(
                                              padding: const EdgeInsets.all(4),
                                              child: Icon(Icons.add,
                                                  color: colors.copperGold,
                                                  size: 16),
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 6),
                                            child: Text(
                                              '$qty',
                                              style: TextStyle(
                                                  color: colors.textPrimary,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 12),
                                            ),
                                          ),
                                          InkWell(
                                            onTap: () {
                                              setState(() {
                                                if (_cartItems[product.id]!
                                                        .quantity >
                                                    1) {
                                                  _cartItems[product.id]!
                                                      .quantity -= 1;
                                                } else {
                                                  _cartItems.remove(product.id);
                                                }
                                              });
                                            },
                                            child: Padding(
                                              padding: const EdgeInsets.all(4),
                                              child: Icon(Icons.remove,
                                                  color: colors.textSecondary,
                                                  size: 16),
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  else
                                    ElevatedButton(
                                      onPressed: () => _addToCart(product),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: colors.copperGold,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 8),
                                        minimumSize: const Size(64, 34),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(8)),
                                      ),
                                      child: Text(
                                        'ADD'.tr(context),
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  Widget _buildRequestsTab(ThemeColors colors) {
    if (_isLoading) {
      return Center(child: CircularProgressIndicator(color: colors.copperGold));
    }
    if (_myRequests.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long_outlined,
                size: 52, color: colors.textSecondary),
            const SizedBox(height: 12),
            Text(
              'No spare requests sent yet'.tr(context),
              style: TextStyle(
                  color: colors.textPrimary, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Browse parts and place an order to nearby shopkeepers.',
              style: TextStyle(color: colors.textSecondary, fontSize: 12),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: _myRequests.length,
      itemBuilder: (context, index) {
        final req = _myRequests[index];
        return _buildRequestCard(req, colors);
      },
    );
  }

  Widget _buildRequestCard(ProductRequestModel req, ThemeColors colors) {
    final statusColor = _getStatusColor(req.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: colors.cardGradient,
        borderRadius: BorderRadius.circular(18),
        border:
            Border.all(color: colors.copperGold.withOpacity(0.5), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(colors.isDark ? 0.35 : 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Request ID & Status Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                req.id,
                style: TextStyle(
                    color: colors.copperGold,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: statusColor.withOpacity(0.6)),
                ),
                child: Text(
                  req.status,
                  style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Shopkeeper details
          Row(
            children: [
              Icon(Icons.storefront, color: colors.copperGold, size: 15),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  req.shopkeeperName,
                  style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(Icons.local_shipping_outlined,
                  color: colors.textSecondary, size: 14),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  req.deliveryType,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: colors.textSecondary, fontSize: 11.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Items summary
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colors.background,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              children: req.products.map((item) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${item.quantity}x ${item.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: colors.textPrimary, fontSize: 11.5),
                        ),
                      ),
                      Text(
                        '₹${item.itemTotal}',
                        style: TextStyle(
                            color: colors.copperGold,
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),

          // Total Payable
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total Payable'.tr(context),
                  style: TextStyle(color: colors.textSecondary, fontSize: 12)),
              Text(
                '₹${req.totalAmount}',
                style: TextStyle(
                    color: colors.copperGold,
                    fontSize: 17,
                    fontWeight: FontWeight.w800),
              ),
            ],
          ),

          // Handover OTP Section & Job Navigation
          _buildHandoverOtpSection(req, colors),
        ],
      ),
    );
  }

  Widget _buildHandoverOtpSection(
      ProductRequestModel req, ThemeColors colors) {
    final isDone = req.isOtpVerified || req.status.contains('Complete');

    if (!isDone) {
      return Container(
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.inputBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colors.copperGold, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: colors.copperGold.withOpacity(0.12),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: colors.copperGold.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.key_rounded,
                      color: colors.copperGold, size: 16),
                ),
                const SizedBox(width: 8),
                Text(
                  'HANDOVER OTP',
                  style: TextStyle(
                    color: colors.copperGold,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // 4-digit OTP Boxes
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: req.pickupOtp.split('').map((digit) {
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  width: 44,
                  height: 48,
                  decoration: BoxDecoration(
                    color: colors.cardBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: colors.copperGold, width: 1.8),
                    boxShadow: [
                      BoxShadow(
                        color: colors.copperGold.withOpacity(0.15),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      digit,
                      style: TextStyle(
                        color: colors.copperGold,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(
                'Share this 4-digit OTP with ${req.shopkeeperName} to receive your parts.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: colors.textSecondary,
                  fontSize: 11.5,
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.verified_user_rounded,
                    color: Colors.white, size: 18),
                label: const Text(
                  'VERIFY OTP & COLLECT ITEMS',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    letterSpacing: 0.5,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.copperGold,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => _openOtpVerificationModal(req),
              ),
            ),
          ],
        ),
      );
    } else {
      return Container(
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.success.withOpacity(0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.success, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.check_circle_rounded,
                    color: AppColors.success, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'OTP VERIFIED (${req.pickupOtp}) • PARTS RECEIVED',
                    style: const TextStyle(
                      color: AppColors.success,
                      fontWeight: FontWeight.w900,
                      fontSize: 12.5,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Parts handed over by ${req.shopkeeperName}. You have the items in hand!',
              style: TextStyle(color: colors.textSecondary, fontSize: 11.5),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.build_circle_rounded,
                    color: Colors.white, size: 18),
                label: const Text(
                  'GO TO JOB & INSTALL PARTS 🛠️',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12.5,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () => _proceedToJob(req),
              ),
            ),
          ],
        ),
      );
    }
  }

  void _openOtpVerificationModal(ProductRequestModel req) {
    final colors = AppColors.of(context);
    final otpController = TextEditingController();
    String? errorMessage;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (modalContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Drag Handle
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Header
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: colors.copperGold.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.storefront_rounded,
                            color: colors.copperGold, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Handover OTP Verification',
                              style: TextStyle(
                                color: colors.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Confirm item delivery from ${req.shopkeeperName}',
                              style: TextStyle(
                                color: colors.textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Item & Shop info
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.inputBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ITEMS READY FOR HANDOVER:',
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ...req.products.map(
                          (item) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    '${item.quantity}x ${item.name}',
                                    style: TextStyle(
                                        color: colors.textPrimary,
                                        fontSize: 12),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Text('₹${item.itemTotal}',
                                    style: TextStyle(
                                        color: colors.copperGold,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ),
                        const Divider(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Total Amount',
                                style: TextStyle(
                                    color: colors.textSecondary,
                                    fontSize: 12)),
                            Text('₹${req.totalAmount}',
                                style: TextStyle(
                                    color: colors.copperGold,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900)),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Display the expected OTP helper
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: colors.copperGold.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: colors.copperGold.withOpacity(0.5)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.vpn_key_rounded,
                                color: colors.copperGold, size: 16),
                            const SizedBox(width: 8),
                            Text(
                              'Your Pickup OTP: ${req.pickupOtp}',
                              style: TextStyle(
                                color: colors.copperGold,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        GestureDetector(
                          onTap: () {
                            setModalState(() {
                              otpController.text = req.pickupOtp;
                              errorMessage = null;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: colors.copperGold,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'AUTO-FILL',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // OTP Input
                  Text(
                    'ENTER 4-DIGIT HANDOVER OTP',
                    style: TextStyle(
                      color: colors.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: otpController,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 8,
                    ),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: '• • • •',
                      hintStyle: TextStyle(
                        color: colors.textSecondary.withOpacity(0.4),
                        letterSpacing: 8,
                      ),
                      filled: true,
                      fillColor: colors.inputBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: colors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: colors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            BorderSide(color: colors.copperGold, width: 2),
                      ),
                    ),
                  ),

                  if (errorMessage != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      errorMessage!,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(modalContext).pop(),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: colors.border),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            'CANCEL',
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            final input = otpController.text.trim();
                            if (input.isEmpty) {
                              setModalState(() {
                                errorMessage = 'Please enter the 4-digit OTP';
                              });
                              return;
                            }

                            final res = await ShopService.verifyHandoverOtp(
                              requestId: req.id,
                              enteredOtp: input,
                            );

                            if (res['success'] == true) {
                              HapticFeedback.heavyImpact();
                              Navigator.of(modalContext).pop();
                              _loadData();
                              _showHandoverSuccessDialog(req);
                            } else {
                              setModalState(() {
                                errorMessage = res['message'] ??
                                    'Incorrect OTP! Please check code.';
                              });
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colors.copperGold,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'CONFIRM OTP',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showHandoverSuccessDialog(ProductRequestModel req) {
    final colors = AppColors.of(context);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: colors.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppColors.success, width: 1.8),
          ),
          title: Row(
            children: const [
              Icon(Icons.check_circle_rounded,
                  color: AppColors.success, size: 28),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'PARTS RECEIVED & VERIFIED!',
                  style: TextStyle(
                    color: AppColors.success,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Handover OTP ${req.pickupOtp} verified successfully! Shopkeeper ${req.shopkeeperName} has handed over all spare parts.',
                style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.inputBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'READY TO INSTALL AT JOB SITE:',
                      style: TextStyle(
                        color: colors.copperGold,
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 4),
                    ...req.products.map(
                      (p) => Text(
                        '• ${p.quantity}x ${p.name}',
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(
                'STAY IN SHOP',
                style: TextStyle(color: colors.textSecondary),
              ),
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.build_circle_rounded,
                  color: Colors.white, size: 18),
              label: const Text(
                'GO TO JOB & INSTALL PARTS',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.success,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () {
                Navigator.of(ctx).pop();
                _proceedToJob(req);
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _proceedToJob(ProductRequestModel req) async {
    final colors = AppColors.of(context);
    try {
      final allJobs = await JobService.getAllJobRequests();
      JobRequestModel? targetJob;
      if (req.jobId != null && req.jobId!.isNotEmpty) {
        targetJob = allJobs.cast<JobRequestModel?>().firstWhere(
              (j) => j?.id == req.jobId,
              orElse: () => null,
            );
      }
      targetJob ??= allJobs.isNotEmpty ? allJobs.first : null;

      if (!mounted) return;

      if (targetJob != null) {
        Navigator.of(context).pushNamed(
          '/active_diagnostics',
          arguments: targetJob,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: colors.cardBg,
            content: Text(
              'Parts ready! No active job found to attach.',
              style: TextStyle(color: colors.textPrimary),
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('[ShopScreen] Proceed to job note: $e');
    }
  }

  Color _getStatusColor(String status) {
    if (status.contains('Complete')) {
      return AppColors.success;
    }
    if (status.contains('Ready') || status.contains('Delivery')) {
      return const Color(0xFF38BDF8);
    }
    if (status.contains('Prep') || status.contains('Accept')) {
      return const Color(0xFFF59E0B);
    }
    return const Color(0xFF94A3B8);
  }

  // ---------------------------------------------------------------------------
  // Request / Cart Bottom Sheet
  // ---------------------------------------------------------------------------
  void _showCartBottomSheet() {
    final colors = AppColors.of(context);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: const EdgeInsets.all(20),
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.85,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Modal Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.shopping_bag_outlined,
                              color: colors.copperGold, size: 22),
                          const SizedBox(width: 8),
                          Text(
                            'Parts Request Basket'.tr(context),
                            style: TextStyle(
                                color: colors.textPrimary,
                                fontSize: 17,
                                fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: colors.textSecondary),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                  Divider(color: colors.border),

                  // Cart Items List
                  Flexible(
                    child: _cartItems.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 30),
                            child: Center(
                              child: Text('Your basket is empty.',
                                  style:
                                      TextStyle(color: colors.textSecondary)),
                            ),
                          )
                        : ListView(
                            shrinkWrap: true,
                            children: _cartItems.values.map((item) {
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: colors.background,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: colors.border),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.name,
                                            style: TextStyle(
                                                color: colors.textPrimary,
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.bold),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '₹${item.price} x ${item.quantity} = ₹${item.itemTotal}',
                                            style: TextStyle(
                                                color: colors.copperGold,
                                                fontSize: 11),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        IconButton(
                                          icon: Icon(
                                              Icons.remove_circle_outline,
                                              color: colors.textSecondary,
                                              size: 20),
                                          onPressed: () {
                                            setModalState(() {
                                              if (item.quantity > 1) {
                                                item.quantity -= 1;
                                              } else {
                                                _cartItems
                                                    .remove(item.productId);
                                              }
                                            });
                                            setState(() {});
                                          },
                                        ),
                                        Text('${item.quantity}',
                                            style: TextStyle(
                                                color: colors.textPrimary,
                                                fontWeight: FontWeight.bold)),
                                        IconButton(
                                          icon: Icon(Icons.add_circle_outline,
                                              color: colors.copperGold,
                                              size: 20),
                                          onPressed: () {
                                            setModalState(() {
                                              item.quantity += 1;
                                            });
                                            setState(() {});
                                          },
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                  ),

                  const SizedBox(height: 12),

                  // Select Nearby Shopkeeper
                  Text('Select Shopkeeper / Store'.tr(context),
                      style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: colors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colors.border),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: Builder(
                        builder: (context) {
                          final currentShopkeeperId = _shopkeepers
                                  .any((s) => s.id == _selectedShopkeeperId)
                              ? _selectedShopkeeperId
                              : (_shopkeepers.isNotEmpty
                                  ? _shopkeepers.first.id
                                  : null);

                          return DropdownButton<String>(
                            value: currentShopkeeperId,
                            isExpanded: true,
                            dropdownColor: colors.cardBg,
                            icon: Icon(Icons.arrow_drop_down,
                                color: colors.copperGold),
                            style: TextStyle(
                                color: colors.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600),
                            items: _shopkeepers.map((s) {
                              return DropdownMenuItem<String>(
                                value: s.id,
                                child: Text('${s.name} (${s.distance})'),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setModalState(
                                    () => _selectedShopkeeperId = val);
                                setState(() => _selectedShopkeeperId = val);
                              }
                            },
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Delivery Mode Toggle
                  Text('Fulfillment Preference'.tr(context),
                      style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: Text('Deliver to Job Site'.tr(context)),
                          selected:
                              _selectedDeliveryType == 'Deliver to Job Site',
                          selectedColor: colors.copperGold.withOpacity(0.25),
                          backgroundColor: colors.background,
                          labelStyle: TextStyle(
                            color:
                                _selectedDeliveryType == 'Deliver to Job Site'
                                    ? colors.copperGold
                                    : colors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                          side: BorderSide(
                              color:
                                  _selectedDeliveryType == 'Deliver to Job Site'
                                      ? colors.copperGold
                                      : colors.border),
                          onSelected: (_) {
                            setModalState(() =>
                                _selectedDeliveryType = 'Deliver to Job Site');
                            setState(() =>
                                _selectedDeliveryType = 'Deliver to Job Site');
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: Text('Pickup from Store'.tr(context)),
                          selected:
                              _selectedDeliveryType == 'Pickup from Store',
                          selectedColor: colors.copperGold.withOpacity(0.25),
                          backgroundColor: colors.background,
                          labelStyle: TextStyle(
                            color: _selectedDeliveryType == 'Pickup from Store'
                                ? colors.copperGold
                                : colors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                          side: BorderSide(
                              color:
                                  _selectedDeliveryType == 'Pickup from Store'
                                      ? colors.copperGold
                                      : colors.border),
                          onSelected: (_) {
                            setModalState(() =>
                                _selectedDeliveryType = 'Pickup from Store');
                            setState(() =>
                                _selectedDeliveryType = 'Pickup from Store');
                          },
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),
                  Divider(color: colors.border),

                  // Summary & Submit Button
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Est. Total'.tr(context),
                              style: TextStyle(
                                  color: colors.textSecondary, fontSize: 11)),
                          Text('₹$_cartTotal',
                              style: TextStyle(
                                  color: colors.copperGold,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800)),
                        ],
                      ),
                      ElevatedButton(
                        onPressed: _cartItems.isEmpty
                            ? null
                            : () => _submitProductRequest(ctx),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colors.copperGold,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text(
                          'SEND REQUEST'.tr(context),
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _submitProductRequest(BuildContext sheetContext) async {
    final tech = await TechnicianService.getCurrentSession();
    final newId = 'REQ-SP-${DateTime.now().millisecondsSinceEpoch % 10000}';

    final selectedShopkeeper = _shopkeepers.firstWhere(
      (s) => s.id == _selectedShopkeeperId,
      orElse: () => _shopkeepers.isNotEmpty
          ? _shopkeepers.first
          : const ShopkeeperModel(
              id: 'shop_01',
              name: 'Muthu Electricals & Hardware',
              ownerName: 'Store Manager',
              address: 'Anna Nagar',
              phoneNumber: '+91 98401 23456',
              distance: '1.2 km',
            ),
    );

    final randomOtp = (1000 + Random().nextInt(9000)).toString();

    final request = ProductRequestModel(
      id: newId,
      technicianId: tech?.id ?? 'FXR-1026',
      technicianName: tech?.fullName ?? 'Jerry',
      shopkeeperId: selectedShopkeeper.id,
      shopkeeperName: selectedShopkeeper.name,
      jobId: 'REQ-0231',
      products: _cartItems.values.toList(),
      totalAmount: _cartTotal,
      status: 'Requested',
      deliveryType: _selectedDeliveryType,
      createdAt: DateTime.now(),
      pickupOtp: randomOtp,
      isOtpVerified: false,
    );

    await ShopService.createProductRequest(request);

    if (sheetContext.mounted) {
      Navigator.of(sheetContext).pop();
    }

    setState(() {
      _cartItems.clear();
      _activeTab = 1; // switch to requests tab to track progress
    });
    _loadData();

    if (mounted) {
      final colors = AppColors.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: colors.cardBg,
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: AppColors.success),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Order sent to ${selectedShopkeeper.name}! Handover OTP: $randomOtp (Share with shopkeeper to receive parts)'
                      .tr(context),
                  style: TextStyle(
                      color: colors.textPrimary, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }
}
