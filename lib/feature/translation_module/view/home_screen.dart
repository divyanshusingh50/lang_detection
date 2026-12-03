import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lang_detection/feature/translation_module/view/widgets/confidence_indicator.dart';
import 'package:lang_detection/feature/translation_module/view/widgets/detect_language_chip.dart';
import 'package:lang_detection/feature/translation_module/view/widgets/language_selector.dart';
import 'package:lang_detection/feature/translation_module/view/widgets/translation_result_card.dart';

import '../view_model/translation_bloc.dart';
import 'model_manager_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        backgroundColor: cs.surface,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.translate_rounded, color: cs.primary, size: 26),
            const SizedBox(width: 8),
            Text(
              'ML Translator',
              style: tt.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: cs.primary,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.cloud_download_outlined, color: cs.primary),
            tooltip: 'Manage Language Models',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ModelManagerScreen()),
            ),
          ),
        ],
      ),
      body: BlocConsumer<TranslationBloc, TranslationState>(
        listener: (context, state) {
          if (state.hasError && state.errorMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage!),
                backgroundColor: cs.error,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            );
          }
        },
        builder: (context, state) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Language bar ──────────────────────────────
                _LanguageBar(state: state),
                const SizedBox(height: 16),

                // ── Input card ────────────────────────────────
                _InputCard(
                  state: state,
                  controller: _controller,
                  focusNode: _focusNode,
                ),
                const SizedBox(height: 8),

                // ── Detected language + confidence ────────────
                if (state.hasDetectedLanguage) ...[
                  Row(
                    children: [
                      DetectedLanguageChip(
                        languageName: state.detectedLanguageName,
                        languageCode: state.detectedLanguage,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ConfidenceIndicator(
                          confidence: state.detectionConfidence,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],

                if (state.isDetecting)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: cs.primary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Detecting language…',
                          style: tt.bodySmall?.copyWith(color: cs.primary),
                        ),
                      ],
                    ),
                  ),

                // ── Translate button ──────────────────────────
                const SizedBox(height: 8),
                _TranslateButton(state: state),
                const SizedBox(height: 20),

                // ── Result card ───────────────────────────────
                if (state.isTranslating)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          CircularProgressIndicator(color: cs.primary),
                          const SizedBox(height: 12),
                          Text('Translating…',
                              style: tt.bodyMedium?.copyWith(color: cs.primary)),
                        ],
                      ),
                    ),
                  )
                else if (state.hasResult)
                  TranslationResultCard(
                    translatedText: state.translatedText,
                    targetLanguageName:
                    supportedLanguages[state.targetLanguageCode] ?? state.targetLanguageCode,
                    onCopy: () {
                      Clipboard.setData(ClipboardData(text: state.translatedText));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text('Copied to clipboard'),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Language selection bar with swap button
// ─────────────────────────────────────────────────────────────
class _LanguageBar extends StatelessWidget {
  final TranslationState state;
  const _LanguageBar({required this.state});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bloc = context.read<TranslationBloc>();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.primaryContainer.withOpacity(0.3),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.primary.withOpacity(0.15)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('From',
                    style: TextStyle(
                        fontSize: 11,
                        color: cs.primary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5)),
                const SizedBox(height: 4),
                state.hasDetectedLanguage
                    ? Text(
                  state.detectedLanguageName,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: cs.onSurface,
                  ),
                )
                    : Text(
                  'Auto-detect',
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 15,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          // Swap button
          AnimatedOpacity(
            opacity: state.hasDetectedLanguage ? 1.0 : 0.4,
            duration: const Duration(milliseconds: 300),
            child: IconButton.filled(
              icon: const Icon(Icons.swap_horiz_rounded),
              style: IconButton.styleFrom(
                backgroundColor: cs.primary,
                foregroundColor: cs.onPrimary,
              ),
              onPressed: state.hasDetectedLanguage
                  ? () => bloc.add(const SwapLanguagesRequested())
                  : null,
              tooltip: 'Swap languages',
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('To',
                    style: TextStyle(
                        fontSize: 11,
                        color: cs.secondary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5)),
                const SizedBox(height: 4),
                LanguageSelector(
                  selectedCode: state.targetLanguageCode,
                  onChanged: (code) => bloc.add(TargetLanguageChanged(code)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Input card
// ─────────────────────────────────────────────────────────────
class _InputCard extends StatelessWidget {
  final TranslationState state;
  final TextEditingController controller;
  final FocusNode focusNode;

  const _InputCard({
    required this.state,
    required this.controller,
    required this.focusNode,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bloc = context.read<TranslationBloc>();

    // Keep controller in sync with state (e.g. after swap)
    if (controller.text != state.inputText &&
        controller.selection == TextSelection.collapsed(offset: controller.text.length)) {
      controller.text = state.inputText;
      controller.selection =
          TextSelection.fromPosition(TextPosition(offset: state.inputText.length));
    }

    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withOpacity(0.5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.5)),
      ),
      child: Column(
        children: [
          TextField(
            controller: controller,
            focusNode: focusNode,
            maxLines: 6,
            minLines: 4,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.5),
            decoration: InputDecoration(
              hintText: 'Enter text to detect & translate…',
              hintStyle: TextStyle(color: cs.onSurfaceVariant.withOpacity(0.6)),
              fillColor: Colors.transparent,
              filled: true,
              contentPadding: const EdgeInsets.all(16),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (text) => bloc.add(TextInputChanged(text)),
          ),
          if (state.inputText.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    '${state.inputText.length} chars',
                    style: TextStyle(
                      fontSize: 11,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    icon: Icon(Icons.clear_rounded, size: 16, color: cs.error),
                    label: Text('Clear', style: TextStyle(color: cs.error, fontSize: 13)),
                    style: TextButton.styleFrom(
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () {
                      controller.clear();
                      bloc.add(const ClearAllRequested());
                    },
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Translate button
// ─────────────────────────────────────────────────────────────
class _TranslateButton extends StatelessWidget {
  final TranslationState state;
  const _TranslateButton({required this.state});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<TranslationBloc>();
    final cs = Theme.of(context).colorScheme;
    final isLoading = state.isDetecting || state.isTranslating;
    final hasText = state.inputText.trim().isNotEmpty;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      child: FilledButton.icon(
        icon: isLoading
            ? SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: cs.onPrimary,
          ),
        )
            : const Icon(Icons.translate_rounded, size: 20),
        label: Text(
          isLoading ? 'Processing…' : 'Translate',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        style: FilledButton.styleFrom(
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        onPressed: (isLoading || !hasText)
            ? null
            : () => bloc.add(const TranslationRequested()),
      ),
    );
  }
}