import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme/apple_theme.dart';
import '../providers/app_providers.dart';
import '../models/ai_template.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final TextEditingController _apiKeyImageController = TextEditingController();
  final TextEditingController _apiKeyContentController = TextEditingController();
  final TextEditingController _sheetNameController = TextEditingController();
  final TextEditingController _googleClientIdController = TextEditingController();
  
  bool _imageGenerationEnabled = true;
  bool _contentGenerationEnabled = true;
  String _aiProvider = 'Gemini';
  int _defaultImageCount = 1;
  List<String> _selectedTemplateIds = [];

  @override
  void initState() {
    super.initState();
    _loadStoredSettings();
  }

  void _loadStoredSettings() {
    final prefs = ref.read(sharedPreferencesProvider);
    setState(() {
      _apiKeyImageController.text = prefs.getString('api_key_image') ?? '';
      _apiKeyContentController.text = prefs.getString('api_key_content') ?? '';
      _sheetNameController.text = prefs.getString('sheet_name') ?? 'products.xlsx';
      _googleClientIdController.text = prefs.getString('google_client_id') ?? '';
      _imageGenerationEnabled = prefs.getBool('image_gen_enabled') ?? true;
      _contentGenerationEnabled = prefs.getBool('content_gen_enabled') ?? true;
      _aiProvider = prefs.getString('ai_provider') ?? 'Gemini';
      _defaultImageCount = prefs.getInt('default_image_count') ?? 1;
      _selectedTemplateIds = prefs.getStringList('selected_template_ids') ?? [];
    });
  }

  Future<void> _saveSettings() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString('api_key_image', _apiKeyImageController.text);
    await prefs.setString('api_key_content', _apiKeyContentController.text);
    await prefs.setString('sheet_name', _sheetNameController.text);
    await prefs.setString('google_client_id', _googleClientIdController.text);
    await prefs.setBool('image_gen_enabled', _imageGenerationEnabled);
    await prefs.setBool('content_gen_enabled', _contentGenerationEnabled);
    await prefs.setString('ai_provider', _aiProvider);
    await prefs.setInt('default_image_count', _defaultImageCount);
    await prefs.setStringList('selected_template_ids', _selectedTemplateIds);

    // Re-configure our services in Riverpod
    ref.read(aiImageServiceProvider).configure(
      key: _apiKeyImageController.text,
      provider: _aiProvider,
      enabled: _imageGenerationEnabled,
    );
    ref.read(aiContentServiceProvider).configure(
      key: _apiKeyContentController.text,
      enabled: _contentGenerationEnabled,
    );
    ref.read(googleDriveServiceProvider).configure(
      clientId: _googleClientIdController.text,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم حفظ الإعدادات بنجاح.'),
          backgroundColor: AppleTheme.successColor,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final templatesAsync = ref.watch(aiTemplatesProvider);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            title: const Text('الإعدادات'),
            expandedHeight: 140,
            backgroundColor: Theme.of(context).cardColor,
            surfaceTintColor: Colors.transparent,
            actions: [
              TextButton(
                onPressed: _saveSettings,
                child: const Text(
                  'حفظ',
                  style: TextStyle(
                    color: AppleTheme.primaryColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          
          SliverList(
            delegate: SliverChildListDelegate([
              const SizedBox(height: 16),
              
              // 1. Google Drive Section
              _buildSectionTitle('ربط السحاب (Google Drive)'),
              _buildCleanCard([
                _buildGoogleAccountTile(),
                _buildInputRow('معرف العميل (Google Client ID) - اختياري للويب', _googleClientIdController, CupertinoIcons.lock),
                _buildInputRow('اسم ملف الـ Excel', _sheetNameController, CupertinoIcons.doc_text),
                _buildActionTile(
                  title: 'إرشادات الربط وإعداد Google Cloud',
                  icon: CupertinoIcons.info_circle,
                  onTap: () => _showOAuthHelpDialog(context),
                ),
                _buildActionTile(
                  title: 'اختبار الاتصال مع Google Drive',
                  icon: CupertinoIcons.wifi,
                  onTap: () => _testGoogleServices(context),
                ),
              ]),

              // 2. AI Section
              _buildSectionTitle('إعدادات الذكاء الاصطناعي'),
              _buildCleanCard([
                _buildDropdownTile(
                  title: 'مزود الذكاء الاصطناعي',
                  value: _aiProvider,
                  items: const ['Gemini', 'OpenAI'],
                  onChanged: (val) {
                    if (val != null) setState(() => _aiProvider = val);
                  },
                ),
                ListTile(
                  title: const Text('عدد الصور الافتراضي'),
                  trailing: DropdownButton<int>(
                    value: _defaultImageCount,
                    items: [1, 2, 3, 4].map((i) => DropdownMenuItem(value: i, child: Text('$i'))).toList(),
                    onChanged: (val) => setState(() => _defaultImageCount = val!),
                    underline: const SizedBox(),
                  ),
                ),
                _buildInputRow('مفتاح الـ API للصور', _apiKeyImageController, CupertinoIcons.photo_on_rectangle, isPassword: true),
                _buildInputRow('مفتاح الـ API للمحتوى', _apiKeyContentController, CupertinoIcons.pencil_outline, isPassword: true),
                _buildSwitchTile(
                  title: 'تفعيل تعديل الصور بالذكاء الاصطناعي',
                  value: _imageGenerationEnabled,
                  onChanged: (val) => setState(() => _imageGenerationEnabled = val),
                ),
                _buildSwitchTile(
                  title: 'تفعيل توليد المحتوى التسويقي',
                  value: _contentGenerationEnabled,
                  onChanged: (val) => setState(() => _contentGenerationEnabled = val),
                ),
              ]),

              // 3. Default Templates Selection
              _buildSectionTitle('القوالب الافتراضية للمنتجات الجديدة'),
              _buildDefaultTemplatesSection(templatesAsync),

              // 4. Prompt Templates Section
              _buildSectionTitle('قوالب تعديل الصور بالذكاء الاصطناعي'),
              ..._buildTemplatesSection(templatesAsync),
              
              const SizedBox(height: 40),
            ]),
          )
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: AppleTheme.primaryColor.withOpacity(0.85),
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildCleanCard(List<Widget> children) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Theme.of(context).dividerColor.withOpacity(0.12),
          width: 0.5,
        ),
      ),
      child: Column(
        children: List.generate(children.length, (index) {
          if (index == children.length - 1) return children[index];
          return Column(
            children: [
              children[index],
              Divider(
                color: Theme.of(context).dividerColor.withOpacity(0.08),
                height: 0.5,
                indent: 16,
                endIndent: 16,
              )
            ],
          );
        }),
      ),
    );
  }

  Widget _buildGoogleAccountTile() {
    final driveService = ref.watch(googleDriveServiceProvider);
    
    if (driveService.isSignedIn) {
      return ListTile(
        leading: const Icon(CupertinoIcons.person_crop_circle, color: Colors.grey),
        title: const Text('الحساب الحالي'),
        subtitle: Text(
          driveService.currentUser?.email ?? 'متصل بنجاح',
          style: const TextStyle(color: AppleTheme.successColor, fontWeight: FontWeight.w600),
        ),
        trailing: TextButton(
          onPressed: () async {
            await driveService.signOut();
          },
          child: const Text('تسجيل الخروج', style: TextStyle(color: Colors.red)),
        ),
      );
    } else {
      return ListTile(
        leading: const Icon(CupertinoIcons.person_crop_circle, color: Colors.grey),
        title: const Text('جوجل درايف'),
        subtitle: const Text('غير متصل', style: TextStyle(color: Colors.grey)),
        trailing: TextButton(
          onPressed: () async {
            final success = await driveService.signIn();
            if (success) {
              await driveService.createProductManagerFolder();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('تم تسجيل الدخول بنجاح! جاري فحص البيانات السحابية...'),
                    backgroundColor: AppleTheme.successColor,
                  ),
                );
                // Trigger cloud import
                _startCloudImport();
              }
            } else {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('فشل تسجيل الدخول. يرجى المحاولة مرة أخرى.'),
                    backgroundColor: AppleTheme.dangerColor,
                  ),
                );
              }
            }
          },
          child: const Text('ربط الحساب', style: TextStyle(color: AppleTheme.primaryColor)),
        ),
      );
    }
  }

  void _startCloudImport() {
    // Show import progress dialog
    showCupertinoDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Consumer(
        builder: (context, dialogRef, _) {
          final importState = dialogRef.watch(cloudImportProvider);

          if (importState.isComplete) {
            return CupertinoAlertDialog(
              title: Text(
                importState.success == true ? 'اكتمل الاستيراد' : 'نتيجة الفحص',
              ),
              content: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      importState.success == true
                          ? CupertinoIcons.checkmark_circle_fill
                          : CupertinoIcons.exclamationmark_circle_fill,
                      color: importState.success == true
                          ? AppleTheme.successColor
                          : AppleTheme.warningColor,
                      size: 40,
                    ),
                    const SizedBox(height: 12),
                    Text(importState.message, style: const TextStyle(fontSize: 13)),
                    if (importState.importedCount > 0) ...[
                      const SizedBox(height: 8),
                      Text(
                        'عدد المنتجات المستوردة: ${importState.importedCount}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: AppleTheme.successColor,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                CupertinoDialogAction(
                  child: const Text('تم'),
                  onPressed: () {
                    dialogRef.read(cloudImportProvider.notifier).reset();
                    Navigator.pop(dialogContext);
                  },
                ),
              ],
            );
          }

          // Still importing — show progress
          return CupertinoAlertDialog(
            title: const Text('جاري فحص واستيراد البيانات...'),
            content: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CupertinoActivityIndicator(radius: 14),
                  const SizedBox(height: 12),
                  Text(
                    importState.message,
                    style: const TextStyle(fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    // Start the import process
    ref.read(cloudImportProvider.notifier).importFromDrive();
  }

  Widget _buildInputRow(String label, TextEditingController controller, IconData icon, {bool isPassword = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey),
          const SizedBox(width: 14),
          Expanded(
            child: TextField(
              controller: controller,
              obscureText: isPassword,
              decoration: InputDecoration(
                labelText: label,
                isDense: true,
                border: InputBorder.none,
                filled: false,
                contentPadding: EdgeInsets.zero,
              ),
              style: const TextStyle(fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSwitchTile({required String title, required bool value, required ValueChanged<bool> onChanged}) {
    return SwitchListTile.adaptive(
      activeColor: AppleTheme.primaryColor,
      title: Text(title, style: const TextStyle(fontSize: 15)),
      value: value,
      onChanged: onChanged,
    );
  }

  Widget _buildDropdownTile({
    required String title,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return ListTile(
      title: Text(title),
      trailing: DropdownButton<String>(
        value: value,
        underline: const SizedBox(),
        items: items.map((val) => DropdownMenuItem(value: val, child: Text(val))).toList(),
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildActionTile({required String title, required IconData icon, required VoidCallback onTap}) {
    return ListTile(
      leading: Icon(icon, color: AppleTheme.primaryColor, size: 20),
      title: Text(title),
      trailing: const Icon(CupertinoIcons.chevron_left, size: 14, color: Colors.grey),
      onTap: onTap,
    );
  }

  void _showOAuthHelpDialog(BuildContext context) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('خطوات إعداد Google OAuth للويب والجوال'),
        content: const SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 12),
              Text(
                'لتتمكن من ربط التطبيق مع Google Drive بالكامل على الويب والجوال، يرجى القيام بالتالي:',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, height: 1.3),
                textAlign: TextAlign.start,
              ),
              SizedBox(height: 8),
              Text(
                '١. اذهب إلى Google Cloud Console وقم بإنشاء مشروع جديد.\n'
                '٢. قم بتفعيل Google Drive API و Google Sheets API للمشروع.\n'
                '٣. قم بتهيئة شاشة موافقة OAuth (OAuth Consent Screen).\n'
                '٤. قم بإنشاء بيانات اعتماد (Credentials) من نوع "Web application client ID" أو العميل الملائم لمنصتك.\n'
                '٥. أضف الدومين الحالي لقائمة "Authorized JavaScript origins" و "Authorized redirect URIs".\n'
                '٦. انسخ الـ Client ID والصقه في الخانة المخصصة بالأعلى ثم اضغط حفظ.',
                style: TextStyle(fontSize: 12, height: 1.45),
                textAlign: TextAlign.start,
              ),
            ],
          ),
        ),
        actions: [
          CupertinoDialogAction(
            child: const Text('فهمت'),
            onPressed: () => Navigator.pop(context),
          )
        ],
      ),
    );
  }

  List<Widget> _buildTemplatesSection(AsyncValue<List<AiTemplate>> templatesAsync) {
    return [
      templatesAsync.when(
        data: (templatesList) => _buildCleanCard(
          templatesList.map((temp) => _buildTemplateTile(temp)).toList() + [
            ListTile(
              leading: const Icon(CupertinoIcons.add, color: AppleTheme.primaryColor),
              title: const Text('إضافة قالب مخصص جديد...', style: TextStyle(color: AppleTheme.primaryColor, fontWeight: FontWeight.w600)),
              onTap: () => _addNewTemplateDialog(context),
            )
          ]
        ),
        loading: () => const Center(
          child: Padding(
            padding: EdgeInsets.all(16.0),
            child: CupertinoActivityIndicator(),
          ),
        ),
        error: (err, stack) => Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text('خطأ في تحميل القوالب: $err', style: const TextStyle(color: Colors.red)),
        ),
      ),
    ];
  }

  Widget _buildDefaultTemplatesSection(AsyncValue<List<AiTemplate>> templatesAsync) {
    return templatesAsync.when(
      data: (templatesList) {
        if (templatesList.isEmpty) {
          return _buildCleanCard([
            const ListTile(
              leading: Icon(CupertinoIcons.info_circle, color: Colors.grey),
              title: Text('لا توجد قوالب بعد'),
              subtitle: Text('أضف قوالب من القسم أدناه ثم عُد لاختيار الافتراضي'),
            ),
          ]);
        }

        return _buildCleanCard([
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Icon(CupertinoIcons.checkmark_shield_fill, size: 18, color: AppleTheme.primaryColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'اختر القوالب التي ستكون محددة تلقائياً عند إضافة منتج جديد (${_selectedTemplateIds.length}/$_defaultImageCount)',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
          ...templatesList.map((template) {
            final isSelected = _selectedTemplateIds.contains(template.id);
            final canSelect = _selectedTemplateIds.length < _defaultImageCount || isSelected;
            return ListTile(
              leading: Icon(
                isSelected
                    ? CupertinoIcons.checkmark_circle_fill
                    : CupertinoIcons.circle,
                color: isSelected
                    ? Colors.deepPurpleAccent
                    : (canSelect ? Colors.grey : Colors.grey.withOpacity(0.3)),
                size: 22,
              ),
              title: Text(
                template.name,
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected
                      ? Colors.deepPurpleAccent
                      : (canSelect ? null : Colors.grey.withOpacity(0.5)),
                ),
              ),
              subtitle: Text(template.description, maxLines: 1, overflow: TextOverflow.ellipsis),
              onTap: () {
                setState(() {
                  if (isSelected) {
                    _selectedTemplateIds.remove(template.id);
                  } else if (canSelect) {
                    _selectedTemplateIds.add(template.id);
                  }
                });
              },
            );
          }),
        ]);
      },
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: CupertinoActivityIndicator(),
        ),
      ),
      error: (err, stack) => Padding(
        padding: const EdgeInsets.all(16.0),
        child: Text('خطأ: $err', style: const TextStyle(color: Colors.red)),
      ),
    );
  }

  Widget _buildTemplateTile(AiTemplate template) {
    return ListTile(
      title: Text(template.name, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(template.description),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(CupertinoIcons.trash, color: Colors.red, size: 18),
            onPressed: () => _deleteTemplateConfirm(context, template),
          ),
          const Icon(CupertinoIcons.pencil, color: Colors.grey, size: 18),
        ],
      ),
      onTap: () => _editTemplateDialog(context, template),
    );
  }

  void _deleteTemplateConfirm(BuildContext context, AiTemplate template) {
    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('حذف القالب'),
        content: Text('هل أنت متأكد من رغبتك في حذف قالب "${template.name}"؟'),
        actions: [
          CupertinoDialogAction(
            child: const Text('إلغاء'),
            onPressed: () => Navigator.pop(context),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () {
              ref.read(aiTemplatesProvider.notifier).deleteTemplate(template.id);
              Navigator.pop(context);
            },
            child: const Text('حذف'),
          ),
        ],
      ),
    );
  }

  void _editTemplateDialog(BuildContext context, AiTemplate template) {
    final nameController = TextEditingController(text: template.name);
    final descController = TextEditingController(text: template.description);
    final promptController = TextEditingController(text: template.prompt);
    final typeController = TextEditingController(text: template.type);

    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('تعديل قالب الذكاء الاصطناعي'),
        content: Column(
          children: [
            const SizedBox(height: 12),
            CupertinoTextField(controller: nameController, placeholder: 'اسم القالب'),
            const SizedBox(height: 8),
            CupertinoTextField(controller: descController, placeholder: 'الوصف العريض'),
            const SizedBox(height: 8),
            CupertinoTextField(controller: promptController, placeholder: 'البرومبت Prompt بالكامل', maxLines: 4),
            const SizedBox(height: 8),
            CupertinoTextField(controller: typeController, placeholder: 'نوع القالب (مثال: image)'),
          ],
        ),
        actions: [
          CupertinoDialogAction(
            child: const Text('إلغاء'),
            onPressed: () => Navigator.pop(context),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () {
              if (nameController.text.isNotEmpty) {
                final updated = template.copyWith(
                  name: nameController.text,
                  description: descController.text,
                  prompt: promptController.text,
                  type: typeController.text.isNotEmpty ? typeController.text : 'image',
                );
                ref.read(aiTemplatesProvider.notifier).addOrUpdateTemplate(updated);
                Navigator.pop(context);
              }
            },
            child: const Text('حفظ'),
          )
        ],
      ),
    );
  }

  void _testGoogleServices(BuildContext context) async {
    final driveService = ref.read(googleDriveServiceProvider);
    if (!driveService.isSignedIn) {
      showCupertinoDialog(
        context: context,
        builder: (context) => CupertinoAlertDialog(
          title: const Text('فشل الاتصال'),
          content: const Text('يرجى تسجيل الدخول وربط حساب Google Drive أولاً من الإعدادات.'),
          actions: [
            CupertinoDialogAction(
              child: const Text('تم'),
              onPressed: () => Navigator.pop(context),
            )
          ],
        ),
      );
      return;
    }

    showCupertinoDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const CupertinoAlertDialog(
        content: Row(
          children: [
            CupertinoActivityIndicator(),
            SizedBox(width: 16),
            Text('جاري التحقق والاتصال...'),
          ],
        ),
      ),
    );

    final folderId = await driveService.createProductManagerFolder();
    
    if (context.mounted) {
      Navigator.pop(context); // Dismiss loading dialog
      
      if (folderId != null) {
        showCupertinoDialog(
          context: context,
          builder: (context) => CupertinoAlertDialog(
            title: const Text('نجاح الاتصال'),
            content: Text('تم التحقق من ربط حسابك وبناء المجلد الرئيسي "Product Manager" في السحاب بنجاح!\n\nمعرف الملف: $folderId'),
            actions: [
              CupertinoDialogAction(
                child: const Text('تم'),
                onPressed: () => Navigator.pop(context),
              )
            ],
          ),
        );
      } else {
        showCupertinoDialog(
          context: context,
          builder: (context) => CupertinoAlertDialog(
            title: const Text('خطأ في الاتصال'),
            content: const Text('تعذر إنشاء أو العثور على مجلد "Product Manager" في الحساب السحابي المصادق.'),
            actions: [
              CupertinoDialogAction(
                child: const Text('موافق'),
                onPressed: () => Navigator.pop(context),
              )
            ],
          ),
        );
      }
    }
  }

  void _addNewTemplateDialog(BuildContext context) {
    final nameController = TextEditingController();
    final descController = TextEditingController();
    final promptController = TextEditingController();
    final typeController = TextEditingController(text: 'image');

    showCupertinoDialog(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('إضافة قالب ذكاء اصطناعي جديد'),
        content: Column(
          children: [
            const SizedBox(height: 12),
            CupertinoTextField(controller: nameController, placeholder: 'اسم القالب'),
            const SizedBox(height: 8),
            CupertinoTextField(controller: descController, placeholder: 'الوصف العريض'),
            const SizedBox(height: 8),
            CupertinoTextField(controller: promptController, placeholder: 'البرومبت Prompt بالكامل', maxLines: 4),
            const SizedBox(height: 8),
            CupertinoTextField(controller: typeController, placeholder: 'نوع القالب (مثال: image)'),
          ],
        ),
        actions: [
          CupertinoDialogAction(
            child: const Text('إلغاء'),
            onPressed: () => Navigator.pop(context),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () {
              if (nameController.text.isNotEmpty) {
                final newTemplate = AiTemplate(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  name: nameController.text,
                  description: descController.text,
                  prompt: promptController.text,
                  type: typeController.text.isNotEmpty ? typeController.text : 'image',
                );
                ref.read(aiTemplatesProvider.notifier).addOrUpdateTemplate(newTemplate);
                Navigator.pop(context);
              }
            },
            child: const Text('إضافة'),
          )
        ],
      ),
    );
  }
}
