// ─────────────────────────────────────────────────────────────
// detected_language_chip.dart
// ─────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';

class DetectedLanguageChip extends StatelessWidget {
  final String languageName;
  final String languageCode;

  const DetectedLanguageChip({
    super.key,
    required this.languageName,
    required this.languageCode,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      child: Chip(
        avatar: CircleAvatar(
          backgroundColor: cs.primary,
          child: Text(
            languageCode.toUpperCase().substring(0, languageCode.length >= 2 ? 2 : 1),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: cs.onPrimary,
            ),
          ),
        ),
        label: Text(
          'Detected: $languageName',
          style: TextStyle(
            color: cs.primary,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
        backgroundColor: cs.primaryContainer.withOpacity(0.4),
        side: BorderSide(color: cs.primary.withOpacity(0.3)),
        padding: const EdgeInsets.symmetric(horizontal: 4),
      ),
    );
  }
}