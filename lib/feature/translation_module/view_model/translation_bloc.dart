import 'dart:async';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:google_mlkit_language_id/google_mlkit_language_id.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';

part 'translation_event.dart';
part 'translation_state.dart';

class TranslationBloc extends Bloc<TranslationEvent, TranslationState> {
  final LanguageIdentifier _languageIdentifier = LanguageIdentifier(confidenceThreshold: 0.5);
  final Map<String, OnDeviceTranslator> _translatorCache = {};
  final OnDeviceTranslatorModelManager _modelManager = OnDeviceTranslatorModelManager();

  Timer? _debounceTimer;

  TranslationBloc() : super(const TranslationState()) {
    on<TextInputChanged>(_onTextInputChanged);
    on<DetectLanguageRequested>(_onDetectLanguageRequested);
    on<TranslationRequested>(_onTranslationRequested);
    on<TargetLanguageChanged>(_onTargetLanguageChanged);
    on<SwapLanguagesRequested>(_onSwapLanguagesRequested);
    on<DownloadModelRequested>(_onDownloadModelRequested);
    on<CheckDownloadedModelsRequested>(_onCheckDownloadedModels);
    on<DeleteModelRequested>(_onDeleteModelRequested);
    on<ClearAllRequested>(_onClearAll);

    // Load downloaded models on init
    add(const CheckDownloadedModelsRequested());
  }

  // ──────────────────────────────────────────────
  // Handlers
  // ──────────────────────────────────────────────

  void _onTextInputChanged(TextInputChanged event, Emitter<TranslationState> emit) {
    _debounceTimer?.cancel();
    emit(state.copyWith(
      inputText: event.text,
      translatedText: '',
      detectedLanguage: '',
      detectedLanguageName: '',
      status: TranslationStatus.initial,
      errorMessage: null,
    ));

    if (event.text.trim().isEmpty) return;

    // Auto-detect after 600ms debounce
    _debounceTimer = Timer(const Duration(milliseconds: 600), () {
      if (!isClosed) add(const DetectLanguageRequested());
    });
  }

  Future<void> _onDetectLanguageRequested(
      DetectLanguageRequested event,
      Emitter<TranslationState> emit,
      ) async {
    if (state.inputText.trim().isEmpty) return;

    emit(state.copyWith(status: TranslationStatus.detecting, errorMessage: null));

    try {
      final String langCode =
      await _languageIdentifier.identifyLanguage(state.inputText);

      if (langCode == 'und') {
        emit(state.copyWith(
          status: TranslationStatus.failure,
          errorMessage: 'Could not detect language. Please add more text.',
        ));
        return;
      }

      final langName = _getLanguageName(langCode);
      final confidence = await _getConfidence(state.inputText, langCode);

      emit(state.copyWith(
        detectedLanguage: langCode,
        detectedLanguageName: langName,
        detectionConfidence: confidence,
        status: TranslationStatus.initial,
        errorMessage: null,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: TranslationStatus.failure,
        errorMessage: 'Language detection failed: ${e.toString()}',
      ));
    }
  }

