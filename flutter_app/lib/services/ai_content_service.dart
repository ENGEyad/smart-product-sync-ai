import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/product.dart';
import 'config_service.dart';

class AiContentService extends ChangeNotifier {
  final ConfigService? configService;
  String _apiKey = '';
  bool _isEnabled = true;

  AiContentService({this.configService}) {
    _apiKey = configService?.geminiApiKey ?? const String.fromEnvironment('GEMINI_API_KEY');
  }

  String get apiKey => _apiKey;
  bool get isEnabled => _isEnabled;

  void configure({required String key, required bool enabled}) {
    if (key.isNotEmpty) {
      _apiKey = key;
    } else {
      _apiKey = configService?.geminiApiKey ?? const String.fromEnvironment('GEMINI_API_KEY');
    }
    _isEnabled = enabled;
    notifyListeners();
  }

  /// Use official google_generative_ai API to generate rich descriptions
  Future<Product> generateMarketingContent(Product inputProduct) async {
    if (!_isEnabled || _apiKey.isEmpty) {
      debugPrint('AI Generation is disabled or API Key is missing');
      return inputProduct;
    }

    try {
      final model = GenerativeModel(model: 'gemini-3.5-flash', apiKey: _apiKey);
      
      final prompt = '''
      You are an expert marketing copywriter for high-end retail and online shops.
      Given the following raw product parameters, generate a complete marketing suite in BOTH Arabic and English.
      Format the response strictly as a JSON object containing the specified keys. Do not include any copy, preamble, or markdown surrounding the JSON.

      PRODUCT SPECIFICATIONS:
      - SKU: ${inputProduct.sku}
      - Name: ${inputProduct.productName}
      - Material: ${inputProduct.material}
      - Size: ${inputProduct.size}
      - Weight: ${inputProduct.weight}
      - Color: ${inputProduct.color}
      - Features: ${inputProduct.features}
      - Country of Origin: ${inputProduct.countryOfOrigin}
      - Price: \$${inputProduct.price}
      - Additional Notes: ${inputProduct.notes}

      REQUIRED JSON STRUCTURE:
      {
        "name_ar": "Localized high-end Arabic name",
        "name_en": "Localized high-end English name",
        "description_ar": "Detailed Arabic rich promotional marketing description",
        "description_en": "Detailed English rich promotional marketing description",
        "short_description_ar": "Short, punchy Arabic tagline description suitable for cards",
        "short_description_en": "Short, punchy English tagline description suitable for cards",
        "product_page_title_ar": "Search engine optimized (SEO) Arabic page title",
        "product_page_title_en": "Search engine optimized (SEO) English page title",
        "product_page_description_ar": "SEO meta-description in Arabic",
        "product_page_description_en": "SEO meta-description in English",
        "product_page_url": "slugified-url-ending-with-sku"
      }
      ''';

      final response = await model.generateContent([Content.text(prompt)]);
      final text = response.text;
      if (text != null && text.isNotEmpty) {
        // Clean markdown backticks if returned
        final cleanText = text.replaceAll('```json', '').replaceAll('```', '').trim();
        final Map<String, dynamic> generated = jsonDecode(cleanText);

        return inputProduct.copyWith(
          nameAr: generated['name_ar'] ?? '',
          nameEn: generated['name_en'] ?? '',
          descriptionAr: generated['description_ar'] ?? '',
          descriptionEn: generated['description_en'] ?? '',
          shortDescriptionAr: generated['short_description_ar'] ?? '',
          shortDescriptionEn: generated['short_description_en'] ?? '',
          productPageTitleAr: generated['product_page_title_ar'] ?? '',
          productPageTitleEn: generated['product_page_title_en'] ?? '',
          productPageDescriptionAr: generated['product_page_description_ar'] ?? '',
          productPageDescriptionEn: generated['product_page_description_en'] ?? '',
          productPageUrl: generated['product_page_url'] ?? '',
        );
      }
    } catch (e) {
      debugPrint('AI Content Generation Error: $e');
    }

    // Return original if failed
    return inputProduct;
  }
}
