import 'package:flutter/material.dart';

class TranslationResultCard extends StatelessWidget {
  final String translatedText;
  final String targetLanguageName;
  final VoidCallback onCopy;

  const TranslationResultCard({
    super.key,
    required this.translatedText,
    required this.targetLanguageName,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              cs.secondaryContainer.withOpacity(0.5),
              cs.primaryContainer.withOpacity(0.3),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: cs.secondary.withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: cs.secondary.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    targetLanguageName,
                    style: TextStyle(
                      color: cs.secondary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: Icon(Icons.copy_rounded, size: 20, color: cs.secondary),
                  tooltip: 'Copy translation',
                  onPressed: onCopy,
                  style: IconButton.styleFrom(
                    backgroundColor: cs.secondary.withOpacity(0.1),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Translation text
            SelectableText(
              translatedText,
              style: tt.bodyLarge?.copyWith(
                height: 1.6,
                color: cs.onSurface,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}