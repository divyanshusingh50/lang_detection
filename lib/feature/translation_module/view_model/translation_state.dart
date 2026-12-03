part of 'translation_bloc.dart';

enum TranslationStatus { initial, detecting, translating, success, failure }

enum ModelDownloadStatus { idle, downloading, downloaded, failed }

class TranslationState extends Equatable {
  final String inputText;
  final String translatedText;
  final String detectedLanguage;
  final String detectedLanguageName;
  final double detectionConfidence;
  final String targetLanguageCode;
  final TranslationStatus status;
  final String? errorMessage;
  final Set<String> downloadedModels;
  final Map<String, ModelDownloadStatus> modelDownloadStatuses;

  const TranslationState({
    this.inputText = '',
    this.translatedText = '',
    this.detectedLanguage = '',
    this.detectedLanguageName = '',
    this.detectionConfidence = 0.0,
    this.targetLanguageCode = 'es',
    this.status = TranslationStatus.initial,
    this.errorMessage,
    this.downloadedModels = const {},
    this.modelDownloadStatuses = const {},
  });

  bool get isDetecting => status == TranslationStatus.detecting;
  bool get isTranslating => status == TranslationStatus.translating;
  bool get hasResult => status == TranslationStatus.success && translatedText.isNotEmpty;
  bool get hasError => status == TranslationStatus.failure;
  bool get hasDetectedLanguage => detectedLanguage.isNotEmpty;

  TranslationState copyWith({
    String? inputText,
    String? translatedText,
    String? detectedLanguage,
    String? detectedLanguageName,
    double? detectionConfidence,
    String? targetLanguageCode,
    TranslationStatus? status,
    String? errorMessage,
    Set<String>? downloadedModels,
    Map<String, ModelDownloadStatus>? modelDownloadStatuses,
  }) {
    return TranslationState(
      inputText: inputText ?? this.inputText,
      translatedText: translatedText ?? this.translatedText,
      detectedLanguage: detectedLanguage ?? this.detectedLanguage,
      detectedLanguageName: detectedLanguageName ?? this.detectedLanguageName,
      detectionConfidence: detectionConfidence ?? this.detectionConfidence,
      targetLanguageCode: targetLanguageCode ?? this.targetLanguageCode,
      status: status ?? this.status,
      errorMessage: errorMessage,
      downloadedModels: downloadedModels ?? this.downloadedModels,
      modelDownloadStatuses: modelDownloadStatuses ?? this.modelDownloadStatuses,
    );
  }

  @override
  List<Object?> get props => [
    inputText,
    translatedText,
    detectedLanguage,
    detectedLanguageName,
    detectionConfidence,
    targetLanguageCode,
    status,
    errorMessage,
    downloadedModels,
    modelDownloadStatuses,
  ];
}