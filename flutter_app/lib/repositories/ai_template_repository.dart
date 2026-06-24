import 'package:hive_flutter/hive_flutter.dart';
import '../models/ai_template.dart';
import '../models/ai_template_adapter.dart';

abstract class AiTemplateRepository {
  Future<void> init();
  Future<List<AiTemplate>> getAllTemplates();
  Future<void> saveTemplate(AiTemplate template);
  Future<void> deleteTemplate(String id);
}

class HiveAiTemplateRepository implements AiTemplateRepository {
  Box<AiTemplate>? _box;
  bool _initialized = false;

  @override
  Future<void> init() async {
    if (_initialized) return;
    await Hive.initFlutter();
    
    // Register adapter 1 if not registered
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(AiTemplateAdapter());
    }
    
    _box = await Hive.openBox<AiTemplate>('ai_templates_box');
    _initialized = true;

    // Seed default templates if empty
    if (_box!.isEmpty) {
      await _seedDefaultTemplates();
    }
  }

  Future<void> _seedDefaultTemplates() async {
    final defaults = [
      AiTemplate(
        id: 'white_background',
        name: 'الخلفية البيضاء الناصعة',
        description: 'إزالة أي عناصر لإنشاء صورة تجارية بخلفية بيضاء',
        prompt: 'Create a clean e-commerce product photo with a pure bright white background. Keep the product accurate, sharp, centered, and realistic. Improve lighting and remove shadows or distractions.',
        type: 'image',
      ),
      AiTemplate(
        id: 'lifestyle',
        name: 'صورة لايف ستايل',
        description: 'وضع المنتج في بيئة راقية تناسب التسويق',
        prompt: 'Create a realistic lifestyle product image suitable for online marketing. Place the product in a clean premium environment that matches its category. Keep the product accurate and visually appealing.',
        type: 'image',
      ),
    ];
    for (final template in defaults) {
      await _box!.put(template.id, template);
    }
  }

  @override
  Future<List<AiTemplate>> getAllTemplates() async {
    await init();
    return _box?.values.toList() ?? [];
  }

  @override
  Future<void> saveTemplate(AiTemplate template) async {
    await init();
    await _box?.put(template.id, template);
  }

  @override
  Future<void> deleteTemplate(String id) async {
    await init();
    await _box?.delete(id);
  }
}
