import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ConfigService {
  bool _initialized = false;

  /// Initializes the dotenv system and loads configuration.
  /// Catching exceptions ensures that missing or invalid asset configurations
  /// do not crash the app initialization path.
  Future<void> init() async {
    if (_initialized) return;
    try {
      await dotenv.load(fileName: ".env");
      _initialized = true;
      debugPrint("ConfigService: Successfully loaded .env file from assets.");
    } catch (e) {
      debugPrint("ConfigService Graceful Warning: Failed to load .env file: $e. "
                 "Will fall back to build-time or UI-defined keys.");
    }
  }

  /// Exposes the GEMINI_API_KEY with fallback logic.
  /// If the environment file key is missing or is left at default placeholder,
  /// it falls back to compile-time variables.
  String get geminiApiKey {
    String? envValue;
    if (_initialized) {
      envValue = dotenv.env['GEMINI_API_KEY'];
    }
    if (envValue == null || 
        envValue.isEmpty || 
        envValue == 'YOUR_GEMINI_API_KEY_HERE') {
      return const String.fromEnvironment('GEMINI_API_KEY');
    }
    return envValue;
  }

  /// Exposes the GOOGLE_CLIENT_ID with fallback logic.
  /// If the environment file key is missing or is left at default placeholder,
  /// it falls back to compile-time variables.
  String get googleClientId {
    String? envValue;
    if (_initialized) {
      envValue = dotenv.env['GOOGLE_CLIENT_ID'];
    }
    if (envValue == null || 
        envValue.isEmpty || 
        envValue == 'YOUR_GOOGLE_CLIENT_ID_HERE') {
      return const String.fromEnvironment('GOOGLE_CLIENT_ID');
    }
    return envValue;
  }
}
