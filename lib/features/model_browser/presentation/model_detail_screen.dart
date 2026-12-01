import '../../../design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:path/path.dart' as p;
import '../providers/model_browser_provider.dart';
import '../domain/hf_model.dart';
import '../domain/ollama_command.dart';
import '../../../core/providers.dart';
import '../../../models/model_manifest.dart';
import '../../../providers/model_manager_provider.dart';

class ModelDetailScreen extends ConsumerWidget {
  final String modelId;

  const ModelDetailScreen({super.key, required this.modelId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailsAsync = ref.watch(modelDetailsProvider(modelId));
    final filesAsync = ref.watch(modelFilesProvider(modelId));
    final theme = Theme.of(context);
    final topInset = LiquidGlassDetachedAppBar.bodyInset(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: 'Model Details',
        onBack: () => context.pop(),
      ),
      body: detailsAsync.when(
        data: (model) {
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(16, topInset + 16, 16, 16),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        model.name,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'by ${model.author}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildStatChip(
                        theme,
                        Icons.gavel_outlined,
                        model.license ?? 'License not declared',
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          _buildStatChip(
                            theme,
                            Icons.download,
                            '${model.downloads} downloads',
                          ),
                          const SizedBox(width: 8),
                          _buildStatChip(
                            theme,
                            Icons.favorite,
                            '${model.likes} likes',
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Card.filled(
                        color: theme.colorScheme.tertiaryContainer,
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppIcon(
                                AppIcons.infoOutlineRounded,
                                color: theme.colorScheme.onTertiaryContainer,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'GGUF files cannot run on the on-device '
                                  'runtime in this build; it loads Cactus '
                                  'bundles from the Model Store. Use a GGUF '
                                  'through Ollama or any OpenAI-compatible '
                                  'server: copy the command below and run it '
                                  'on the computer that hosts your models.',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color:
                                        theme.colorScheme.onTertiaryContainer,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Available Files (GGUF)',
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
              filesAsync.when(
                data: (files) {
                  if (files.isEmpty) {
                    return SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16.0),
                        child: Text(
                          'No GGUF files found for this model.',
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ),
                    );
                  }
                  return SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final file = files[index];
                        return _buildFileCard(
                          context,
                          ref,
                          file,
                          model,
                          theme,
                        );
                      }, childCount: files.length),
                    ),
                  );
                },
                loading: () => const SliverToBoxAdapter(
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) =>
                    SliverToBoxAdapter(child: Text('Error loading files: $e')),
              ),
              if (model.description != null) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 8.0,
                    ),
                    child: Text('Readme', style: theme.textTheme.titleLarge),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 8.0,
                    ),
                    child: MarkdownBody(
                      data: model.description!,
                      styleSheet: MarkdownStyleSheet.fromTheme(theme),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
        loading: () => Padding(
          padding: EdgeInsets.only(top: topInset),
          child: const Center(child: CircularProgressIndicator()),
        ),
        error: (e, _) => Padding(
          padding: EdgeInsets.only(top: topInset),
          child: Center(child: Text('Error: $e')),
        ),
      ),
    );
  }

  Widget _buildStatChip(ThemeData theme, IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFileCard(
    BuildContext context,
    WidgetRef ref,
    HFModelFile file,
    HFModel model,
    ThemeData theme,
  ) {
    final sizeGB = file.sizeBytes / (1024 * 1024 * 1024);
    final command = ollamaRunCommand(model.id, file.type);

    return Card(
      margin: const EdgeInsets.only(bottom: 8.0),
      elevation: 0,
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: ListTile(
        title: Text(
          file.filename,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Size: ${sizeGB.toStringAsFixed(2)} GB • Quantization: '
                '${file.type}',
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                onPressed: command == null
                    ? null
                    : () async {
                        await Clipboard.setData(ClipboardData(text: command));
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Command copied. Run it on the computer that '
                              'hosts Ollama.',
                            ),
                          ),
                        );
                      },
                icon: const AppIcon(AppIcons.terminalRounded, size: 18),
                label: const Text('Copy Ollama command'),
              ),
            ],
          ),
        ),
        trailing: TextButton.icon(
          onPressed: model.license == null
              ? null
              : () async {
                  final service = ref.read(modelDownloadServiceProvider);
                  final token =
                      await ref.read(huggingFaceServiceProvider).getToken();
                  if (!context.mounted) return;
                  final path = await service.downloadModelWithDialog(
                    context,
                    modelName: '${model.name} (${file.type})',
                    url: file.url,
                    expectedFilename: file.filename,
                    expectedSizeBytes: file.sizeBytes,
                    expectedSha256: file.sha256,
                    headers: token?.isNotEmpty == true
                        ? {'Authorization': 'Bearer $token'}
                        : null,
                  );
                  if (path == null) return;
                  final id = p.basename(p.dirname(path));
                  final manifest = ModelManifest(
                    id: id,
                    displayName: file.filename.split('/').last,
                    source: 'huggingface:${model.id}',
                    provider: model.author,
                    quantization: file.type == 'Unknown' ? null : file.type,
                    fileSizeBytes: file.sizeBytes,
                    license: model.license,
                    licenseUrl: model.licenseUrl,
                    backendCompatibility: const ['Cactus folder runtime'],
                    minimumBackendVersion: '1.3.0',
                    sha256: file.sha256,
                    status: ModelSupportStatus.installedUntested,
                    lastVerified: DateTime.now().toUtc(),
                  );
                  ref
                      .read(modelManagerProvider.notifier)
                      .addCustomImport(path, file.filename, manifest: manifest);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                            'File stored. It cannot run on-device in this build; use it through Ollama.'),
                      ),
                    );
                  }
                },
          icon: const AppIcon(AppIcons.download, size: 16),
          label: const Text('File'),
          style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
        ),
      ),
    );
  }
}
