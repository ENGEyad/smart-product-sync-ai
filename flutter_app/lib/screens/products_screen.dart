import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/product.dart';
import '../providers/app_providers.dart';
import '../theme/apple_theme.dart';
import 'add_product_screen.dart';

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

// Key for triggering import from outside (e.g., main.dart)
final GlobalKey<_ProductsScreenState> productsScreenKey = GlobalKey<_ProductsScreenState>();

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: ref.watch(productsProvider).when(
        loading: () => const CustomScrollView(
          slivers: [
            SliverAppBar.large(
              title: Text('إدارة المنتجات'),
              expandedHeight: 140,
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
            ),
            SliverFillRemaining(
              child: Center(child: CupertinoActivityIndicator(radius: 12)),
            )
          ],
        ),
        error: (err, stack) => CustomScrollView(
          slivers: [
            SliverAppBar.large(
              title: const Text('إدارة المنتجات'),
              expandedHeight: 140,
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
            ),
            SliverFillRemaining(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Text(
                    'حدث خطأ في تحميل البيانات: $err',
                    style: const TextStyle(color: CupertinoColors.destructiveRed),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            )
          ],
        ),
        data: (productList) {
          final products = productList.where((product) {
            final query = _searchQuery.toLowerCase();
            return product.sku.toLowerCase().contains(query) ||
                product.productName.toLowerCase().contains(query);
          }).toList();

          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Large elegant Cupertino style AppBar with built in arabic title
              SliverAppBar.large(
                title: const Text('إدارة المنتجات'),
                expandedHeight: 140,
                backgroundColor: Theme.of(context).cardColor,
                surfaceTintColor: Colors.transparent,
                actions: [
                  // Cloud sync button
                  IconButton(
                    icon: const Icon(CupertinoIcons.cloud_download),
                    tooltip: 'استيراد من السحاب',
                    onPressed: () => _triggerCloudImport(context),
                  ),
                  IconButton(
                    icon: const Icon(CupertinoIcons.info_circle),
                    onPressed: () {
                      _showInfoSheet(context);
                    },
                  ),
                ],
              ),
              
              // Cloud Import Progress Banner
              SliverToBoxAdapter(
                child: _buildImportBanner(),
              ),

              // Search Bar section
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: CupertinoSearchTextField(
                    controller: _searchController,
                    placeholder: 'البحث باسم المنتج أو رقم الـ SKU...',
                    style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : Colors.black,
                      fontFamily: 'SF Pro Text',
                    ),
                    placeholderStyle: const TextStyle(
                      color: CupertinoColors.systemGrey,
                      fontFamily: 'SF Pro Text',
                    ),
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                  ),
                ),
              ),

              // Filter info or list summary
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'إجمالي المنتجات: ${products.length}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (_searchQuery.isNotEmpty)
                        TextButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                            });
                          },
                          child: const Text('مسح البحث', style: TextStyle(color: AppleTheme.primaryColor)),
                        ),
                    ],
                  ),
                ),
              ),

              // Products list
              if (products.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.all(40.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Icon(
                          CupertinoIcons.square_stack_3d_up_slash,
                          size: 72,
                          color: CupertinoColors.systemGrey3,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _searchQuery.isNotEmpty ? 'لا توجد نتائج مطابقة' : 'لا توجد منتجات مضافة بعد',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _searchQuery.isNotEmpty 
                              ? 'يرجى التحقق من المدخلات والمحاولة مرة أخرى.'
                              : 'اضغط على زر الإضافة بالأسفل لإنشاء أول منتج ومزامنته تلقائياً.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final product = products[index];
                      return _ProductCard(product: product);
                    },
                    childCount: products.length,
                  ),
                ),
            ],
          );
        },
      ),
      
      // Floating Addition action mimicking native Apple layouts
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            CupertinoPageRoute(builder: (context) => const AddProductScreen()),
          );
        },
        backgroundColor: AppleTheme.primaryColor,
        foregroundColor: Colors.white,
        icon: const Icon(CupertinoIcons.add),
        label: const Text(
          'منتج جديد',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'SF Pro Text'),
        ),
      ),
    );
  }

   void _showInfoSheet(BuildContext context) {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('مدير المنتجات الذكي v1.0', style: TextStyle(fontFamily: 'SF Pro Display')),
        message: const Text(
          'تطبيق متطور لحفظ صور ومنتجات متجرك ومزامنتها لحظياً مع Google Drive وجداول البيانات بالذكاء الاصطناعي.',
          style: TextStyle(fontFamily: 'SF Pro Text'),
        ),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('موافق', style: TextStyle(fontFamily: 'SF Pro Text', color: AppleTheme.primaryColor)),
          ),
        ],
      ),
    );
  }

  Widget _buildImportBanner() {
    final importState = ref.watch(cloudImportProvider);
    
    if (!importState.isImporting) return const SizedBox.shrink();

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppleTheme.primaryColor.withOpacity(0.1),
            Colors.deepPurpleAccent.withOpacity(0.08),
          ],
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppleTheme.primaryColor.withOpacity(0.2),
          width: 0.8,
        ),
      ),
      child: Row(
        children: [
          const CupertinoActivityIndicator(radius: 10),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'جاري الاستيراد من السحاب...',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'SF Pro Text',
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  importState.message,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[600],
                    fontFamily: 'SF Pro Text',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _triggerCloudImport(BuildContext context) {
    final driveService = ref.read(googleDriveServiceProvider);
    
    if (!driveService.isSignedIn) {
      showCupertinoDialog(
        context: context,
        builder: (context) => CupertinoAlertDialog(
          title: const Text('غير متصل'),
          content: const Text('يرجى تسجيل الدخول إلى Google Drive أولاً من صفحة الإعدادات.'),
          actions: [
            CupertinoDialogAction(
              child: const Text('تم'),
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      );
      return;
    }

    showCupertinoDialog(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: const Text('استيراد من السحاب'),
        content: const Text(
          'سيتم فحص Google Drive والبحث عن منتجات موجودة واستيرادها.\n\nالمنتجات الموجودة محلياً سيتم تحديثها ببيانات السحاب.',
        ),
        actions: [
          CupertinoDialogAction(
            child: const Text('إلغاء'),
            onPressed: () => Navigator.pop(dialogContext),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () {
              Navigator.pop(dialogContext);
              ref.read(cloudImportProvider.notifier).importFromDrive();
            },
            child: const Text('بدء الاستيراد'),
          ),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final Product product;

  const _ProductCard({required this.product});

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    // Status Badge Helpers representing native premium Apple system labels
    Color badgeColor;
    String statusLabel;
    IconData statusIcon;

    switch (product.syncStatus) {
      case 'SUCCESS':
        badgeColor = AppleTheme.successColor;
        statusLabel = 'تمت المزامنة';
        statusIcon = CupertinoIcons.checkmark_circle_fill;
        break;
      case 'FAILED':
        badgeColor = AppleTheme.dangerColor;
        statusLabel = 'فشلت المزامنة';
        statusIcon = CupertinoIcons.exclamationmark_circle_fill;
        break;
      default:
        badgeColor = AppleTheme.warningColor;
        statusLabel = 'بانتظار المزامنة';
        statusIcon = CupertinoIcons.clock_fill;
    }

    // Secondary name label check
    final String mainName = product.productName.isNotEmpty ? product.productName : 'بدون اسم';
    final String secondaryName = product.nameEn.isNotEmpty && product.nameEn != mainName 
        ? product.nameEn 
        : (product.nameAr.isNotEmpty && product.nameAr != mainName ? product.nameAr : '');

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF38383A) : const Color(0xFFE5E5EA),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.15 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              CupertinoPageRoute(
                builder: (context) => AddProductScreen(product: product),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Premium Product Thumbnail with dynamic fallback gradient
                Hero(
                  tag: 'product_image_${product.sku}',
                  child: Container(
                    width: 74,
                    height: 74,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: LinearGradient(
                        colors: isDark 
                            ? [const Color(0xFF2C2C2E), const Color(0xFF1C1C1E)]
                            : [const Color(0xFFF2F2F7), const Color(0xFFE5E5EA)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      border: Border.all(
                        color: isDark ? const Color(0xFF48484A) : const Color(0xFFD1D1D6),
                        width: 0.5,
                      ),
                    ),
                    child: product.originalImages.isNotEmpty
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(11),
                            child: product.originalImages.first.toLowerCase().startsWith('http')
                                ? Image.network(
                                    product.originalImages.first,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => _buildFallbackIcon(isDark),
                                  )
                                : Image.file(
                                    File(product.originalImages.first),
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => _buildFallbackIcon(isDark),
                                  ),
                          )
                        : _buildFallbackIcon(isDark),
                  ),
                ),
                const SizedBox(width: 16),

                // 2. Product Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Product Title
                      Text(
                        mainName,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : const Color(0xFF1C1C1E),
                          fontFamily: 'SF Pro Display',
                          height: 1.25,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      
                      // Secondary translation or alt name (Arabic or English) if exists
                      if (secondaryName.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          secondaryName,
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? const Color(0xFF8E8E93) : const Color(0xFF636366),
                            fontFamily: 'SF Pro Text',
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],

                      const SizedBox(height: 6),

                      // SKU with clear premium sub-tag design
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF3A3A3C) : const Color(0xFFE5E5EA),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              product.sku,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: isDark ? const Color(0xFFD1D1D6) : const Color(0xFF48484A),
                                fontFamily: 'SF Pro Text',
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (product.price > 0)
                            Text(
                              '${product.price} \$',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: AppleTheme.primaryColor,
                                fontFamily: 'SF Pro Text',
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      // Metadata and Information Badges (Material, Origin, etc.)
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          // Sync Status Badge
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: badgeColor.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(statusIcon, color: badgeColor, size: 11),
                                const SizedBox(width: 4),
                                Text(
                                  statusLabel,
                                  style: TextStyle(
                                    color: badgeColor,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'SF Pro Text',
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Material Badge
                          if (product.material.isNotEmpty)
                            _buildInfoBadge(
                              context, 
                              CupertinoIcons.circle_grid_hex_fill, 
                              product.material, 
                              isDark,
                            ),

                          // Country of Origin Badge
                          if (product.countryOfOrigin.isNotEmpty)
                            _buildInfoBadge(
                              context, 
                              CupertinoIcons.globe, 
                              product.countryOfOrigin, 
                              isDark,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                
                // Chevron decoration for action affordance (RTL aware)
                const Align(
                  alignment: Alignment.center,
                  child: Padding(
                    padding: EdgeInsets.only(top: 26, left: 4, right: 4),
                    child: Icon(
                      CupertinoIcons.chevron_left,
                      size: 14,
                      color: CupertinoColors.systemGrey3,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Premium fallback icon decorator
  Widget _buildFallbackIcon(bool isDark) {
    return Icon(
      CupertinoIcons.cube_box_fill,
      color: isDark ? const Color(0xFF8E8E93) : const Color(0xFFAEAEB2),
      size: 28,
    );
  }

  // Info label builder helper
  Widget _buildInfoBadge(BuildContext context, IconData icon, String text, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? const Color(0xFF3A3A3C) : const Color(0xFFE5E5EA),
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon, 
            color: isDark ? const Color(0xFFAEAEB2) : const Color(0xFF8E8E93), 
            size: 11,
          ),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 10,
              color: isDark ? const Color(0xFFE5E5EA) : const Color(0xFF48484A),
              fontWeight: FontWeight.w500,
              fontFamily: 'SF Pro Text',
            ),
          ),
        ],
      ),
    );
  }
}
