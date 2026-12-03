import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../view_model/translation_bloc.dart';

class ModelManagerScreen extends StatefulWidget {
  const ModelManagerScreen({super.key});

  @override
  State<ModelManagerScreen> createState() => _ModelManagerScreenState();
}

class _ModelManagerScreenState extends State<ModelManagerScreen> {
  String _search = '';

  @override
  void initState() {
    super.initState();
    context.read<TranslationBloc>().add(const CheckDownloadedModelsRequested());
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Language Models',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: cs.surface,
      ),
      body: BlocBuilder<TranslationBloc, TranslationState>(
        builder: (context, state) {
          final languages = supportedLanguages.entries
              .where((e) =>
          _search.isEmpty ||
              e.value.toLowerCase().contains(_search.toLowerCase()) ||
              e.key.toLowerCase().contains(_search.toLowerCase()))
              .toList();

          final downloadedCount = state.downloadedModels.length;

          return Column(
            children: [
              // ── Header info ───────────────────────────────
              Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cs.primaryContainer.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, color: cs.primary, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Download models for offline translation. '
                            '$downloadedCount / ${supportedLanguages.length} downloaded.',
                        style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Search bar ────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search languages…',
                    prefixIcon: Icon(Icons.search_rounded, color: cs.primary),
                    fillColor: cs.surfaceContainerHighest.withOpacity(0.5),
                  ),
                  onChanged: (v) => setState(() => _search = v),
                ),
              ),

              // ── Language list ─────────────────────────────
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  itemCount: languages.length,
                  itemBuilder: (context, index) {
                    final entry = languages[index];
                    final code = entry.key;
                    final name = entry.value;
                    final isDownloaded = state.downloadedModels.contains(code);
                    final dlStatus = state.modelDownloadStatuses[code];
                    final isDownloading = dlStatus == ModelDownloadStatus.downloading;

                    return _ModelTile(
                      code: code,
                      name: name,
                      isDownloaded: isDownloaded,
                      isDownloading: isDownloading,
                      isFailed: dlStatus == ModelDownloadStatus.failed,
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ModelTile extends StatelessWidget {
  final String code;
  final String name;
  final bool isDownloaded;
  final bool isDownloading;
  final bool isFailed;

  const _ModelTile({
    required this.code,
    required this.name,
    required this.isDownloaded,
    required this.isDownloading,
    required this.isFailed,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bloc = context.read<TranslationBloc>();

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      color: isDownloaded
          ? cs.secondaryContainer.withOpacity(0.4)
          : cs.surfaceContainerHighest.withOpacity(0.3),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: CircleAvatar(
          backgroundColor:
          isDownloaded ? cs.secondary.withOpacity(0.15) : cs.surfaceContainerHighest,
          child: Text(
            code.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: isDownloaded ? cs.secondary : cs.onSurfaceVariant,
            ),
          ),
        ),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
          isDownloaded
              ? 'Ready for offline use'
              : isFailed
              ? 'Download failed – tap to retry'
              : 'Not downloaded',
          style: TextStyle(
            fontSize: 12,
            color: isDownloaded
                ? cs.secondary
                : isFailed
                ? cs.error
                : cs.onSurfaceVariant,
          ),
        ),
        trailing: isDownloading
            ? SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2.5, color: cs.primary),
        )
            : isDownloaded
            ? Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_rounded, color: cs.secondary, size: 20),
            const SizedBox(width: 4),
            IconButton(
              icon: Icon(Icons.delete_outline_rounded,
                  color: cs.error.withOpacity(0.7), size: 20),
              tooltip: 'Delete model',
              onPressed: () => _confirmDelete(context, bloc),
            ),
          ],
        )
            : IconButton(
          icon: Icon(
            Icons.cloud_download_outlined,
            color: isFailed ? cs.error : cs.primary,
          ),
          tooltip: 'Download model',
          onPressed: () => bloc.add(DownloadModelRequested(code)),
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, TranslationBloc bloc) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Model'),
        content: Text('Remove the $name language model from device?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              bloc.add(DeleteModelRequested(code));
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}