import 'package:fine_foods/SALES/billing/controller/billing_controller.dart';
import 'package:fine_foods/SALES/billing/models/queued_bill_model.dart';
import 'package:fine_foods/ADMIN/Bills/billing_list_controller.dart';
import 'package:fine_foods/home/printer_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:fine_foods/ADMIN/invoice_generator/product_models.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'dart:developer' as developer;
import 'package:fine_foods/appcolor.dart';
import 'package:fine_foods/services/app_settings_controller.dart';
import 'package:printing/printing.dart';
import 'package:shimmer/shimmer.dart';

class BillingScreen extends StatelessWidget {
  final controller = Get.put(BillingController());
  final controllerlist = Get.put(BillListController());
  final AppSettingsController appSettings = Get.find<AppSettingsController>();

  BillingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isLargeScreen = MediaQuery.of(context).size.width > 800;

    return Scaffold(
      backgroundColor: AppColor.background,
      appBar: _buildAppBar(context),
      body: Row(
        children: [
          _buildProductsArea(context),
          if (isLargeScreen) _buildCartSidebar(),
        ],
      ),
      floatingActionButton: !isLargeScreen ? _buildFAB(context) : null,
    );
  }

  AppBar _buildAppBar(BuildContext context) => AppBar(
    elevation: 0,
    backgroundColor: AppColor.background,
    title: const Text(
      "Sales",
      style: TextStyle(
        fontWeight: FontWeight.w600,
        color: AppColor.textPrimary,
      ),
    ),
    foregroundColor: AppColor.textPrimary,
    actions: [
      Obx(
        () => appSettings.isQuickBillEnabled.value
            ? IconButton(
                onPressed: () => _showAddQuickItemDialog(context),
                icon: const Icon(Icons.flash_on, color: AppColor.primary),
                tooltip: 'Add Quick Item',
              )
            : const SizedBox.shrink(),
      ),
      Obx(
        () => Stack(
          children: [
            IconButton(
              onPressed: () => _showQueueSheet(context),
              icon: const Icon(
                Icons.pause_circle_outline,
                color: AppColor.textPrimary,
              ),
              tooltip: 'Held Bills Queue',
            ),
            if (controller.queuedBills.isNotEmpty)
              Positioned(
                right: 6,
                top: -2,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orange[800],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${controller.queuedBills.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      Obx(
        () => Stack(
          children: [
            IconButton(
              onPressed: () => _showCartSheet(context),
              icon: const Icon(
                Icons.shopping_cart_outlined,
                color: AppColor.textPrimary,
              ),
            ),
            if (controller.selectedProducts.isNotEmpty)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${controller.selectedProducts.length}',
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );

  Widget _buildProductsArea(BuildContext context) => Expanded(
    flex: 3,
    child: Column(
      children: [
        _buildSearchBar(context),
        Expanded(
          child: Obx(() {
            if (controller.isLoading.value || controller.isSearching.value) {
              return _buildShimmerGrid();
            }

            if (controller.filteredProducts.isEmpty) {
              final query = controller.searchQuery.value.trim();
              return RefreshIndicator(
                onRefresh: () => controller.fetchProducts(refresh: true),
                color: AppColor.primary,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    const SizedBox(height: 80),
                    const Center(
                      child: Icon(
                        Icons.inventory_2_outlined,
                        size: 64,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Text(
                        query.isNotEmpty
                            ? 'No inventory products matching "$query"'
                            : 'No products found',
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.grey,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    if (query.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Center(
                        child: OutlinedButton.icon(
                          onPressed: controller.clearSearch,
                          icon: const Icon(Icons.restart_alt, size: 18),
                          label: const Text('Reset Search'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColor.primary,
                            side: const BorderSide(color: AppColor.primary),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                    Obx(() {
                      if (!appSettings.isQuickBillEnabled.value) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 20),
                        child: Center(
                          child: ElevatedButton.icon(
                            onPressed: () => _showAddQuickItemDialog(
                              context,
                              initialName: query,
                            ),
                            icon: const Icon(Icons.flash_on, size: 20),
                            label: Text(
                              query.isNotEmpty
                                  ? 'Add "$query" as Quick Item'
                                  : 'Add Quick / Custom Item',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColor.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: () => controller.fetchProducts(refresh: true),
              color: AppColor.primary,
              child: GridView.builder(
                controller: controller.scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 350,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  mainAxisExtent: 260,
                ),
                itemCount:
                    controller.filteredProducts.length +
                    (controller.isFetchingMore.value ? 4 : 0),
                itemBuilder: (context, index) {
                  if (index >= controller.filteredProducts.length) {
                    return _buildSkeletonCard();
                  }
                  return _buildProductCard(controller.filteredProducts[index]);
                },
              ),
            );
          }),
        ),
      ],
    ),
  );

  Widget _buildShimmerGrid() {
    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 350,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        mainAxisExtent: 260,
      ),
      itemCount: 8,
      itemBuilder: (context, index) => _buildSkeletonCard(),
    );
  }

  Widget _buildSkeletonCard() {
    return Shimmer.fromColors(
      baseColor: AppColor.surface,
      highlightColor: Colors.grey[700]!,
      child: Container(
        decoration: BoxDecoration(
          color: AppColor.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColor.textSecondary.withValues(alpha: 0.1),
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 60,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColor.surface,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              height: 16,
              width: 120,
              decoration: BoxDecoration(
                color: AppColor.surface,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  height: 16,
                  width: 60,
                  decoration: BoxDecoration(
                    color: AppColor.surface,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Container(
                  height: 24,
                  width: 60,
                  decoration: BoxDecoration(
                    color: AppColor.surface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              height: 40,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColor.surface,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
    child: Row(
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: AppColor.surface,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                ),
              ],
            ),
            child: Obx(
              () => TextField(
                controller: controller.searchController,
                onChanged: controller.searchProducts,
                decoration: InputDecoration(
                  hintText: 'Search products by name or product ID...',
                  prefixIcon: const Icon(Icons.search, color: AppColor.primary),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (controller.isSearching.value)
                        const Padding(
                          padding: EdgeInsets.all(12.0),
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColor.primary,
                            ),
                          ),
                        ),
                      if (controller.searchQuery.value.isNotEmpty ||
                          controller.searchController.text.isNotEmpty)
                        IconButton(
                          icon: const Icon(
                            Icons.clear,
                            color: Colors.grey,
                            size: 20,
                          ),
                          tooltip: 'Reset search',
                          onPressed: controller.clearSearch,
                        ),
                    ],
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.all(16),
                ),
              ),
            ),
          ),
        ),
        Obx(() {
          if (controller.searchQuery.value.trim().isNotEmpty) {
            return Padding(
              padding: const EdgeInsets.only(left: 8.0),
              child: OutlinedButton.icon(
                onPressed: controller.clearSearch,
                icon: const Icon(Icons.restart_alt, size: 18),
                label: const Text('Reset'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColor.primary,
                  side: const BorderSide(color: AppColor.primary),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            );
          }
          return const SizedBox.shrink();
        }),
        Obx(() {
          if (!appSettings.isQuickBillEnabled.value) {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: const EdgeInsets.only(left: 12),
            child: ElevatedButton.icon(
              onPressed: () => _showAddQuickItemDialog(
                context,
                initialName: controller.searchQuery.value.trim(),
              ),
              icon: const Icon(Icons.flash_on, size: 18),
              label: const Text('+ Quick Item'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          );
        }),
      ],
    ),
  );

  Widget _buildProductCard(Product product) => Obx(() {
    final isSelected = controller.getSelectedQuantity(product) > 0;
    final availableStock = controller.getAvailableStock(product);
    final isUnlimited = product.isUnlimitedStock;
    final isOutOfStock = !isUnlimited && availableStock <= 0;
    final quantity = controller.getSelectedQuantity(product);
    final queuedQty = controller.getQueuedQuantity(product.id);

    return Container(
      decoration: BoxDecoration(
        color: AppColor.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected
              ? AppColor.primary
              : AppColor.textSecondary.withValues(alpha: 0.2),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: isOutOfStock ? null : () => controller.increaseQuantity(product),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 60,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: isOutOfStock
                      ? Colors.grey.withValues(alpha: 0.3)
                      : AppColor.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.inventory_2_outlined,
                  size: 32,
                  color: isOutOfStock ? Colors.grey : AppColor.primary,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                product.name,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                  color: isOutOfStock
                      ? AppColor.textSecondary
                      : AppColor.textPrimary,
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '₹${product.price.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isOutOfStock
                            ? AppColor.textSecondary
                            : AppColor.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isUnlimited
                          ? AppColor.primary.withValues(alpha: 0.14)
                          : (isOutOfStock
                                ? Colors.red.withValues(alpha: 0.1)
                                : (queuedQty > 0
                                      ? Colors.orange.withValues(alpha: 0.15)
                                      : Colors.green.withValues(alpha: 0.1))),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      isUnlimited
                          ? '∞ Unlimited'
                          : (isOutOfStock
                                ? (queuedQty > 0
                                      ? 'Out of Stock ($queuedQty on hold)'
                                      : 'Out of Stock')
                                : (queuedQty > 0
                                      ? 'Stock: $availableStock ($queuedQty held)'
                                      : 'Stock: $availableStock')),
                      style: TextStyle(
                        fontSize: 12,
                        color: isUnlimited
                            ? AppColor.primary
                            : (isOutOfStock
                                  ? Colors.red
                                  : (queuedQty > 0
                                        ? Colors.orange[800]
                                        : Colors.green)),
                        fontWeight: isUnlimited || queuedQty > 0
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (!isOutOfStock || isSelected)
                isSelected
                    ? Row(
                        children: [
                          IconButton(
                            onPressed: () =>
                                controller.decreaseQuantity(product),
                            icon: const Icon(Icons.remove_circle_outline),
                            color: Colors.red,
                          ),
                          Expanded(
                            child: Text(
                              '$quantity',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () =>
                                controller.increaseQuantity(product),
                            icon: const Icon(Icons.add_circle_outline),
                            color: AppColor.primary,
                          ),
                        ],
                      )
                    : SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: isOutOfStock
                              ? null
                              : () => controller.increaseQuantity(product),
                          icon: const Icon(Icons.add_shopping_cart),
                          label: Text(isOutOfStock ? 'Out of Stock' : 'Add'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isOutOfStock
                                ? Colors.grey
                                : AppColor.primary,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: Colors.grey.withValues(
                              alpha: 0.3,
                            ),
                            disabledForegroundColor: Colors.grey,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
            ],
          ),
        ),
      ),
    );
  });

  Widget _buildCartSidebar() => Expanded(
    flex: 2,
    child: Container(
      decoration: BoxDecoration(
        color: AppColor.surface,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 10),
        ],
      ),
      child: _buildCartContent(),
    ),
  );

  Widget _buildCartContent() => Column(
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(color: AppColor.primary),
        child: Row(
          children: [
            const Icon(Icons.shopping_cart, color: Colors.white),
            const SizedBox(width: 10),
            const Text(
              'Shopping Cart',
              style: TextStyle(
                color: AppColor.textOnPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            Obx(() {
              if (controller.selectedProducts.isNotEmpty) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: Colors.white.withValues(alpha: 0.18),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () {
                        Get.defaultDialog(
                          title: 'Reset Sale?',
                          middleText:
                              'Are you sure you want to reset and clear this active sale?',
                          textConfirm: 'Reset',
                          textCancel: 'Cancel',
                          confirmTextColor: Colors.white,
                          buttonColor: Colors.red,
                          onConfirm: () {
                            controller.resetSales();
                            Get.back();
                          },
                        );
                      },
                      icon: const Icon(
                        Icons.restart_alt,
                        size: 16,
                        color: Colors.white,
                      ),
                      label: const Text(
                        'Reset Sale',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${controller.selectedProducts.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                );
              }
              return const SizedBox.shrink();
            }),
          ],
        ),
      ),
      Expanded(
        child: Obx(
          () => controller.selectedProducts.isEmpty
              ? const Center(
                  child: Text(
                    'Cart is empty',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: controller.selectedProducts.length,
                        itemBuilder: (context, index) {
                          final productId = controller.selectedProducts.keys
                              .elementAt(index);
                          final product = controller.getProductById(productId);
                          final quantity =
                              controller.selectedProducts[productId]!;
                          if (product == null) {
                            return _buildMissingCartItem(productId, quantity);
                          }
                          return _buildCartItem(product, quantity);
                        },
                      ),
                    ),
                    _buildCheckoutSection(),
                  ],
                ),
        ),
      ),
    ],
  );

  Widget _buildCartItem(Product product, int quantity) {
    final isQuickItem = product.id.startsWith('quick_');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColor.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isQuickItem
              ? Colors.amber.withValues(alpha: 0.4)
              : AppColor.textSecondary.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: isQuickItem
                  ? Colors.amber.withValues(alpha: 0.15)
                  : AppColor.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              isQuickItem ? Icons.flash_on : Icons.inventory_2_outlined,
              color: isQuickItem ? Colors.amber[700] : AppColor.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        product.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                        maxLines: 2,
                      ),
                    ),
                    if (isQuickItem)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'Quick Item',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.amber[700],
                          ),
                        ),
                      ),
                  ],
                ),
                Text(
                  '₹${product.price.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColor.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: () => controller.decreaseQuantity(product),
                icon: const Icon(Icons.remove_circle_outline),
                color: Colors.red,
              ),
              Text(
                '$quantity',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              IconButton(
                onPressed: () => controller.increaseQuantity(product),
                icon: const Icon(Icons.add_circle_outline),
                color: AppColor.primary,
              ),
            ],
          ),
          const SizedBox(width: 8),
          Text(
            '₹${(controller.getCustomPrice(product) * quantity).toStringAsFixed(2)}',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColor.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMissingCartItem(String productId, int quantity) {
    final customPrice = controller.customPrices[productId] ?? 0.0;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColor.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.warning_amber_rounded, color: Colors.red),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Item #$productId',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColor.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '₹${customPrice.toStringAsFixed(2)} x $quantity',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColor.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {
              controller.selectedProducts.remove(productId);
              controller.customPrices.remove(productId);
            },
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            tooltip: 'Remove Item',
          ),
        ],
      ),
    );
  }

  Widget _buildCheckoutSection() => Container(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
    decoration: BoxDecoration(
      color: AppColor.background,
      border: Border(
        top: BorderSide(color: AppColor.textSecondary.withValues(alpha: 0.2)),
      ),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Compact Total Display First (Always Visible)
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColor.surface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total:',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Obx(
                () => Text(
                  '₹${controller.calculateTotal().toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColor.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Collapsible Advanced Options
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 8),
          title: const Text(
            'Payment & Details',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
          ),
          subtitle: Obx(() {
            final type = controller.selectedPaymentType.value;
            final method = controller.paymentMethod.value;
            return Text(
              type == 'Split' ? 'Split Payment' : '$type • $method',
              style: TextStyle(fontSize: 14, color: AppColor.textSecondary),
            );
          }),
          children: [
            // Discount
            TextFormField(
              controller: controller.discountController,
              onChanged: (v) => controller.customerDiscount.value = v,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Discount (₹)',
                prefixIcon: const Icon(Icons.discount_outlined, size: 20),
                suffixIcon: controller.discountController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          controller.discountController.clear();
                          controller.customerDiscount.value = '';
                        },
                      )
                    : null,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Customer Details (Compact Inline)
            Row(
              children: [
                Expanded(
                  child: Obx(() {
                    // Rebuild Autocomplete with a fresh key when cart is cleared
                    final key = controller.autocompleteKey.value;
                    return Autocomplete<Map<String, dynamic>>(
                      key: ValueKey(key),
                      initialValue: TextEditingValue(
                        text: controller.customerPhone.text,
                      ),
                      optionsBuilder: (TextEditingValue textEditingValue) {
                        if (textEditingValue.text.length < 3) {
                          return const Iterable<Map<String, dynamic>>.empty();
                        }
                        return controller.allCustomers.where((customer) {
                          final phone = customer['phone'] as String? ?? '';
                          return phone.contains(textEditingValue.text);
                        });
                      },
                      displayStringForOption: (option) => option['phone'] ?? '',
                      onSelected: (Map<String, dynamic> selection) {
                        controller.customerPhone.text =
                            selection['phone'] ?? '';
                        controller.applySelectedCustomer(selection);
                      },
                      fieldViewBuilder:
                          (
                            context,
                            textEditingController,
                            focusNode,
                            onFieldSubmitted,
                          ) {
                            // Sync the Autocomplete's controller with the billing controller
                            controller.customerPhone = textEditingController;

                            return TextField(
                              controller: textEditingController,
                              focusNode: focusNode,
                              keyboardType: TextInputType.phone,
                              decoration: InputDecoration(
                                labelText: 'Phone (Autocomplete)',
                                prefixIcon: const Icon(
                                  Icons.phone_outlined,
                                  size: 18,
                                ),
                                suffixIcon: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.clear,
                                        size: 18,
                                        color: Colors.grey,
                                      ),
                                      onPressed: () {
                                        textEditingController.clear();
                                        controller.applySelectedCustomer(null);
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.search,
                                        size: 18,
                                        color: AppColor.primary,
                                      ),
                                      onPressed: () {
                                        controller.searchCustomerByPhone(
                                          textEditingController.text,
                                        );
                                      },
                                    ),
                                  ],
                                ),
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            );
                          },
                      optionsViewBuilder: (context, onSelected, options) {
                        return Align(
                          alignment: Alignment.topLeft,
                          child: Material(
                            elevation: 4.0,
                            borderRadius: BorderRadius.circular(8),
                            color: AppColor.surface,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                maxHeight: 200,
                                maxWidth: 250,
                              ),
                              child: ListView.builder(
                                padding: EdgeInsets.zero,
                                shrinkWrap: true,
                                itemCount: options.length,
                                itemBuilder: (BuildContext context, int index) {
                                  final option = options.elementAt(index);
                                  return ListTile(
                                    title: Text(
                                      option['phone'] ?? '',
                                      style: const TextStyle(
                                        color: AppColor.textPrimary,
                                      ),
                                    ),
                                    subtitle: Text(
                                      option['name'] ?? '',
                                      style: const TextStyle(
                                        color: AppColor.textSecondary,
                                      ),
                                    ),
                                    onTap: () {
                                      onSelected(option);
                                    },
                                  );
                                },
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  }),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: controller.customerName,
                    decoration: InputDecoration(
                      labelText: 'Name',
                      prefixIcon: const Icon(Icons.person_outline, size: 18),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Obx(() {
              if (controller.cardTierUsed.value != null &&
                  controller.cardDiscountPercent.value > 0) {
                // final isCustom = controller.cardTierUsed.value?.toLowerCase() == 'custom';
                final label = 'Custom Discount Applied';
                return Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                );
              }
              return const SizedBox.shrink();
            }),
            const SizedBox(height: 16),

            // Payment Method & Type (Compact Cards)
            Obx(() {
              final isSplit = controller.selectedPaymentType.value == 'Split';
              return Column(
                children: [
                  // Payment Type
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'Full', label: Text('Full')),
                      ButtonSegment(value: 'Split', label: Text('Split')),
                    ],
                    selected: {controller.selectedPaymentType.value},
                    onSelectionChanged: (set) {
                      final val = set.first;
                      controller.selectedPaymentType.value = val;
                      if (val == 'Full') {
                        controller.paymentMethod.value = 'Cash';
                        controller.cashReceived.value = controller
                            .calculateTotal()
                            .toStringAsFixed(2);
                        controller.onlineReceived.value = '0';
                        controller.cashAmountController.clear();
                        controller.onlineAmountController.clear();
                      } else {
                        controller.cashReceived.value = '';
                        controller.onlineReceived.value = '';
                        controller.cashAmountController.clear();
                        controller.onlineAmountController.clear();
                      }
                    },
                  ),
                  const SizedBox(height: 12),

                  if (!isSplit)
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'Cash', label: Text('Cash')),
                        ButtonSegment(value: 'Online', label: Text('Online')),
                      ],
                      selected: {controller.paymentMethod.value},
                      onSelectionChanged: (set) =>
                          controller.paymentMethod.value = set.first,
                    ),

                  if (isSplit) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: controller.cashAmountController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Cash',
                              prefixIcon: const Icon(Icons.money, size: 18),
                              isDense: true,
                            ),
                            onChanged: (v) => controller.cashReceived.value = v,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: controller.onlineAmountController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Online',
                              prefixIcon: const Icon(Icons.qr_code, size: 18),
                              isDense: true,
                            ),
                            onChanged: (v) =>
                                controller.onlineReceived.value = v,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Obx(() {
                      final cash =
                          double.tryParse(controller.cashReceived.value) ?? 0;
                      final online =
                          double.tryParse(controller.onlineReceived.value) ?? 0;
                      final total = controller.calculateTotal();
                      final received = cash + online;
                      return Text(
                        'Received: ₹${received.toStringAsFixed(2)} / ₹${total.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: received >= total
                              ? AppColor.success
                              : AppColor.error,
                        ),
                      );
                    }),
                  ],
                ],
              );
            }),
          ],
        ),
        const SizedBox(height: 12),

        // Action Buttons: Hold Bill & Generate Invoice
        Row(
          children: [
            Expanded(
              flex: 1,
              child: Obx(
                () => OutlinedButton.icon(
                  onPressed:
                      controller.selectedProducts.isEmpty ||
                          controller.isProcessingQueue.value
                      ? null
                      : _promptHoldBill,
                  icon: const Icon(Icons.pause_circle_outline, size: 18),
                  label: const Text(
                    'Hold',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.orange[800],
                    disabledForegroundColor: Colors.grey,
                    side: BorderSide(
                      color:
                          controller.selectedProducts.isEmpty ||
                              controller.isProcessingQueue.value
                          ? Colors.grey.withValues(alpha: 0.3)
                          : Colors.orange,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: Obx(() {
                final isCartEmpty = controller.selectedProducts.isEmpty;
                final isLoading = controller.isLoading.value;
                return ElevatedButton.icon(
                  onPressed: (isCartEmpty || isLoading)
                      ? null
                      : _generateInvoice,
                  icon: isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.receipt_long),
                  label: Text(
                    isLoading ? 'Generating...' : 'Generate Invoice',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ],
    ),
  );

  Widget? _buildFAB(BuildContext context) => Obx(
    () => controller.selectedProducts.isNotEmpty
        ? FloatingActionButton.extended(
            onPressed: () => _showCartSheet(context),
            backgroundColor: AppColor.primary,
            icon: const Icon(Icons.shopping_cart, color: AppColor.background),
            label: Text(
              'Cart (${controller.selectedProducts.length})',
              style: TextStyle(color: AppColor.background),
            ),
          )
        : const SizedBox.shrink(),
  );

  void _showCartSheet(BuildContext context) => Get.bottomSheet(
    DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize: 0.9,
      minChildSize: 0.5,
      builder: (context, scrollController) => Container(
        decoration: const BoxDecoration(
          color: AppColor.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 8),
              height: 4,
              width: 40,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(child: _buildCartContent()),
          ],
        ),
      ),
    ),
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
  );

  Future<void> _generateInvoice() async {
    if (controller.isLoading.value) {
      developer.log(
        '[GenerateInvoice] Ignored duplicate click: already generating.',
      );
      return;
    }
    developer.log(
      '[GenerateInvoice] 1. Generate Invoice button clicked. Calling controller.createBill()...',
    );
    try {
      final billData = await controller.createBill();
      if (billData == null) {
        developer.log(
          '[GenerateInvoice] createBill() returned null. Aborting.',
        );
        return;
      }

      developer.log(
        '[GenerateInvoice] 2. Bill created successfully. InvoiceNumber: ${billData['invoiceNumber']}',
      );

      developer.log(
        '[GenerateInvoice] 3. Loading Roboto font from assets/fonts/Roboto-Regular.ttf...',
      );
      final fontData = await rootBundle.load('assets/fonts/Roboto-Regular.ttf');
      final robotoFont = pw.Font.ttf(fontData);

      pw.Font poppinsBoldFont;
      try {
        poppinsBoldFont = await PdfGoogleFonts.poppinsBold();
      } catch (e) {
        developer.log(
          '[GenerateInvoice] Failed to load Poppins font: $e. Falling back to Roboto.',
        );
        poppinsBoldFont = robotoFont;
      }

      developer.log(
        '[GenerateInvoice] 4. Building PDF document and adding page...',
      );
      final pdf = pw.Document();
      pdf.addPage(
        pw.Page(
          pageFormat: const PdfPageFormat(
            80 * PdfPageFormat.mm,
            250 * PdfPageFormat.mm,
            marginAll: 5 * PdfPageFormat.mm,
          ),
          build: (context) {
            developer.log(
              '[GenerateInvoice] 4a. Rendering PDF content callback...',
            );
            return _buildPDFContent(
              billData,
              robotoFont,
              totalFont: poppinsBoldFont,
            );
          },
        ),
      );

      developer.log(
        '[GenerateInvoice] 5. PDF page added. Opening dialog for Platform: ${Platform.operatingSystem}...',
      );

      // ================= WINDOWS =================
      if (Platform.isWindows) {
        developer.log('[GenerateInvoice] 6. Showing Windows preview dialog...');
        await Get.dialog(
          Dialog(
            backgroundColor: const Color(0xFF1E232A),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440, maxHeight: 680),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Invoice #${billData['invoiceNumber']} Preview',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.close,
                            color: Colors.white70,
                            size: 20,
                          ),
                          onPressed: () => Get.back(),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: Colors.white12),
                  Expanded(
                    child: Container(
                      color: const Color(0xFF14171C),
                      padding: const EdgeInsets.all(8),
                      child: PdfPreview(
                        build: (format) {
                          developer.log(
                            '[GenerateInvoice] 7. PdfPreview.build called. Saving PDF bytes...',
                          );
                          return pdf.save();
                        },
                        allowPrinting: false,
                        allowSharing: false,
                        canChangeOrientation: false,
                        canChangePageFormat: false,
                        canDebug: false,
                        maxPageWidth: 300,
                        previewPageMargin: const EdgeInsets.symmetric(
                          vertical: 4,
                        ),
                        initialPageFormat: const PdfPageFormat(
                          80 * PdfPageFormat.mm,
                          250 * PdfPageFormat.mm,
                          marginAll: 4 * PdfPageFormat.mm,
                        ),
                        actions: const [],
                      ),
                    ),
                  ),
                  const Divider(height: 1, color: Colors.white12),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Get.back(),
                          child: const Text('Close'),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                          onPressed: () async {
                            final printerController =
                                Get.find<PrinterController>();

                            if (kIsWeb) {
                              Get.snackbar(
                                'Web Mode',
                                'Not supported on Web',
                                backgroundColor: Colors.orange,
                                colorText: Colors.white,
                              );
                              return;
                            }

                            if (!printerController.isConnected.value) {
                              Get.snackbar(
                                'Error',
                                'No printer connected',
                                backgroundColor: Colors.red,
                                colorText: Colors.white,
                              );
                              return;
                            }

                            try {
                              await controller.printInvoice(billData);
                              Get.snackbar(
                                'Success',
                                'Invoice printed successfully',
                                backgroundColor: Colors.green,
                                colorText: Colors.white,
                              );
                              Get.back();
                            } catch (e) {
                              Get.snackbar(
                                'Error',
                                'Failed to print: $e',
                                backgroundColor: Colors.red,
                                colorText: Colors.white,
                              );
                            }
                          },
                          icon: const Icon(Icons.print, size: 18),
                          label: const Text('Print'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColor.primary,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      // ================= ANDROID =================
      else {
        final dir = await getTemporaryDirectory();
        final file = File(
          '${dir.path}/invoice_${billData['invoiceNumber']}.pdf',
        );
        await file.writeAsBytes(await pdf.save());

        await Get.dialog(
          Dialog(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440, maxHeight: 680),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Invoice #${billData['invoiceNumber']} Preview',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Expanded(
                    child: PDFView(filePath: file.path, enableSwipe: true),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Get.back(),
                          child: const Text('Close'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () async {
                            final printerController =
                                Get.find<PrinterController>();

                            if (kIsWeb) {
                              Get.snackbar(
                                'Web Mode',
                                'Bluetooth printing not supported on Web',
                                backgroundColor: Colors.orange,
                                colorText: Colors.white,
                              );
                              return;
                            }

                            if (!printerController.isConnected.value) {
                              Get.snackbar(
                                'Error',
                                'No printer connected',
                                backgroundColor: Colors.red,
                                colorText: Colors.white,
                              );
                              return;
                            }

                            try {
                              await controller.printInvoice(billData);
                              Get.snackbar(
                                'Success',
                                'Invoice printed successfully',
                                backgroundColor: Colors.green,
                                colorText: Colors.white,
                              );
                              Get.back();
                            } catch (e) {
                              Get.snackbar(
                                'Error',
                                'Failed to print: $e',
                                backgroundColor: Colors.red,
                                colorText: Colors.white,
                              );
                            }
                          },
                          child: const Text('Print'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        await file.delete();
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to generate preview: $e',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  pw.Widget _buildPDFContent(
    Map<String, dynamic> billData,
    pw.Font robotoFont, {
    pw.Font? totalFont,
  }) {
    final effectiveTotalFont = totalFont ?? robotoFont;
    final subtotal = controllerlist.calculateBillSubtotal(billData);
    final discount = controllerlist.calculateBillDiscount(billData);
    final finalTotal = (subtotal - discount).clamp(0, double.infinity);

    final createdAt = DateTime.parse(billData['createdAt']).toLocal();
    final formattedDate = DateFormat('yyyy-MM-dd HH:mm').format(createdAt);

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        // Store Header
        pw.Text(
          'FINE FOODS',
          style: pw.TextStyle(
            fontSize: 13,
            fontWeight: pw.FontWeight.bold,
            font: robotoFont,
          ),
          textAlign: pw.TextAlign.center,
        ),
        pw.Text(
          'CRAFTS & GIFT',
          style: pw.TextStyle(
            fontSize: 10.5,
            fontWeight: pw.FontWeight.bold,
            font: robotoFont,
          ),
          textAlign: pw.TextAlign.center,
        ),
        pw.Text(
          'Main Road Alathur',
          style: pw.TextStyle(fontSize: 8.5, font: robotoFont),
          textAlign: pw.TextAlign.center,
        ),
        pw.Text(
          '7907609118',
          style: pw.TextStyle(fontSize: 8.5, font: robotoFont),
          textAlign: pw.TextAlign.center,
        ),
        pw.SizedBox(height: 6),
        pw.Divider(thickness: 0.5, borderStyle: pw.BorderStyle.dashed),
        pw.SizedBox(height: 4),

        // Bill Info
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Invoice #${billData['invoiceNumber']}',
              style: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
                font: robotoFont,
              ),
            ),
            pw.Text(
              formattedDate,
              style: pw.TextStyle(fontSize: 8, font: robotoFont),
            ),
          ],
        ),
        if (billData['customerName'] != null &&
            billData['customerName'].toString() != 'Walk-in Customer')
          pw.Align(
            alignment: pw.Alignment.centerLeft,
            child: pw.Text(
              'Customer: ${billData['customerName']}',
              style: pw.TextStyle(fontSize: 8.5, font: robotoFont),
            ),
          ),
        if (billData['customerPhone'] != null &&
            billData['customerPhone'].toString().trim().isNotEmpty)
          pw.Align(
            alignment: pw.Alignment.centerLeft,
            child: pw.Text(
              'Phone: ${billData['customerPhone']}',
              style: pw.TextStyle(fontSize: 8.5, font: robotoFont),
            ),
          ),
        pw.SizedBox(height: 4),
        pw.Divider(thickness: 0.5, borderStyle: pw.BorderStyle.dashed),
        pw.SizedBox(height: 4),

        // Table Header
        pw.Row(
          children: [
            pw.Expanded(
              flex: 5,
              child: pw.Text(
                'Item',
                style: pw.TextStyle(
                  fontSize: 8.5,
                  fontWeight: pw.FontWeight.bold,
                  font: robotoFont,
                ),
              ),
            ),
            pw.Expanded(
              flex: 2,
              child: pw.Text(
                'Qty',
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontSize: 8.5,
                  fontWeight: pw.FontWeight.bold,
                  font: robotoFont,
                ),
              ),
            ),
            pw.Expanded(
              flex: 3,
              child: pw.Text(
                'Price',
                textAlign: pw.TextAlign.right,
                style: pw.TextStyle(
                  fontSize: 8.5,
                  fontWeight: pw.FontWeight.bold,
                  font: robotoFont,
                ),
              ),
            ),
            pw.Expanded(
              flex: 3,
              child: pw.Text(
                'Total',
                textAlign: pw.TextAlign.right,
                style: pw.TextStyle(
                  fontSize: 8.5,
                  fontWeight: pw.FontWeight.bold,
                  font: robotoFont,
                ),
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 2),
        pw.Divider(thickness: 0.5),

        // Items List
        ...((billData['products'] as List?) ?? []).map<pw.Widget>((product) {
          final p = (product is Map<String, dynamic>)
              ? product
              : <String, dynamic>{};
          final name = p['productName']?.toString() ?? '';
          final qty = p['quantity']?.toString() ?? '1';
          final priceNum = (p['price'] as num?)?.toDouble() ?? 0.0;
          final totalNum = (p['total'] as num?)?.toDouble() ?? 0.0;

          return pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 2),
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: 5,
                  child: pw.Text(
                    name,
                    style: pw.TextStyle(fontSize: 8.5, font: robotoFont),
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    qty,
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(fontSize: 8.5, font: robotoFont),
                  ),
                ),
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(
                    priceNum.toStringAsFixed(2),
                    textAlign: pw.TextAlign.right,
                    style: pw.TextStyle(fontSize: 8.5, font: robotoFont),
                  ),
                ),
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(
                    totalNum.toStringAsFixed(2),
                    textAlign: pw.TextAlign.right,
                    style: pw.TextStyle(fontSize: 8.5, font: robotoFont),
                  ),
                ),
              ],
            ),
          );
        }),

        pw.SizedBox(height: 4),
        pw.Divider(thickness: 0.5, borderStyle: pw.BorderStyle.dashed),
        pw.SizedBox(height: 4),

        // Totals
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Subtotal:',
              style: pw.TextStyle(fontSize: 8.5, font: robotoFont),
            ),
            pw.Text(
              'Rs ${subtotal.toStringAsFixed(2)}',
              style: pw.TextStyle(fontSize: 8.5, font: robotoFont),
            ),
          ],
        ),
        if (discount > 0)
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Discount:',
                style: pw.TextStyle(fontSize: 8.5, font: robotoFont),
              ),
              pw.Text(
                '-Rs ${discount.toStringAsFixed(2)}',
                style: pw.TextStyle(fontSize: 8.5, font: robotoFont),
              ),
            ],
          ),
        pw.SizedBox(height: 2),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Total:',
              style: pw.TextStyle(
                fontSize: 11,
                fontWeight: pw.FontWeight.bold,
                font: effectiveTotalFont,
              ),
            ),
            pw.Text(
              'Rs ${finalTotal.toStringAsFixed(2)}',
              style: pw.TextStyle(
                fontSize: 11,
                fontWeight: pw.FontWeight.bold,
                font: effectiveTotalFont,
              ),
            ),
          ],
        ),

        // Payment Info
        if (billData['paymentType'] != null) ...[
          pw.SizedBox(height: 4),
          pw.Divider(thickness: 0.5, borderStyle: pw.BorderStyle.dashed),
          pw.SizedBox(height: 2),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Payment: ${billData['paymentMethod'] ?? 'Cash'} (${billData['paymentType']})',
                style: pw.TextStyle(fontSize: 8, font: robotoFont),
              ),
              pw.Text(
                'Paid: Rs ${(billData['totalPaid'] as num?)?.toStringAsFixed(2) ?? finalTotal.toStringAsFixed(2)}',
                style: pw.TextStyle(fontSize: 8, font: robotoFont),
              ),
            ],
          ),
        ],

        pw.SizedBox(height: 8),
        pw.Text(
          '*** Thank You! Visit Again ***',
          style: pw.TextStyle(fontSize: 8, font: robotoFont),
          textAlign: pw.TextAlign.center,
        ),
      ],
    );
  }

  void _showAddQuickItemDialog(
    BuildContext context, {
    String initialName = '',
  }) {
    if (!appSettings.isQuickBillEnabled.value) return;
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: initialName);
    final priceController = TextEditingController();
    final quantityController = TextEditingController(text: '1');
    final selectedType = 'unit'.obs;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColor.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColor.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.flash_on,
                color: AppColor.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'Add Quick Item',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: AppColor.textPrimary,
              ),
            ),
          ],
        ),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  autofocus: initialName.isEmpty,
                  style: const TextStyle(color: AppColor.textPrimary),
                  decoration: InputDecoration(
                    labelText: 'Item Name',
                    hintText: 'e.g. Special Box, Custom Cake',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    prefixIcon: const Icon(Icons.label_outline),
                    isDense: true,
                  ),
                  validator: (val) => val == null || val.trim().isEmpty
                      ? 'Item name cannot be empty'
                      : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: priceController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: const TextStyle(color: AppColor.textPrimary),
                        decoration: InputDecoration(
                          labelText: 'Price (₹)',
                          hintText: '0.00',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          prefixIcon: const Icon(
                            Icons.currency_rupee,
                            size: 18,
                          ),
                          isDense: true,
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Enter price';
                          }
                          final price = double.tryParse(val.trim());
                          return price == null || price <= 0
                              ? 'Invalid price'
                              : null;
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: quantityController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: false,
                        ),
                        style: const TextStyle(color: AppColor.textPrimary),
                        decoration: InputDecoration(
                          labelText: 'Qty',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          isDense: true,
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Enter qty';
                          }
                          final qty = int.tryParse(val.trim());
                          return qty == null || qty <= 0 ? 'Invalid' : null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Obx(
                  () => DropdownButtonFormField<String>(
                    initialValue: selectedType.value,
                    dropdownColor: AppColor.surface,
                    style: const TextStyle(color: AppColor.textPrimary),
                    decoration: InputDecoration(
                      labelText: 'Unit / Type',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      isDense: true,
                    ),
                    items: ['unit', 'kg', 'pack', 'meter', 'box', 'piece']
                        .map(
                          (type) =>
                              DropdownMenuItem(value: type, child: Text(type)),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) selectedType.value = val;
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColor.textSecondary),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColor.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                final name = nameController.text.trim();
                final price = double.parse(priceController.text.trim());
                final quantity = int.parse(quantityController.text.trim());
                controller.addQuickItem(
                  name: name,
                  price: price,
                  quantity: quantity,
                  quantityType: selectedType.value,
                );
                Navigator.of(ctx).pop();
              }
            },
            child: const Text(
              'Add to Cart',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  void _promptHoldBill() {
    final noteController = TextEditingController();
    final customerDesc = controller.customerName.text.trim().isNotEmpty
        ? controller.customerName.text.trim()
        : (controller.customerPhone.text.trim().isNotEmpty
              ? controller.customerPhone.text.trim()
              : 'Walk-in Customer');

    Get.dialog(
      AlertDialog(
        backgroundColor: AppColor.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.pause_circle_outline,
                color: Colors.orange[800],
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'Hold / Pause Bill',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColor.textPrimary,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Put bill for "$customerDesc" (${controller.selectedProducts.length} items, ₹${controller.calculateTotal().toStringAsFixed(2)}) on hold?',
              style: const TextStyle(
                fontSize: 14,
                color: AppColor.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: noteController,
              style: const TextStyle(color: AppColor.textPrimary),
              decoration: InputDecoration(
                labelText: 'Optional Note / Identifier',
                hintText: 'e.g. Went to pick more items',
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColor.textSecondary),
            ),
          ),
          ElevatedButton.icon(
            onPressed: () {
              final note = noteController.text.trim();
              Get.back();
              final success = controller.holdCurrentBill(note: note);
              if (success && Get.isBottomSheetOpen == true) {
                Get.back();
              }
            },
            icon: const Icon(Icons.pause, size: 18),
            label: const Text('Hold Bill'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange[800],
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            ),
          ),
        ],
      ),
    );
  }

  String _formatHeldTime(DateTime heldAt) {
    final diff = DateTime.now().difference(heldAt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return DateFormat('dd MMM, hh:mm a').format(heldAt);
  }

  void _showQueueSheet(BuildContext context) {
    Get.bottomSheet(
      DraggableScrollableSheet(
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        minChildSize: 0.4,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: AppColor.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 8),
                height: 4,
                width: 40,
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.pause_circle_outline,
                        color: Colors.orange[800],
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Held Bills Queue',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColor.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Obx(
                      () => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orange.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${controller.queuedBills.length}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.orange[800],
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    Obx(() {
                      if (controller.queuedBills.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      return PopupMenuButton<String>(
                        icon: const Icon(
                          Icons.more_vert,
                          color: AppColor.textSecondary,
                        ),
                        tooltip: 'Queue Actions',
                        onSelected: (val) {
                          if (val == 'clear_stale') {
                            controller.clearStaleQueuedBills(
                              olderThanHours: 24,
                            );
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(
                            value: 'clear_stale',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.cleaning_services_outlined,
                                  size: 18,
                                  color: Colors.orange,
                                ),
                                SizedBox(width: 8),
                                Text('Clear Bills > 24h old'),
                              ],
                            ),
                          ),
                        ],
                      );
                    }),
                    IconButton(
                      icon: const Icon(
                        Icons.close,
                        color: AppColor.textSecondary,
                      ),
                      onPressed: () => Get.back(),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: Obx(() {
                  if (controller.queuedBills.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.pause_circle_outline,
                              size: 64,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'No bills currently on hold',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: AppColor.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'When a customer pauses checkout to continue shopping, tap "Hold" to pause their cart and attend the next customer.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColor.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    controller: scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: controller.queuedBills.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final bill = controller.queuedBills[index];
                      return _buildQueuedBillCard(context, bill);
                    },
                  );
                }),
              ),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  Widget _buildQueuedBillCard(BuildContext context, QueuedBill bill) {
    final customerDisplay = bill.customerName.isNotEmpty
        ? bill.customerName
        : (bill.customerPhone.isNotEmpty
              ? bill.customerPhone
              : 'Walk-in Customer');

    final isStale = DateTime.now().difference(bill.heldAt).inHours >= 2;

    return Container(
      decoration: BoxDecoration(
        color: AppColor.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isStale
              ? Colors.red.withValues(alpha: 0.4)
              : AppColor.textSecondary.withValues(alpha: 0.2),
        ),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(
                      Icons.person_outline,
                      size: 18,
                      color: AppColor.primary,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        customerDisplay,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: AppColor.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (bill.cardTierUsed != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          bill.cardTierUsed!.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isStale) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'Old (${DateTime.now().difference(bill.heldAt).inHours}h+)',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.red,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    _formatHeldTime(bill.heldAt),
                    style: TextStyle(
                      fontSize: 12,
                      color: isStale ? Colors.red : AppColor.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (bill.customerPhone.isNotEmpty &&
              bill.customerName.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(
                  Icons.phone_outlined,
                  size: 14,
                  color: AppColor.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  bill.customerPhone,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColor.textSecondary,
                  ),
                ),
              ],
            ),
          ],
          if (bill.note != null && bill.note!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.notes, size: 14, color: Colors.amber[800]),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      bill.note!,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.amber[900],
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          if (bill.itemSummaries.isNotEmpty)
            Text(
              bill.itemSummaries.join(' • '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: AppColor.textSecondary,
              ),
            ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${bill.itemCount} item${bill.itemCount == 1 ? '' : 's'}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColor.textSecondary,
                    ),
                  ),
                  Text(
                    '₹${bill.totalAmount.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColor.primary,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: () => _confirmDeleteQueuedBill(bill),
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 20,
                      color: Colors.red,
                    ),
                    tooltip: 'Delete Bill',
                  ),
                  const SizedBox(width: 6),
                  Obx(
                    () => ElevatedButton.icon(
                      onPressed: controller.isProcessingQueue.value
                          ? null
                          : () => _handleResumeQueuedBill(bill),
                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                      label: const Text('Resume'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColor.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _handleResumeQueuedBill(QueuedBill bill) {
    if (controller.selectedProducts.isNotEmpty) {
      Get.dialog(
        AlertDialog(
          backgroundColor: AppColor.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Cart Not Empty',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Text(
            'There is already an active bill in the cart (${controller.selectedProducts.length} items). What would you like to do before resuming this held bill?',
            style: const TextStyle(color: AppColor.textSecondary, fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(),
              child: const Text(
                'Cancel',
                style: TextStyle(color: AppColor.textSecondary),
              ),
            ),
            OutlinedButton(
              onPressed: () {
                Get.back();
                controller.holdCurrentBill(note: 'Swapped for resumed bill');
                controller.resumeQueuedBill(bill);
                if (Get.isBottomSheetOpen == true) {
                  Get.back();
                }
              },
              child: const Text('Hold Current & Resume'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Get.back();
                controller.resumeQueuedBill(bill);
                if (Get.isBottomSheetOpen == true) {
                  Get.back();
                }
              },
              child: const Text('Discard Current & Resume'),
            ),
          ],
        ),
      );
    } else {
      controller.resumeQueuedBill(bill);
      if (Get.isBottomSheetOpen == true) {
        Get.back();
      }
    }
  }

  void _confirmDeleteQueuedBill(QueuedBill bill) {
    final customer = bill.customerName.isNotEmpty
        ? bill.customerName
        : 'Walk-in Customer';
    Get.dialog(
      AlertDialog(
        backgroundColor: AppColor.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Held Bill?'),
        content: Text(
          'Are you sure you want to delete the held bill for "$customer" (₹${bill.totalAmount.toStringAsFixed(2)})?',
          style: const TextStyle(color: AppColor.textSecondary, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColor.textSecondary),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Get.back();
              controller.deleteQueuedBill(bill.id);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
