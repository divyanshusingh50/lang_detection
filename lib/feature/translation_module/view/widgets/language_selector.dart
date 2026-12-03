import 'package:flutter/material.dart';
import '../../view_model/translation_bloc.dart';

class LanguageSelector extends StatelessWidget {
  final String selectedCode;
  final ValueChanged<String> onChanged;

  const LanguageSelector({
    super.key,
    required this.selectedCode,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: () => _showLanguagePicker(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: cs.secondaryContainer.withOpacity(0.5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: cs.secondary.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              supportedLanguages[selectedCode] ?? selectedCode.toUpperCase(),
              style: TextStyle(
                color: cs.secondary,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.arrow_drop_down_rounded, color: cs.secondary, size: 18),
          ],
        ),
      ),
    );
  }

  void _showLanguagePicker(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    String search = '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final filtered = supportedLanguages.entries
              .where((e) =>
          search.isEmpty ||
              e.value.toLowerCase().contains(search.toLowerCase()) ||
              e.key.toLowerCase().contains(search.toLowerCase()))
              .toList();

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.7,
            maxChildSize: 0.95,
            minChildSize: 0.4,
            builder: (_, scrollController) => Column(
              children: [
                // Handle
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 10),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: cs.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text('Select Target Language',
                      style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: cs.onSurface)),
                ),
                const SizedBox(height: 12),
                // Search
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'Search…',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                    onChanged: (v) => setModalState(() => search = v),
                  ),
                ),
                const SizedBox(height: 8),
                // List
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final entry = filtered[i];
                      final isSelected = entry.key == selectedCode;
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isSelected
                              ? cs.secondary
                              : cs.surfaceContainerHighest,
                          radius: 16,
                          child: Text(
                            entry.key.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: isSelected ? cs.onSecondary : cs.onSurfaceVariant,
                            ),
                          ),
                        ),
                        title: Text(entry.value,
                            style: TextStyle(
                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500)),
                        trailing: isSelected
                            ? Icon(Icons.check_rounded, color: cs.secondary)
                            : null,
                        onTap: () {
                          onChanged(entry.key);
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}