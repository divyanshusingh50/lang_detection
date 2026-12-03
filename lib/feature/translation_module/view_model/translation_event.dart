part of 'translation_bloc.dart';

abstract class TranslationEvent extends Equatable {
  const TranslationEvent();

  @override
  List<Object?> get props => [];
}

/// Triggered when the user types or pastes input text
class TextInputChanged extends TranslationEvent {
  final String text;
  const TextInputChanged(this.text);

  @override
  List<Object?> get props => [text];
}

/// Triggered to detect the language of the current input text
class DetectLanguageRequested extends TranslationEvent {
  const DetectLanguageRequested();
}

/// Triggered to translate the current input text
class TranslationRequested extends TranslationEvent {
  const TranslationRequested();
}

/// Triggered when the user selects a target language
class TargetLanguageChanged extends TranslationEvent {
  final String languageCode;
  const TargetLanguageChanged(this.languageCode);

  @override
  List<Object?> get props => [languageCode];
}

/// Triggered to swap source and target languages (and text)
class SwapLanguagesRequested extends TranslationEvent {
  const SwapLanguagesRequested();
}

/// Triggered to download a language model for offline use
class DownloadModelRequested extends TranslationEvent {
  final String languageCode;
  const DownloadModelRequested(this.languageCode);

  @override
  List<Object?> get props => [languageCode];
}

/// Triggered to check which models are already downloaded
class CheckDownloadedModelsRequested extends TranslationEvent {
  const CheckDownloadedModelsRequested();
}

/// Triggered to delete a downloaded language model
class DeleteModelRequested extends TranslationEvent {
  final String languageCode;
  const DeleteModelRequested(this.languageCode);

  @override
  List<Object?> get props => [languageCode];
}

/// Triggered to clear all text and results
class ClearAllRequested extends TranslationEvent {
  const ClearAllRequested();
}