  Future<void> _onTranslationRequested(
      TranslationRequested event,
      Emitter<TranslationState> emit,
      ) async {
    if (state.inputText.trim().isEmpty) return;

    // Ensure language is detected first
    String sourceCode = state.detectedLanguage;
    if (sourceCode.isEmpty) {
      emit(state.copyWith(status: TranslationStatus.detecting));
      try {
        sourceCode = await _languageIdentifier.identifyLanguage(state.inputText);
        if (sourceCode == 'und') {
          emit(state.copyWith(
            status: TranslationStatus.failure,
            errorMessage: 'Unable to detect source language.',
          ));
          return;
        }
        final langName = _getLanguageName(sourceCode);
        final confidence = await _getConfidence(state.inputText, sourceCode);
        emit(state.copyWith(
          detectedLanguage: sourceCode,
          detectedLanguageName: langName,
          detectionConfidence: confidence,
        ));
      } catch (e) {
        emit(state.copyWith(
          status: TranslationStatus.failure,
          errorMessage: 'Language detection failed.',
        ));
        return;
      }
    }

    if (sourceCode == state.targetLanguageCode) {
      emit(state.copyWith(
        translatedText: state.inputText,
        status: TranslationStatus.success,
      ));
      return;
    }

    emit(state.copyWith(status: TranslationStatus.translating, errorMessage: null));

    try {
      final translator = _getOrCreateTranslator(sourceCode, state.targetLanguageCode);
      final translated = await translator.translateText(state.inputText);

      emit(state.copyWith(
        translatedText: translated,
        status: TranslationStatus.success,
        errorMessage: null,
      ));
    } on Exception catch (e) {
      final msg = e.toString().toLowerCase();
      if (msg.contains('model') || msg.contains('download')) {
        emit(state.copyWith(
          status: TranslationStatus.failure,
          errorMessage:
          'Translation model not available. Download it from the Models screen.',
        ));
      } else {
        emit(state.copyWith(
          status: TranslationStatus.failure,
          errorMessage: 'Translation failed: ${e.toString()}',
        ));
      }
    }
  }

  void _onTargetLanguageChanged(
      TargetLanguageChanged event,
      Emitter<TranslationState> emit,
      ) {
    emit(state.copyWith(
      targetLanguageCode: event.languageCode,
      translatedText: '',
      status: TranslationStatus.initial,
      errorMessage: null,
    ));
  }

  Future<void> _onSwapLanguagesRequested(
      SwapLanguagesRequested event,
      Emitter<TranslationState> emit,
      ) async {
    if (state.detectedLanguage.isEmpty) return;

    final newInputText = state.translatedText.isNotEmpty ? state.translatedText : state.inputText;
    final newTargetCode = state.detectedLanguage;
    final newSourceCode = state.targetLanguageCode;

    emit(state.copyWith(
      inputText: newInputText,
      targetLanguageCode: newTargetCode,
      detectedLanguage: newSourceCode,
      detectedLanguageName: _getLanguageName(newSourceCode),
      translatedText: '',
      status: TranslationStatus.initial,
    ));

    if (newInputText.isNotEmpty) {
      add(const TranslationRequested());
    }
  }

  Future<void> _onDownloadModelRequested(
      DownloadModelRequested event,
      Emitter<TranslationState> emit,
      ) async {
    final updated = Map<String, ModelDownloadStatus>.from(state.modelDownloadStatuses);
    updated[event.languageCode] = ModelDownloadStatus.downloading;
    emit(state.copyWith(modelDownloadStatuses: updated));

    try {
      final language = BCP47Code.fromRawValue(event.languageCode);
      await _modelManager.downloadModel(
        language!.bcpCode,
        isWifiRequired: false,
      );
      updated[event.languageCode] = ModelDownloadStatus.downloaded;
      final downloadedModels = Set<String>.from(state.downloadedModels)
        ..add(event.languageCode);
      emit(state.copyWith(
        modelDownloadStatuses: updated,
        downloadedModels: downloadedModels,
      ));
    } catch (_) {
      updated[event.languageCode] = ModelDownloadStatus.failed;
      emit(state.copyWith(modelDownloadStatuses: updated));
    }
  }

  Future<void> _onCheckDownloadedModels(
      CheckDownloadedModelsRequested event,
      Emitter<TranslationState> emit,
      ) async {
    final Set<String> downloaded = {};
    for (final lang in supportedLanguages.keys) {
      try {
        final language = BCP47Code.fromRawValue(lang);
        final isDownloaded = await _modelManager.isModelDownloaded(language!.bcpCode);
        if (isDownloaded) downloaded.add(lang);
      } catch (_) {}
    }
    emit(state.copyWith(downloadedModels: downloaded));
  }

  Future<void> _onDeleteModelRequested(
      DeleteModelRequested event,
      Emitter<TranslationState> emit,
      ) async {
    try {
      final language = BCP47Code.fromRawValue(event.languageCode);

      await _modelManager.deleteModel(language!.bcpCode);
      final downloadedModels = Set<String>.from(state.downloadedModels)
        ..remove(event.languageCode);
      final updated = Map<String, ModelDownloadStatus>.from(state.modelDownloadStatuses);
      updated[event.languageCode] = ModelDownloadStatus.idle;
      emit(state.copyWith(
        downloadedModels: downloadedModels,
        modelDownloadStatuses: updated,
      ));
    } catch (_) {}
  }

