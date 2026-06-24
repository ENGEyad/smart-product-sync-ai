import 'dart:io';
import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/product.dart';
import '../models/ai_template.dart';
import '../providers/app_providers.dart';
import '../theme/apple_theme.dart';

class AddProductScreen extends ConsumerStatefulWidget {
  final Product? product; // If passed, we are in EDIT mode

  const AddProductScreen({super.key, this.product});

  @override
  ConsumerState<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends ConsumerState<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  late TextEditingController _skuController;
  late TextEditingController _nameController;
  late TextEditingController _materialController;
  late TextEditingController _sizeController;
  late TextEditingController _weightController;
  late TextEditingController _colorController;
  late TextEditingController _featuresController;
  late TextEditingController _countryController;
  late TextEditingController _priceController;
  late TextEditingController _notesController;

  // FocusNodes for Enter-key chain
  late FocusNode _skuFocus;
  late FocusNode _nameFocus;
  late FocusNode _priceFocus;
  late FocusNode _materialFocus;
  late FocusNode _sizeFocus;
  late FocusNode _weightFocus;
  late FocusNode _colorFocus;
  late FocusNode _countryFocus;
  late FocusNode _featuresFocus;
  late FocusNode _notesFocus;

  // Image state
  List<String> _selectedImages = [];
  final ImagePicker _picker = ImagePicker();

  // AI settings
  int _aiImageCount = 1;
  Set<String> _selectedTemplateIds = {};

  @override
  void initState() {
    super.initState();
    final p = widget.product;

    _skuController = TextEditingController(text: p?.sku ?? '');
    _nameController = TextEditingController(text: p?.productName ?? '');
    _materialController = TextEditingController(text: p?.material ?? '');
    _sizeController = TextEditingController(text: p?.size ?? '');
    _weightController = TextEditingController(text: p?.weight ?? '');
    _colorController = TextEditingController(text: p?.color ?? '');
    _featuresController = TextEditingController(text: p?.features ?? '');
    _countryController = TextEditingController(text: p?.countryOfOrigin ?? '');
    _priceController = TextEditingController(text: p?.price != null && p!.price > 0 ? p.price.toString() : '');
    _notesController = TextEditingController(text: p?.notes ?? '');

    if (p != null) {
      _selectedImages = List.from(p.originalImages);
    }

    // Load default AI settings from SharedPreferences for NEW products
    if (p == null) {
      _loadDefaultAiSettings();
    }

    // Initialize FocusNodes
    _skuFocus = FocusNode();
    _nameFocus = FocusNode();
    _priceFocus = FocusNode();
    _materialFocus = FocusNode();
    _sizeFocus = FocusNode();
    _weightFocus = FocusNode();
    _colorFocus = FocusNode();
    _countryFocus = FocusNode();
    _featuresFocus = FocusNode();
    _notesFocus = FocusNode();
  }

  void _loadDefaultAiSettings() {
    final prefs = ref.read(sharedPreferencesProvider);
    final savedCount = prefs.getInt('default_image_count');
    final savedTemplateIds = prefs.getStringList('selected_template_ids');
    
    if (savedCount != null && savedCount > 0) {
      _aiImageCount = savedCount;
    }
    if (savedTemplateIds != null && savedTemplateIds.isNotEmpty) {
      _selectedTemplateIds = savedTemplateIds.toSet();
    }
  }

  @override
  void dispose() {
    _skuController.dispose();
    _nameController.dispose();
    _materialController.dispose();
    _sizeController.dispose();
    _weightController.dispose();
    _colorController.dispose();
    _featuresController.dispose();
    _countryController.dispose();
    _priceController.dispose();
    _notesController.dispose();

    _skuFocus.dispose();
    _nameFocus.dispose();
    _priceFocus.dispose();
    _materialFocus.dispose();
    _sizeFocus.dispose();
    _weightFocus.dispose();
    _colorFocus.dispose();
    _countryFocus.dispose();
    _featuresFocus.dispose();
    _notesFocus.dispose();
    super.dispose();
  }

