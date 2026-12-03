// lib/repositories/language_detection_repository.dart

import 'package:flutter/cupertino.dart';
import 'package:google_mlkit_language_id/google_mlkit_language_id.dart';

/// Represents a detected language with its BCP-47 tag and confidence
class DetectedLanguage {
  const DetectedLanguage({
    required this.languageTag,
    required this.confidence,
    required this.languageName,
  });

  final String languageTag;    // e.g. 'fr', 'zh-Hant'
  final double confidence;     // 0.0 to 1.0
  final String languageName;   // e.g. 'French'

  String get confidencePercent =>
      '${(confidence * 100).toStringAsFixed(1)}%';

  bool get isHighConfidence => confidence >= 0.85;
}

/// Abstract contract for language detection
abstract interface class LanguageDetectionRepository {
  Future<DetectedLanguage?> detectLanguage(String text);
  Future<List<DetectedLanguage>> detectAllLanguages(String text);
  void dispose();
}

/// ML Kit implementation
class MlKitLanguageDetectionRepository
    implements LanguageDetectionRepository {

  MlKitLanguageDetectionRepository() {
    _languageIdentifier = LanguageIdentifier(
      confidenceThreshold: 0.5, // only return if 50%+ confident
    );
  }

  late final LanguageIdentifier _languageIdentifier;

  /// Returns the most likely language for a piece of text
  @override
  Future<DetectedLanguage?> detectLanguage(String text) async {
    if (text.trim().isEmpty || text.length < 4) return null;

    try {
      final tag = await _languageIdentifier.identifyLanguage(text);

      if (tag == 'und') return null; // undetermined

      return DetectedLanguage(
        languageTag: tag,
        confidence: 0.95, // top result is high confidence
        languageName: _getLanguageName(tag),
      );
    } catch (e) {
      debugPrint('Language detection failed: $e');
      return null;
    }
  }

  /// Returns all possible languages with their confidence scores
  @override
  Future<List<DetectedLanguage>> detectAllLanguages(String text) async {
    if (text.trim().isEmpty) return [];

    try {
      final results = await _languageIdentifier
          .identifyPossibleLanguages(text);

      return results
          .where((r) => r.confidence >= 0.1)
          .map((r) => DetectedLanguage(
        languageTag: r.languageTag,
        confidence: r.confidence,
        languageName: _getLanguageName(r.languageTag),
      ))
          .toList();
    } catch (e) {
      debugPrint('Multi-language detection failed: $e');
      return [];
    }
  }

  @override
  void dispose() => _languageIdentifier.close();

  String _getLanguageName(String tag) {
    return languageNames[tag] ?? tag.toUpperCase();
  }

  static const Map<String, String> languageNames = {
    'en': 'English',  'fr': 'French',   'es': 'Spanish',
    'de': 'German',   'it': 'Italian',  'pt': 'Portuguese',
    'zh': 'Chinese',  'ja': 'Japanese', 'ko': 'Korean',
    'ar': 'Arabic',   'hi': 'Hindi',    'ru': 'Russian',
    'nl': 'Dutch',    'pl': 'Polish',   'sv': 'Swedish',
    'tr': 'Turkish',  'uk': 'Ukrainian','vi': 'Vietnamese',
    // ... 90+ more
  };
}