  void _onClearAll(ClearAllRequested event, Emitter<TranslationState> emit) {
    _debounceTimer?.cancel();
    emit(state.copyWith(
      inputText: '',
      translatedText: '',
      detectedLanguage: '',
      detectedLanguageName: '',
      detectionConfidence: 0.0,
      status: TranslationStatus.initial,
      errorMessage: null,
    ));
  }

  // ──────────────────────────────────────────────
  // Helpers
  // ──────────────────────────────────────────────

  OnDeviceTranslator _getOrCreateTranslator(String source, String target) {
    final key = '${source}_$target';
    return _translatorCache.putIfAbsent(
      key,
          () => OnDeviceTranslator(
        sourceLanguage: TranslateLanguage.values.firstWhere(
              (l) => l.bcpCode == source,
          orElse: () => TranslateLanguage.english,
        ),
        targetLanguage: TranslateLanguage.values.firstWhere(
              (l) => l.bcpCode == target,
          orElse: () => TranslateLanguage.spanish,
        ),
      ),
    );
  }

  Future<double> _getConfidence(String text, String expectedCode) async {
    try {
      final List<IdentifiedLanguage> candidates =
      await _languageIdentifier.identifyPossibleLanguages(text);
      final match = candidates.firstWhere(
            (c) => c.languageTag == expectedCode,
        orElse: () => IdentifiedLanguage(languageTag: expectedCode, confidence: 0.5),
      );
      return match.confidence;
    } catch (_) {
      return 0.5;
    }
  }

  String _getLanguageName(String code) {
    return supportedLanguages[code] ?? code.toUpperCase();
  }

  @override
  Future<void> close() {
    _debounceTimer?.cancel();
    _languageIdentifier.close();
    for (final t in _translatorCache.values) {
      t.close();
    }
    return super.close();
  }
}

/// Supported languages map: BCP-47 code → display name
const Map<String, String> supportedLanguages = {
  'af': 'Afrikaans', 'ar': 'Arabic', 'be': 'Belarusian', 'bg': 'Bulgarian',
  'bn': 'Bengali', 'ca': 'Catalan', 'cs': 'Czech', 'cy': 'Welsh',
  'da': 'Danish', 'de': 'German', 'el': 'Greek', 'en': 'English',
  'eo': 'Esperanto', 'es': 'Spanish', 'et': 'Estonian', 'fa': 'Persian',
  'fi': 'Finnish', 'fr': 'French', 'ga': 'Irish', 'gl': 'Galician',
  'gu': 'Gujarati', 'he': 'Hebrew', 'hi': 'Hindi', 'hr': 'Croatian',
  'ht': 'Haitian Creole', 'hu': 'Hungarian', 'id': 'Indonesian',
  'is': 'Icelandic', 'it': 'Italian', 'ja': 'Japanese', 'ka': 'Georgian',
  'kn': 'Kannada', 'ko': 'Korean', 'lt': 'Lithuanian', 'lv': 'Latvian',
  'mk': 'Macedonian', 'mr': 'Marathi', 'ms': 'Malay', 'mt': 'Maltese',
  'nl': 'Dutch', 'no': 'Norwegian', 'pl': 'Polish', 'pt': 'Portuguese',
  'ro': 'Romanian', 'ru': 'Russian', 'sk': 'Slovak', 'sl': 'Slovenian',
  'sq': 'Albanian', 'sr': 'Serbian', 'sv': 'Swedish', 'sw': 'Swahili',
  'ta': 'Tamil', 'te': 'Telugu', 'th': 'Thai', 'tl': 'Filipino',
  'tr': 'Turkish', 'uk': 'Ukrainian', 'ur': 'Urdu', 'vi': 'Vietnamese',
  'zh': 'Chinese', 'zu': 'Zulu',
};