  // ─── Image Picking ────────────────────────────────────────────────────────────

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(source: source);
      if (image != null) {
        setState(() {
          _selectedImages.add(image.path);
        });
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
    }
  }

  Future<void> _pickMultiImages() async {
    try {
      final List<XFile> images = await _picker.pickMultiImage();
      if (images.isNotEmpty) {
        setState(() {
          _selectedImages.addAll(images.map((img) => img.path));
        });
      }
    } catch (e) {
      debugPrint('Error picking multi-images: $e');
    }
  }

  void _removeImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
    });
  }

  void _showImageSourceOptions() {
    showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('إرفاق صورة للمنتج'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              _pickImage(ImageSource.camera);
            },
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.camera, color: AppleTheme.primaryColor),
                SizedBox(width: 8),
                Text('التقاط بالكاميرا'),
              ],
            ),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              _pickImage(ImageSource.gallery);
            },
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.photo, color: AppleTheme.primaryColor),
                SizedBox(width: 8),
                Text('اختيار صورة من الإستوديو'),
              ],
            ),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              _pickMultiImages();
            },
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.photo_on_rectangle, color: AppleTheme.primaryColor),
                SizedBox(width: 8),
                Text('اختيار صور متعددة'),
              ],
            ),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          isDestructiveAction: true,
          child: const Text('إلغاء'),
        ),
      ),
    );
  }

  // ─── SKU Uniqueness Check ─────────────────────────────────────────────────────

  Future<bool> _isSkuUnique(String sku) async {
    if (widget.product != null && widget.product!.sku == sku) {
      return true; // editing the same product
    }
    final repo = ref.read(productRepositoryProvider);
    await repo.init();
    final existing = await repo.getProductBySku(sku);
    return existing == null;
  }

  // ─── Submit & Background Sync ─────────────────────────────────────────────────

  void _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    // Validate image
    if (_selectedImages.isEmpty) {
      _showSnackBar('الرجاء اختيار صورة واحدة على الأقل قبل الحفظ!', AppleTheme.warningColor);
      return;
    }

    // Validate SKU is integer
    final skuText = _skuController.text.trim();
    if (skuText.isEmpty || int.tryParse(skuText) == null) {
      _showSnackBar('رمز SKU يجب أن يكون رقمًا صحيحًا فقط!', AppleTheme.warningColor);
      _skuFocus.requestFocus();
      return;
    }

    // Validate SKU uniqueness
    final isUnique = await _isSkuUnique(skuText);
    if (!isUnique) {
      _showSnackBar('رمز SKU "$skuText" مستخدم بالفعل! الرجاء اختيار رقم فريد.', AppleTheme.dangerColor);
      _skuFocus.requestFocus();
      return;
    }

    // Validate template selection matches AI image count
    if (_selectedTemplateIds.length != _aiImageCount) {
      _showSnackBar(
        'يجب اختيار $_aiImageCount قالب/قوالب (عدد مساوٍ لعدد الصور المولدة)',
        AppleTheme.warningColor,
      );
      return;
    }

    // ── Build the product object ──
    final sku = skuText;
    final name = _nameController.text.trim();
    final price = double.tryParse(_priceController.text) ?? 0.0;
    final nowStr = DateTime.now().toUtc().toIso8601String();

    final productToSync = Product(
      sku: sku,
      productName: name,
      material: _materialController.text.trim(),
      size: _sizeController.text.trim(),
      weight: _weightController.text.trim(),
      color: _colorController.text.trim(),
      features: _featuresController.text.trim(),
      countryOfOrigin: _countryController.text.trim(),
      price: price,
      notes: _notesController.text.trim(),
      originalImages: List.from(_selectedImages),
      editedImages: widget.product?.editedImages ?? [],
      createdAt: widget.product?.createdAt ?? nowStr,
      updatedAt: nowStr,
      syncStatus: 'PENDING',
    );

    // Get selected template prompts
    final templatesAsync = ref.read(aiTemplatesProvider);
    final allTemplates = templatesAsync.valueOrNull ?? [];
    final selectedPrompts = allTemplates
        .where((t) => _selectedTemplateIds.contains(t.id))
        .map((t) => t.prompt)
        .toList();
    final combinedPrompt = selectedPrompts.isNotEmpty ? selectedPrompts.first : '';

    final prefs = ref.read(sharedPreferencesProvider);
    final sheetFileName = prefs.getString('sheet_name') ?? 'products.xlsx';

    // ── Clear the form immediately ──
    _clearForm();

    // ── Show success snackbar ──
    _showSnackBar('تم إضافة المنتج! جاري المعالجة في الخلفية... 🚀', AppleTheme.successColor);

    // ── Fire-and-forget: run sync in background ──
    // The user does NOT wait for this to complete.
    ref.read(syncProvider.notifier).runFullSync(
      product: productToSync,
      promptTemplate: combinedPrompt,
      sheetFileName: sheetFileName,
      imagesCount: _aiImageCount,
    ).then((success) {
      if (mounted) {
        if (success) {
          debugPrint('Background sync completed successfully for SKU: $sku');
        } else {
          debugPrint('Background sync failed for SKU: $sku');
        }
      }
    }).catchError((e) {
      debugPrint('Background sync error for SKU: $sku - $e');
    });
  }

  void _clearForm() {
    setState(() {
      _skuController.clear();
      _nameController.clear();
      _materialController.clear();
      _sizeController.clear();
      _weightController.clear();
      _colorController.clear();
      _featuresController.clear();
      _countryController.clear();
      _priceController.clear();
      _notesController.clear();
      _selectedImages = [];
      _selectedTemplateIds = {};
      _aiImageCount = 1;
    });
    _skuFocus.requestFocus();
  }

  void _showSnackBar(String message, Color bgColor) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontFamily: 'SF Pro Text')),
        backgroundColor: bgColor,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }

  // ─── BUILD ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(widget.product != null ? 'تعديل منتج' : 'إضافة منتج جديد'),
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── 1. MAIN IMAGE PICKER (at the top) ──
              _buildMainImageSection(isDark),

              const SizedBox(height: 20),

              // ── 2. AI IMAGE GENERATION SETTINGS ──
              _buildAiSettingsSection(isDark),

              const SizedBox(height: 20),

              // ── 3. PRODUCT DETAILS ──
              _buildSectionHeader('بيانات المنتج', CupertinoIcons.cube_box_fill),
              const SizedBox(height: 10),
              _buildProductFieldsCard(isDark),

              const SizedBox(height: 24),

              // ── 4. SUBMIT BUTTON ──
              _buildSubmitButton(isDark),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════════
  //  1. MAIN IMAGE SECTION
  // ═══════════════════════════════════════════════════════════════════════════════

  Widget _buildMainImageSection(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('صورة المنتج الأساسية', CupertinoIcons.camera_fill),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 180),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(20),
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
          child: _selectedImages.isEmpty
              ? _buildEmptyImagePlaceholder(isDark)
              : _buildImageGallery(isDark),
        ),
      ],
    );
  }

  Widget _buildEmptyImagePlaceholder(bool isDark) {
    return InkWell(
      onTap: _showImageSourceOptions,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: 180,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppleTheme.primaryColor.withOpacity(0.15),
                      AppleTheme.primaryColor.withOpacity(0.05),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  CupertinoIcons.camera_fill,
                  size: 36,
                  color: AppleTheme.primaryColor,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'اضغط لإضافة صورة المنتج',
                style: TextStyle(
                  color: AppleTheme.primaryColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'SF Pro Text',
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'الصورة الأساسية التي سيتم تعديلها بالذكاء الاصطناعي',
                style: TextStyle(
                  color: isDark ? const Color(0xFFAEAEB2) : const Color(0xFF8E8E93),
                  fontSize: 11,
                  fontFamily: 'SF Pro Text',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImageGallery(bool isDark) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: SizedBox(
        height: 130,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: _selectedImages.length + 1,
          itemBuilder: (context, index) {
            if (index == _selectedImages.length) {
              // Add more button
              return Center(
                child: InkWell(
                  onTap: _showImageSourceOptions,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 100,
                    height: 100,
                    margin: const EdgeInsets.only(left: 10),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppleTheme.primaryColor.withOpacity(0.3),
                        width: 1.5,
                      ),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(CupertinoIcons.add, size: 24, color: AppleTheme.primaryColor),
                        SizedBox(height: 4),
                        Text(
                          'إضافة',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppleTheme.primaryColor,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'SF Pro Text',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            final imgPath = _selectedImages[index];
            final isNetwork = imgPath.startsWith('http');

            return Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 110,
                  height: 110,
                  margin: const EdgeInsets.only(left: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: index == 0
                          ? AppleTheme.primaryColor
                          : (isDark ? const Color(0xFF38383A) : const Color(0xFFE5E5EA)),
                      width: index == 0 ? 2.0 : 0.8,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(isDark ? 0.2 : 0.06),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: isNetwork
                        ? Image.network(imgPath, fit: BoxFit.cover)
                        : Image.file(File(imgPath), fit: BoxFit.cover),
                  ),
                ),
                // Badge for main image
                if (index == 0)
                  Positioned(
                    bottom: -4,
                    left: 10,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppleTheme.primaryColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'الأساسية',
                          style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold, fontFamily: 'SF Pro Text'),
                        ),
                      ),
                    ),
                  ),
                // Delete button
                Positioned(
                  top: -6,
                  right: -4,
                  child: InkWell(
                    onTap: () => _removeImage(index),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: CupertinoColors.systemRed,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(CupertinoIcons.xmark, color: Colors.white, size: 10),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════════
  //  2. AI SETTINGS SECTION
  // ═══════════════════════════════════════════════════════════════════════════════

  Widget _buildAiSettingsSection(bool isDark) {
    final templatesAsync = ref.watch(aiTemplatesProvider);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.deepPurpleAccent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(CupertinoIcons.wand_stars, color: Colors.deepPurpleAccent, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'إعدادات الذكاء الاصطناعي',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: isDark ? Colors.white : const Color(0xFF1C1C1E),
                        fontFamily: 'SF Pro Display',
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'اختر عدد الصور والقوالب المطلوبة',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? const Color(0xFFAEAEB2) : const Color(0xFF8E8E93),
                        fontFamily: 'SF Pro Text',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // AI Image Count Selector
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'عدد الصور المولدة بالذكاء الاصطناعي',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : const Color(0xFF1C1C1E),
                        fontFamily: 'SF Pro Text',
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'يجب اختيار نفس العدد من القوالب',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: AppleTheme.warningColor,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'SF Pro Text',
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7),
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.all(3),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(5, (i) {
                    final count = i + 1;
                    final isSelected = _aiImageCount == count;
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _aiImageCount = count;
                          // If more templates are selected than needed, trim
                          if (_selectedTemplateIds.length > count) {
                            _selectedTemplateIds = _selectedTemplateIds.take(count).toSet();
                          }
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                        decoration: BoxDecoration(
                          color: isSelected ? Colors.deepPurpleAccent : Colors.transparent,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Text(
                          '$count',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: isSelected
                                ? Colors.white
                                : (isDark ? Colors.white70 : Colors.black87),
                            fontFamily: 'SF Pro Text',
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Template Selection (multi-select chips)
          Text(
            'اختر القوالب (${_selectedTemplateIds.length}/$_aiImageCount)',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : const Color(0xFF1C1C1E),
              fontFamily: 'SF Pro Text',
            ),
          ),
          const SizedBox(height: 8),

          templatesAsync.when(
            data: (templates) {
              if (templates.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppleTheme.warningColor.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'لا توجد قوالب. أضف قوالب من صفحة الإعدادات أولاً.',
                    style: TextStyle(fontSize: 12, fontFamily: 'SF Pro Text'),
                  ),
                );
              }

              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: templates.map((template) {
                  final isSelected = _selectedTemplateIds.contains(template.id);
                  final canSelect = _selectedTemplateIds.length < _aiImageCount || isSelected;

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        if (isSelected) {
                          _selectedTemplateIds.remove(template.id);
                        } else if (canSelect) {
                          _selectedTemplateIds.add(template.id);
                        }
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.deepPurpleAccent.withOpacity(0.12)
                            : (isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7)),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? Colors.deepPurpleAccent
                              : (canSelect
                                  ? (isDark ? const Color(0xFF48484A) : const Color(0xFFD1D1D6))
                                  : Colors.grey.withOpacity(0.2)),
                          width: isSelected ? 1.5 : 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isSelected
                                ? CupertinoIcons.checkmark_circle_fill
                                : CupertinoIcons.circle,
                            size: 16,
                            color: isSelected
                                ? Colors.deepPurpleAccent
                                : (canSelect ? Colors.grey : Colors.grey.withOpacity(0.3)),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            template.name,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                              color: isSelected
                                  ? Colors.deepPurpleAccent
                                  : (canSelect
                                      ? (isDark ? Colors.white70 : Colors.black87)
                                      : Colors.grey.withOpacity(0.5)),
                              fontFamily: 'SF Pro Text',
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
            loading: () => const Center(child: CupertinoActivityIndicator()),
            error: (err, stack) => const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════════
  //  3. PRODUCT FIELDS CARD
  // ═══════════════════════════════════════════════════════════════════════════════

  Widget _buildProductFieldsCard(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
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
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: [
            _buildFieldRow(
              controller: _skuController,
              focusNode: _skuFocus,
              nextFocusNode: _nameFocus,
              label: 'رمز SKU (رقم فريد) *',
              icon: CupertinoIcons.barcode_viewfinder,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'رمز SKU مطلوب';
                if (int.tryParse(v.trim()) == null) return 'يجب أن يكون رقمًا صحيحًا';
                return null;
              },
            ),
            _buildDivider(isDark),
            _buildFieldRow(
              controller: _nameController,
              focusNode: _nameFocus,
              nextFocusNode: _priceFocus,
              label: 'اسم المنتج *',
              icon: CupertinoIcons.tag_fill,
              validator: (v) => v == null || v.trim().isEmpty ? 'اسم المنتج مطلوب' : null,
            ),
            _buildDivider(isDark),
            _buildFieldRow(
              controller: _priceController,
              focusNode: _priceFocus,
              nextFocusNode: _materialFocus,
              label: 'سعر المنتج (\$)',
              icon: CupertinoIcons.money_dollar,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
            ),
            _buildDivider(isDark),
            _buildFieldRow(
              controller: _materialController,
              focusNode: _materialFocus,
              nextFocusNode: _sizeFocus,
              label: 'الخامة / القماش',
              icon: CupertinoIcons.square_stack_3d_up,
            ),
            _buildDivider(isDark),
            _buildFieldRow(
              controller: _sizeController,
              focusNode: _sizeFocus,
              nextFocusNode: _weightFocus,
              label: 'المقاس',
              icon: CupertinoIcons.resize,
            ),
            _buildDivider(isDark),
            _buildFieldRow(
              controller: _weightController,
              focusNode: _weightFocus,
              nextFocusNode: _colorFocus,
              label: 'الوزن',
              icon: CupertinoIcons.gauge,
            ),
            _buildDivider(isDark),
            _buildFieldRow(
              controller: _colorController,
              focusNode: _colorFocus,
              nextFocusNode: _countryFocus,
              label: 'اللون',
              icon: CupertinoIcons.paintbrush,
            ),
            _buildDivider(isDark),
            _buildFieldRow(
              controller: _countryController,
              focusNode: _countryFocus,
              nextFocusNode: _featuresFocus,
              label: 'بلد المنشأ',
              icon: CupertinoIcons.globe,
            ),
            _buildDivider(isDark),
            _buildFieldRow(
              controller: _featuresController,
              focusNode: _featuresFocus,
              nextFocusNode: _notesFocus,
              label: 'المميزات الرئيسية',
              icon: CupertinoIcons.star_fill,
              maxLines: 3,
            ),
            _buildDivider(isDark),
            _buildFieldRow(
              controller: _notesController,
              focusNode: _notesFocus,
              nextFocusNode: null, // last field
              label: 'ملاحظات إضافية',
              icon: CupertinoIcons.text_badge_checkmark,
              maxLines: 2,
              textInputAction: TextInputAction.done,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldRow({
    required TextEditingController controller,
    required FocusNode focusNode,
    required FocusNode? nextFocusNode,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
    int maxLines = 1,
    TextInputAction? textInputAction,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppleTheme.primaryColor.withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: AppleTheme.primaryColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isDark ? const Color(0xFFAEAEB2) : const Color(0xFF8E8E93),
                    fontFamily: 'SF Pro Text',
                  ),
                ),
                const SizedBox(height: 3),
                TextFormField(
                  controller: controller,
                  focusNode: focusNode,
                  validator: validator,
                  keyboardType: keyboardType,
                  inputFormatters: inputFormatters,
                  maxLines: maxLines,
                  cursorColor: AppleTheme.primaryColor,
                  textInputAction: textInputAction ??
                      (nextFocusNode != null ? TextInputAction.next : TextInputAction.done),
                  onFieldSubmitted: (_) {
                    if (nextFocusNode != null) {
                      nextFocusNode.requestFocus();
                    } else {
                      FocusScope.of(context).unfocus();
                    }
                  },
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 4),
                    filled: false,
                  ),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: isDark ? Colors.white : const Color(0xFF1C1C1E),
                    fontFamily: 'SF Pro Text',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Divider(
        color: isDark ? const Color(0xFF38383A) : const Color(0xFFE5E5EA),
        height: 1,
        thickness: 0.5,
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════════
  //  4. SUBMIT BUTTON
  // ═══════════════════════════════════════════════════════════════════════════════

  Widget _buildSubmitButton(bool isDark) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _handleSubmit,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppleTheme.successColor,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 2,
          shadowColor: AppleTheme.successColor.withOpacity(0.3),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(CupertinoIcons.cloud_upload_fill, size: 20),
            SizedBox(width: 10),
            Text(
              'حفظ ومزامنة المنتج',
              style: TextStyle(
                fontFamily: 'SF Pro Text',
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════════
  //  HELPERS
  // ═══════════════════════════════════════════════════════════════════════════════

  Widget _buildSectionHeader(String title, IconData icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppleTheme.primaryColor),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : const Color(0xFF1C1C1E),
              fontFamily: 'SF Pro Display',
            ),
          ),
        ],
      ),
    );
  }
}
