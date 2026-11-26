import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:waveform_flutter/waveform_flutter.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/providers.dart';
import '../providers/chat_provider.dart';
import '../providers/prompt_enhancer_provider.dart';
import '../providers/connection_status_provider.dart';
import '../providers/draft_message_provider.dart';
import '../providers/editing_message_provider.dart';
import '../providers/models_provider.dart';
import '../../domain/models/text_file_attachment.dart';
import '../../domain/models/chat_message.dart';
import '../../domain/models/chat_persona.dart';
import '../../domain/models/skill.dart';
import 'templates_sheet.dart';
import '../providers/audio_provider.dart';
import '../../../../providers/model_manager_provider.dart';
import '../../../../models/local_model.dart';
import '../../../../services/remote_provider_registry.dart';

class ChatInput extends ConsumerStatefulWidget {
  const ChatInput({super.key});

  @override
  ConsumerState<ChatInput> createState() => _ChatInputState();
}

class _ChatInputState extends ConsumerState<ChatInput> {
  late final SkillHighlightController _controller;
  final _focusNode = FocusNode();
  final _picker = ImagePicker();
  final List<Uint8List> _selectedImages = [];
  final List<TextFileAttachment> _selectedFiles = [];
  Timer? _debounceTimer;
  bool _limitHapticTriggered = false;
  List<Skill> _suggestions = [];

  @override
  void initState() {
    super.initState();
    _controller = SkillHighlightController(
      getSkillIds: () {
        if (!mounted) return [];
        return ref
            .read(storageServiceProvider)
            .getSkills()
            .map((s) => s.id)
            .toList();
      },
    );
    _loadDraft();
    _controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _loadDraft() {
    final sessionId = ref.read(chatProvider).currentSessionId;
    final draftKey = sessionId ?? 'new_chat';
    final storage = ref.read(storageServiceProvider);
    final draft = storage.getDraft(draftKey);
    if (draft != null && draft.isNotEmpty) {
      _controller.text = draft;
    }
  }

  void _onTextChanged() {
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 500), () {
      final sessionId = ref.read(chatProvider).currentSessionId;
      final draftKey = sessionId ?? 'new_chat';
      final storage = ref.read(storageServiceProvider);
      storage.saveDraft(draftKey, _controller.text);
    });

    final hasReachedLimit =
        _controller.text.length >= AppConstants.maxInputLength;
    if (hasReachedLimit && !_limitHapticTriggered) {
      HapticFeedback.heavyImpact();
      _limitHapticTriggered = true;
    } else if (!hasReachedLimit) {
      _limitHapticTriggered = false;
    }

    // Check for autocomplete suggestions
    final text = _controller.text;
    final selection = _controller.selection;
    if (selection.baseOffset >= 0) {
      final cursorOffset = selection.baseOffset;
      int wordStart = cursorOffset;
      while (wordStart > 0 &&
          text[wordStart - 1] != ' ' &&
          text[wordStart - 1] != '\n') {
        wordStart--;
      }
      final currentWord = text.substring(wordStart, cursorOffset);
      if (currentWord.startsWith('/')) {
        final query = currentWord.substring(1).toLowerCase();
        final allSkills = ref
            .read(storageServiceProvider)
            .getSkills()
            .where((s) => s.isEnabled)
            .toList();
        final matches = allSkills
            .where((s) =>
                s.id.startsWith(query) || s.title.toLowerCase().contains(query))
            .toList();
        setState(() {
          _suggestions = matches;
        });
      } else {
        if (_suggestions.isNotEmpty) {
          setState(() {
            _suggestions = [];
          });
        }
      }
    } else {
      if (_suggestions.isNotEmpty) {
        setState(() {
          _suggestions = [];
        });
      }
    }
  }

  void _applySuggestion(Skill skill) {
    final text = _controller.text;
    final selection = _controller.selection;
    if (selection.baseOffset >= 0) {
      final cursorOffset = selection.baseOffset;
      int wordStart = cursorOffset;
      while (wordStart > 0 &&
          text[wordStart - 1] != ' ' &&
          text[wordStart - 1] != '\n') {
        wordStart--;
      }
      final newText =
          text.replaceRange(wordStart, cursorOffset, '/${skill.id} ');
      setState(() {
        _controller.text = newText;
        _controller.selection = TextSelection.fromPosition(
          TextPosition(offset: wordStart + skill.id.length + 2),
        );
        _suggestions = [];
      });
      _focusNode.requestFocus();
    }
  }

  Future<void> _pickImage() async {
    final storage = ref.read(storageServiceProvider);
    if (storage.getSetting(
      AppConstants.hapticFeedbackKey,
      defaultValue: false,
    )) {
      HapticFeedback.selectionClick();
    }

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 16),
              Text(
                AppLocalizations.of(context).chatInputAttachImageTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: AppIcon(
                  AppIcons.cameraAltRounded,
                  color: theme.colorScheme.primary,
                ),
                title: Text(AppLocalizations.of(context).chatInputCamera),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              ListTile(
                leading: AppIcon(
                  AppIcons.photoLibraryRounded,
                  color: theme.colorScheme.primary,
                ),
                title: Text(AppLocalizations.of(context).chatInputGallery),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );

    if (source != null) {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() {
          _selectedImages.add(bytes);
        });
      }
    }
  }

  Future<void> _pickFile() async {
    final storage = ref.read(storageServiceProvider);
    if (storage.getSetting(
      AppConstants.hapticFeedbackKey,
      defaultValue: false,
    )) {
      HapticFeedback.selectionClick();
    }

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['txt', 'md', 'json', 'csv', 'log'],
      allowMultiple: false,
      withData: true,
    );

    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    if (file.bytes == null) return;

    final maxBytes = AppConstants.maxTextFileAttachmentBytes;
    if (file.bytes!.lengthInBytes > maxBytes) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).chatInputFileTooLarge),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
      return;
    }

    final content = String.fromCharCodes(file.bytes!);
    setState(() {
      _selectedFiles.add(
        TextFileAttachment(
          name: file.name,
          content: content,
          sizeBytes: file.bytes!.lengthInBytes,
          mimeType:
              file.extension != null ? 'text/${file.extension}' : 'text/plain',
        ),
      );
    });
  }

  void _send() async {
    final text = _controller.text;
    if (text.trim().isEmpty &&
        _selectedImages.isEmpty &&
        _selectedFiles.isEmpty) {
      return;
    }

    if (text.length > AppConstants.maxInputLength) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)
                  .chatInputMessageTooLong(AppConstants.maxInputLength),
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
      return;
    }

    final selectedModel = ref.read(chatProvider).selectedModel;
    if (_selectedImages.isNotEmpty &&
        !await _selectedModelSupportsVision(selectedModel)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).chatInputNoImageCapability,
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }
    final localState = ref.read(modelManagerProvider);
    final isLocalModel = localState.models.containsKey(selectedModel) &&
        localState.models[selectedModel]?.status == DownloadStatus.downloaded;
    final isRemoteModel =
        RemoteProviderConfig.decodeSelection(selectedModel) != null;

    if (!isLocalModel && !isRemoteModel) {
      final connectionChecker = ref.read(autoConnectionStatusProvider.notifier);
      await connectionChecker.refresh();
      final connectionState =
          await ref.read(autoConnectionStatusProvider.future);
      if (!connectionState) {
        if (mounted) {
          await showDialog(
            context: context,
            builder: (dialogContext) => AlertDialog(
              icon: AppIcon(
                AppIcons.cloudOffRounded,
                color: Theme.of(dialogContext).colorScheme.error,
              ),
              title: Text(AppLocalizations.of(context)
                  .chatInputOllamaNotConnectedTitle),
              content: Text(
                AppLocalizations.of(context).chatInputOllamaNotConnectedBody,
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(AppLocalizations.of(context).cancel),
                ),
                FilledButton.tonal(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    if (mounted) context.push('/settings');
                  },
                  child: Text(AppLocalizations.of(context).settings),
                ),
                FilledButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    if (mounted) context.push('/settings/docs');
                  },
                  child: Text(AppLocalizations.of(context).chatInputSetupGuide),
                ),
              ],
            ),
          );
        }
        return;
      }
    }

    final storage = ref.read(storageServiceProvider);
    if (storage.getSetting(
      AppConstants.hapticFeedbackKey,
      defaultValue: false,
    )) {
      HapticFeedback.lightImpact();
    }

    final imagesToSend =
        _selectedImages.map((bytes) => base64Encode(bytes)).toList();

    final sessionId = ref.read(chatProvider).currentSessionId;
    final draftKey = sessionId ?? 'new_chat';
    await storage.deleteDraft(draftKey);

    final editingMessage = ref.read(editingMessageProvider);

    if (editingMessage != null) {
      await ref.read(chatProvider.notifier).editMessage(
            editingMessage,
            _controller.text,
            attachments: _selectedFiles.isNotEmpty ? _selectedFiles : null,
          );
      ref.read(editingMessageProvider.notifier).clearEditingMessage();
    } else {
      ref.read(chatProvider.notifier).sendMessage(
            _controller.text,
            images: imagesToSend.isNotEmpty ? imagesToSend : null,
            attachments: _selectedFiles.isNotEmpty ? _selectedFiles : null,
          );
    }

    _controller.clear();
    setState(() {
      _selectedImages.clear();
      _selectedFiles.clear();
    });
  }

  Future<bool> _selectedModelSupportsVision(String selectedModel) async {
    final local = ref.read(modelManagerProvider).models[selectedModel];
    if (local != null) return local.manifest?.supportsVision == true;

    final remote = RemoteProviderConfig.decodeSelection(selectedModel);
    if (remote == null) return false;
    final config =
        await ref.read(remoteProviderRegistryProvider).find(remote.providerId);
    return config?.supportsVision == true && config?.modelId == remote.modelId;
  }

  bool _isEnhancing = false;

  void _showTemplates() {
    final storage = ref.read(storageServiceProvider);
    if (storage.getSetting(
      AppConstants.hapticFeedbackKey,
      defaultValue: false,
    )) {
      HapticFeedback.selectionClick();
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: TemplatesSheet(
          onSelect: (content) {
            Navigator.pop(context);
            if (content.isNotEmpty) {
              setState(() {
                if (_controller.text.isEmpty) {
                  _controller.text = content;
                } else {
                  _controller.text = '${_controller.text}\n$content';
                }
                _controller.selection = TextSelection.fromPosition(
                  TextPosition(offset: _controller.text.length),
                );
              });
              _focusNode.requestFocus();
            }
          },
        ),
      ),
    );
  }

  Future<void> _enhancePrompt() async {
    if (_controller.text.trim().isEmpty) return;

    final enhancerState = ref.read(promptEnhancerProvider);
    final selectedModel = enhancerState.selectedModelId;
    final localState = ref.read(modelManagerProvider);
    final isLocalModel = selectedModel != null &&
        localState.models.containsKey(selectedModel) &&
        localState.models[selectedModel]?.status == DownloadStatus.downloaded;

    if (!isLocalModel) {
      final connectionChecker = ref.read(autoConnectionStatusProvider.notifier);
      await connectionChecker.refresh();
      final connectionState =
          await ref.read(autoConnectionStatusProvider.future);
      if (!connectionState) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context).chatInputCannotEnhance,
              ),
              backgroundColor: Theme.of(context).colorScheme.error,
              action: SnackBarAction(
                label: AppLocalizations.of(context).settings,
                textColor: Theme.of(context).colorScheme.onError,
                onPressed: () => context.push('/settings'),
              ),
            ),
          );
        }
        return;
      }
    }

    if (enhancerState.selectedModelId == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).chatInputSelectEnhancer,
          ),
          duration: const Duration(seconds: 3),
          action: SnackBarAction(
            label: AppLocalizations.of(context).settings,
            onPressed: () => context.push('/settings'),
          ),
        ),
      );
      return;
    }

    final storage = ref.read(storageServiceProvider);
    if (storage.getSetting(
      AppConstants.hapticFeedbackKey,
      defaultValue: true,
    )) {
      HapticFeedback.lightImpact();
    }

    setState(() => _isEnhancing = true);

    try {
      final enhanced = await ref
          .read(promptEnhancerProvider.notifier)
          .enhancePrompt(_controller.text);

      if (mounted) {
        setState(() {
          _controller.text = enhanced;
          _isEnhancing = false;
        });

        if (storage.getSetting(
          AppConstants.hapticFeedbackKey,
          defaultValue: true,
        )) {
          HapticFeedback.mediumImpact();
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).chatInputPromptEnhanced),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isEnhancing = false);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).chatInputEnhancementFailed,
            ),
            duration: const Duration(seconds: 3),
            backgroundColor: Theme.of(context).colorScheme.error,
            action: SnackBarAction(
              label: AppLocalizations.of(context).settings,
              textColor: Theme.of(context).colorScheme.onError,
              onPressed: () => context.push('/settings'),
            ),
          ),
        );
      }
    }
  }

  Future<void> _toggleWebSearch() async {
    final apiKey =
        await ref.read(appSecretServiceProvider).getTavilyApiKey() ?? '';
    if (!mounted) return;
    final useWebSearch = ref.read(chatProvider).useWebSearch;

    if (apiKey.isEmpty && !useWebSearch) {
      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          icon: AppIcon(
            AppIcons.languageRounded,
            color: Theme.of(dialogContext).colorScheme.primary,
          ),
          title: Text(AppLocalizations.of(context).chatInputTavilyKeyTitle),
          content: Text(
            AppLocalizations.of(context).chatInputTavilyKeyBody,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(AppLocalizations.of(context).cancel),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                context.push('/settings');
              },
              child: Text(AppLocalizations.of(context).settings),
            ),
          ],
        ),
      );
      return;
    }
    ref.read(chatProvider.notifier).toggleWebSearch();
  }

  Future<void> _showCompactActions({
    required bool supportsImageInput,
    required bool isGenerating,
    required bool hasEnhancer,
  }) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const AppIcon(AppIcons.imageOutlined),
              title: Text(AppLocalizations.of(context).chatInputAddImage),
              subtitle: Text(
                supportsImageInput
                    ? AppLocalizations.of(context).chatInputChooseImageSource
                    : AppLocalizations.of(context).chatInputNoVisionSupport,
              ),
              enabled: supportsImageInput && !isGenerating,
              onTap: () => Navigator.pop(sheetContext, 'image'),
            ),
            ListTile(
              leading: const AppIcon(AppIcons.attachFileRounded),
              title: Text(AppLocalizations.of(context).chatInputAttachTextFile),
              enabled: !isGenerating,
              onTap: () => Navigator.pop(sheetContext, 'file'),
            ),
            ListTile(
              leading: const AppIcon(AppIcons.boltRounded),
              title:
                  Text(AppLocalizations.of(context).chatInputUsePromptTemplate),
              enabled: !isGenerating,
              onTap: () => Navigator.pop(sheetContext, 'template'),
            ),
            ListTile(
              leading: const AppIcon(AppIcons.autoAwesomeRounded),
              title: Text(AppLocalizations.of(context).chatInputEnhancePrompt),
              subtitle: hasEnhancer
                  ? null
                  : Text(
                      AppLocalizations.of(context).chatInputSelectEnhancerHint,
                    ),
              enabled: hasEnhancer && !isGenerating && !_isEnhancing,
              onTap: () => Navigator.pop(sheetContext, 'enhance'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    switch (action) {
      case 'image':
        await _pickImage();
        break;
      case 'file':
        await _pickFile();
        break;
      case 'template':
        _showTemplates();
        break;
      case 'enhance':
        await _enhancePrompt();
        break;
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Listen for draft messages (e.g. from suggestion chips)
    ref.listen<String?>(draftMessageProvider, (previous, next) {
      if (next != null && next.isNotEmpty) {
        _controller.text = next;
        _controller.selection = TextSelection.fromPosition(
          TextPosition(offset: next.length),
        );
        _focusNode.requestFocus();
        ref.read(draftMessageProvider.notifier).update((state) => null);
      }
    });

    ref.listen<ChatMessage?>(editingMessageProvider, (previous, next) {
      if (next != null) {
        _controller.text = next.content;
        _controller.selection = TextSelection.fromPosition(
          TextPosition(offset: next.content.length),
        );
        setState(() {
          _selectedFiles
            ..clear()
            ..addAll(next.attachments ?? []);
        });
        _focusNode.requestFocus();
      }
    });

    // Listen for session changes to save/load drafts
    ref.listen<ChatState>(chatProvider, (prev, next) {
      if (prev?.currentSessionId != next.currentSessionId) {
        final storage = ref.read(storageServiceProvider);
        final prevKey = prev?.currentSessionId ?? 'new_chat';
        storage.saveDraft(prevKey, _controller.text);
        final nextKey = next.currentSessionId ?? 'new_chat';
        final newDraft = storage.getDraft(nextKey);
        _controller.text = newDraft ?? '';
      }
    });

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isGenerating = ref.watch(chatProvider.select((s) => s.isGenerating));
    final selectedModelId = ref.watch(
      chatProvider.select((state) => state.selectedModel),
    );
    final supportsImageInput =
        ref.watch(unifiedModelsProvider).asData?.value.any(
                  (model) =>
                      model.id == selectedModelId && model.supportsVision,
                ) ==
            true;
    final editingMessage = ref.watch(editingMessageProvider);
    final activePersonaId = ref.watch(
      chatProvider.select((s) => s.activePersonaId),
    );
    final storage = ref.watch(storageServiceProvider);
    final personas = storage.getPersonas();
    final activePersona = personas.firstWhere(
      (p) => p.id == activePersonaId,
      orElse: () => personas.isNotEmpty
          ? personas.first
          : ChatPersona(
              id: 'general_assistant',
              name: 'Assistant',
              systemPrompt: '',
              temperature: 0.7,
              avatarIcon: '🤖',
            ),
    );

    final sttState = ref.watch(sttProvider);
    final isListening = sttState.isListening;
    final mediaQuery = MediaQuery.of(context);
    final compactComposer = mediaQuery.size.width < 420 ||
        mediaQuery.size.height < 700 ||
        mediaQuery.textScaler.scale(16) > 19.2;
    final enhancerConfigured =
        ref.watch(promptEnhancerProvider).selectedModelId != null;

    return Container(
      color: Colors.transparent,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Skills suggestions panel
              if (_suggestions.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      height: 52,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _suggestions.length,
                        itemBuilder: (context, idx) {
                          final skill = _suggestions[idx];
                          return Card(
                            margin: const EdgeInsets.only(right: 8.0),
                            elevation: 0,
                            color: colorScheme.surfaceContainerHigh,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(
                                color: colorScheme.outlineVariant
                                    .withValues(alpha: 0.2),
                              ),
                            ),
                            child: InkWell(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                _applySuggestion(skill);
                              },
                              borderRadius: BorderRadius.circular(16),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16.0, vertical: 8.0),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AppIcon(
                                      AppIcons.extensionRounded,
                                      size: 18,
                                      color: colorScheme.primary,
                                    ),
                                    const SizedBox(width: 8),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          skill.title,
                                          style: theme.textTheme.labelMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          '/${skill.id}',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: colorScheme.primary,
                                            fontFamily: 'monospace',
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              Container(
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.15),
                    width: 1.0,
                  ),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Editing banner — above the input area
                    if (editingMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer.withValues(
                              alpha: 0.6,
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              AppIcon(
                                AppIcons.editRounded,
                                size: 14,
                                color: colorScheme.onPrimaryContainer,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  AppLocalizations.of(context)
                                      .chatInputEditingMessage,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colorScheme.onPrimaryContainer,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 28,
                                height: 28,
                                child: IconButton(
                                  onPressed: () {
                                    ref
                                        .read(editingMessageProvider.notifier)
                                        .clearEditingMessage();
                                    _controller.clear();
                                    setState(() {
                                      _selectedFiles.clear();
                                    });
                                  },
                                  icon: AppIcon(
                                    AppIcons.closeRounded,
                                    size: 16,
                                    color: colorScheme.onPrimaryContainer,
                                  ),
                                  padding: EdgeInsets.zero,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    // Attachment previews row — above input area
                    if (_selectedImages.isNotEmpty || _selectedFiles.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: SizedBox(
                          height: _selectedImages.isNotEmpty ? 64 : 36,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              // Image previews
                              ..._selectedImages.asMap().entries.map((entry) {
                                final i = entry.key;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: Image.memory(
                                          entry.value,
                                          width: 56,
                                          height: 56,
                                          fit: BoxFit.cover,
                                          cacheWidth: 168,
                                        ),
                                      ),
                                      Positioned(
                                        right: -4,
                                        top: -4,
                                        child: GestureDetector(
                                          onTap: () => setState(
                                            () => _selectedImages.removeAt(i),
                                          ),
                                          child: Container(
                                            width: 20,
                                            height: 20,
                                            decoration: BoxDecoration(
                                              color: colorScheme.error,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: colorScheme.surface,
                                                width: 1.5,
                                              ),
                                            ),
                                            child: AppIcon(
                                              AppIcons.closeRounded,
                                              color: colorScheme.onError,
                                              size: 12,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                              // File chips
                              ..._selectedFiles.asMap().entries.map((entry) {
                                final i = entry.key;
                                final attachment = entry.value;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: Semantics(
                                    label: AppLocalizations.of(context)
                                        .chatInputAttachedFile(attachment.name),
                                    child: InputChip(
                                      avatar: AppIcon(
                                        AppIcons.descriptionOutlined,
                                        size: 14,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                      label: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 100,
                                        ),
                                        child: Text(
                                          attachment.name,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.labelSmall,
                                        ),
                                      ),
                                      onDeleted: () {
                                        setState(
                                          () => _selectedFiles.removeAt(i),
                                        );
                                      },
                                      deleteIconColor:
                                          colorScheme.onSurfaceVariant,
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      ),
                    // Direct input area with textfield and toolbar
                    CallbackShortcuts(
                      bindings: {
                        const SingleActivator(
                          LogicalKeyboardKey.enter,
                          control: true,
                        ): _send,
                        const SingleActivator(
                          LogicalKeyboardKey.enter,
                          meta: true,
                        ): _send,
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: TextField(
                              key: const ValueKey('textfield'),
                              controller: _controller,
                              focusNode: _focusNode,
                              enabled: !isGenerating && !_isEnhancing,
                              onTap: () {
                                final text = _controller.text;
                                final offset = _controller.selection.baseOffset;
                                if (offset >= 0) {
                                  final skills = ref
                                      .read(storageServiceProvider)
                                      .getSkills();
                                  for (final skill in skills) {
                                    final token = '/${skill.id}';
                                    int start = 0;
                                    while ((start =
                                            text.indexOf(token, start)) !=
                                        -1) {
                                      final end = start + token.length;
                                      if (offset >= start && offset <= end) {
                                        HapticFeedback.lightImpact();
                                        context.push(
                                            '/settings/skills/details/${skill.id}');
                                        return;
                                      }
                                      start = end;
                                    }
                                  }
                                }
                              },
                              textCapitalization: TextCapitalization.sentences,
                              keyboardType: TextInputType.multiline,
                              maxLines: compactComposer ? 3 : 6,
                              minLines: 1,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                height: 1.5,
                                fontSize: 16,
                              ),
                              maxLength: AppConstants.maxInputLength,
                              buildCounter: (
                                context, {
                                required currentLength,
                                required isFocused,
                                required maxLength,
                              }) =>
                                  null,
                              decoration: InputDecoration(
                                hintText: _isEnhancing
                                    ? AppLocalizations.of(context)
                                        .chatInputHintEnhancing
                                    : AppLocalizations.of(context)
                                        .chatInputHintMessage,
                                hintStyle: TextStyle(
                                  color: _isEnhancing
                                      ? colorScheme.primary
                                      : colorScheme.onSurfaceVariant.withValues(
                                          alpha: 0.5,
                                        ),
                                  fontStyle:
                                      _isEnhancing ? FontStyle.italic : null,
                                ),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                disabledBorder: InputBorder.none,
                                errorBorder: InputBorder.none,
                                focusedErrorBorder: InputBorder.none,
                                filled: false,
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                  horizontal: 6,
                                ),
                              ),
                            ),
                          ),
                          // Bottom toolbar
                          Padding(
                            padding: const EdgeInsets.only(top: 8, bottom: 2),
                            child: Row(
                              children: [
                                // Left action buttons - Hidden during voice dictation to save space and focus user
                                if (!isListening) ...[
                                  // 1. Beautiful Persona Picker Button (from screenshot)
                                  Semantics(
                                    label: AppLocalizations.of(context)
                                        .chatInputSelectPersona,
                                    button: true,
                                    child: Tooltip(
                                      message: AppLocalizations.of(context)
                                          .chatInputActivePersona(
                                        activePersona.name,
                                      ),
                                      child: Material(
                                        color: Colors.transparent,
                                        shape: const CircleBorder(),
                                        clipBehavior: Clip.antiAlias,
                                        child: InkWell(
                                          onTap: isGenerating
                                              ? null
                                              : () => _showPersonaPicker(
                                                    context,
                                                    ref,
                                                  ),
                                          child: Container(
                                            width: 32,
                                            height: 32,
                                            decoration: BoxDecoration(
                                              color: colorScheme.onSurface
                                                  .withValues(alpha: 0.1),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Center(
                                              child: Text(
                                                activePersona.avatarIcon,
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  if (compactComposer) ...[
                                    _InputActionButton(
                                      icon: AppIcons.add,
                                      tooltip: AppLocalizations.of(context)
                                          .chatInputMoreActions,
                                      onTap: () => _showCompactActions(
                                        supportsImageInput: supportsImageInput,
                                        isGenerating: isGenerating,
                                        hasEnhancer: enhancerConfigured,
                                      ),
                                      isDisabled: isGenerating,
                                      colorScheme: colorScheme,
                                    ),
                                    const SizedBox(width: 4),
                                  ] else ...[
                                    _InputActionButton(
                                      icon: AppIcons.photo,
                                      tooltip: supportsImageInput
                                          ? AppLocalizations.of(context)
                                              .chatInputAddImageTitle
                                          : AppLocalizations.of(context)
                                              .chatInputImageNotVerified,
                                      onTap: _pickImage,
                                      isDisabled:
                                          isGenerating || !supportsImageInput,
                                      colorScheme: colorScheme,
                                    ),
                                    const SizedBox(width: 4),
                                    _InputActionButton(
                                      icon: AppIcons.attach,
                                      tooltip: AppLocalizations.of(context)
                                          .chatInputAttachFile,
                                      onTap: _pickFile,
                                      isDisabled: isGenerating,
                                      colorScheme: colorScheme,
                                    ),
                                    const SizedBox(width: 4),
                                    _InputActionButton(
                                      icon: AppIcons.quickPrompts,
                                      tooltip: AppLocalizations.of(context)
                                          .chatInputTemplates,
                                      onTap: _showTemplates,
                                      isDisabled: isGenerating,
                                      colorScheme: colorScheme,
                                    ),
                                    const SizedBox(width: 4),
                                  ],
                                ],
                                // 5. Voice Input Button (Always visible)
                                _InputActionButton(
                                  icon: isListening
                                      ? AppIcons.micOff
                                      : AppIcons.mic,
                                  tooltip: isListening
                                      ? AppLocalizations.of(context)
                                          .chatInputListening
                                      : AppLocalizations.of(context)
                                          .chatInputVoiceInput,
                                  onTap: () {
                                    final notifier = ref.read(
                                      sttProvider.notifier,
                                    );
                                    if (isListening) {
                                      notifier.stopListening();
                                    } else {
                                      final originalText = _controller.text;
                                      final selection = _controller.selection;

                                      // Split original text into prefix and suffix at the cursor position
                                      final prefix = selection.baseOffset >= 0
                                          ? originalText.substring(
                                              0, selection.baseOffset)
                                          : originalText;
                                      final suffix = selection.baseOffset >= 0
                                          ? originalText
                                              .substring(selection.baseOffset)
                                          : '';

                                      // Automatically add a space if the prefix does not already end with one
                                      final spacing = (prefix.isNotEmpty &&
                                              !prefix.endsWith(' '))
                                          ? ' '
                                          : '';

                                      notifier.startListening((words) {
                                        if (words.isNotEmpty) {
                                          _controller.text =
                                              '$prefix$spacing$words$suffix';

                                          // Set the selection cursor directly at the end of the newly spoken segment
                                          final newCursorPosition =
                                              prefix.length +
                                                  spacing.length +
                                                  words.length;
                                          _controller.selection =
                                              TextSelection.fromPosition(
                                            TextPosition(
                                              offset: newCursorPosition,
                                            ),
                                          );
                                        }
                                      });
                                    }
                                  },
                                  isDisabled: isGenerating,
                                  colorScheme: colorScheme,
                                  iconColor:
                                      isListening ? colorScheme.error : null,
                                ),
                                if (!isListening && !compactComposer) ...[
                                  const SizedBox(width: 4),
                                  // 5b. Web Search Toggle Button
                                  Consumer(
                                    builder: (context, ref, child) {
                                      final useWebSearch = ref.watch(
                                        chatProvider
                                            .select((s) => s.useWebSearch),
                                      );
                                      return _InputActionButton(
                                        icon: AppIcons.globe,
                                        tooltip: useWebSearch
                                            ? AppLocalizations.of(context)
                                                .chatInputWebSearchEnabled
                                            : AppLocalizations.of(context)
                                                .chatInputWebSearchDisabled,
                                        onTap: _toggleWebSearch,
                                        isDisabled: isGenerating,
                                        colorScheme: colorScheme,
                                        iconColor: useWebSearch
                                            ? colorScheme.primary
                                            : null,
                                      );
                                    },
                                  ),
                                ],
                                if (isListening) ...[
                                  const SizedBox(width: 8),
                                  SizedBox(
                                    width: 70,
                                    height: 24,
                                    child: sttState.amplitudeStream != null
                                        ? AnimatedWaveList(
                                            stream: sttState.amplitudeStream!,
                                            barBuilder: (anim, amp) =>
                                                WaveFormBar(
                                              animation: anim,
                                              amplitude: amp,
                                              color: colorScheme.error,
                                            ),
                                          )
                                        : const Center(
                                            child: SizedBox(
                                              width: 12,
                                              height: 12,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 1.5,
                                              ),
                                            ),
                                          ),
                                  ),
                                ],
                                if (!isListening) ...[
                                  // 6. Enhance Prompt Button
                                  Consumer(
                                    builder: (context, ref, child) {
                                      final enhancerState = ref.watch(
                                        promptEnhancerProvider,
                                      );
                                      final hasEnhancer =
                                          enhancerState.selectedModelId != null;

                                      if (!hasEnhancer) {
                                        return const SizedBox.shrink();
                                      }

                                      final isDisabled =
                                          isGenerating || _isEnhancing;
                                      return Padding(
                                        padding: const EdgeInsets.only(left: 4),
                                        child: _InputActionButton(
                                          icon: AppIcons.enhance,
                                          tooltip: AppLocalizations.of(context)
                                              .chatInputEnhancePrompt,
                                          onTap: _enhancePrompt,
                                          isDisabled: isDisabled,
                                          colorScheme: colorScheme,
                                          isLoading: _isEnhancing,
                                        ),
                                      );
                                    },
                                  ),
                                ],
                                const Spacer(),
                                // Character counter
                                ValueListenableBuilder<TextEditingValue>(
                                  valueListenable: _controller,
                                  builder: (context, value, child) {
                                    final charCount = value.text.length;
                                    final maxLength =
                                        AppConstants.maxInputLength;
                                    final remaining = maxLength - charCount;
                                    if (charCount == 0) {
                                      return const SizedBox.shrink();
                                    }
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 8),
                                      child: ExcludeSemantics(
                                        child: Text(
                                          '$charCount/$maxLength',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: remaining <= 200
                                                ? colorScheme.error
                                                : colorScheme.onSurfaceVariant
                                                    .withValues(
                                                    alpha: 0.5,
                                                  ),
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                            fontSize: 10,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                // 7. Beautiful Send Button (Circular button matching mockup)
                                ValueListenableBuilder<TextEditingValue>(
                                  valueListenable: _controller,
                                  builder: (context, value, child) {
                                    final canSend =
                                        (value.text.trim().isNotEmpty ||
                                                _selectedImages.isNotEmpty ||
                                                _selectedFiles.isNotEmpty) &&
                                            !isGenerating;

                                    return AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 200,
                                      ),
                                      curve: Curves.easeOutCubic,
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: isGenerating
                                            ? colorScheme.errorContainer
                                            : canSend
                                                ? colorScheme.onSurface
                                                : colorScheme.onSurface
                                                    .withValues(alpha: 0.05),
                                        shape: BoxShape.circle,
                                      ),
                                      child: IconButton(
                                        onPressed: isGenerating
                                            ? () => ref
                                                .read(chatProvider.notifier)
                                                .cancelGeneration()
                                            : (canSend ? _send : null),
                                        icon: AnimatedSwitcher(
                                          duration: const Duration(
                                            milliseconds: 200,
                                          ),
                                          transitionBuilder:
                                              (child, animation) =>
                                                  ScaleTransition(
                                            scale: animation,
                                            child: child,
                                          ),
                                          child: isGenerating
                                              ? AppIcon(
                                                  AppIcons.stop,
                                                  key: const ValueKey(
                                                    'stop_icon',
                                                  ),
                                                  color: colorScheme
                                                      .onErrorContainer,
                                                  size: 20,
                                                  playOnAppear: true,
                                                )
                                              : AppIcon(
                                                  AppIcons.send,
                                                  key: const ValueKey(
                                                    'send_icon',
                                                  ),
                                                  color: canSend
                                                      ? colorScheme.surface
                                                      : colorScheme.onSurface
                                                          .withValues(
                                                          alpha: 0.25,
                                                        ),
                                                  size: 20,
                                                  playOnAppear: canSend,
                                                ),
                                        ),
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(
                                          minWidth: 48,
                                          minHeight: 48,
                                        ),
                                        tooltip: isGenerating
                                            ? AppLocalizations.of(context)
                                                .chatInputStopGenerating
                                            : AppLocalizations.of(context)
                                                .chatInputSendShortcut,
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Semantics(
                button: true,
                label: AppLocalizations.of(context).chatInputAiLimitationsLabel,
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(AppLocalizations.of(context)
                            .chatInputAiLimitationsTitle),
                        content: Text(
                          AppLocalizations.of(context)
                              .chatInputAiLimitationsBody,
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(
                                AppLocalizations.of(context).chatInputGotIt),
                          ),
                        ],
                      ),
                    );
                  },
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 40),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          AppLocalizations.of(context).chatInputAiDisclaimer,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Gorgeous bottom sheet allowing instant switching of custom or system AI personas
  void _showPersonaPicker(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final storage = ref.read(storageServiceProvider);
    final personas = storage.getPersonas();
    final activePersonaId = ref.read(chatProvider).activePersonaId;

    showModalBottomSheet(
      context: context,
      backgroundColor: colorScheme.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              Center(
                child: Container(
                  width: 32,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      AppLocalizations.of(context).chatInputSelectAiPersona,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        context.push('/personas');
                      },
                      icon: const AppIcon(AppIcons.settingsOutlined, size: 16),
                      label: Text(AppLocalizations.of(context).chatInputManage),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: personas.length,
                  itemBuilder: (context, index) {
                    final persona = personas[index];
                    final isSelected = persona.id == activePersonaId;
                    return ListTile(
                      leading: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? colorScheme.primaryContainer
                              : colorScheme.surfaceContainerHighest.withValues(
                                  alpha: 0.5,
                                ),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            persona.avatarIcon,
                            style: const TextStyle(fontSize: 18),
                          ),
                        ),
                      ),
                      title: Text(
                        persona.name,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.normal,
                          color: isSelected
                              ? colorScheme.primary
                              : colorScheme.onSurface,
                        ),
                      ),
                      subtitle: Text(
                        persona.systemPrompt,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      trailing: isSelected
                          ? AppIcon(AppIcons.checkCircle,
                              color: colorScheme.primary)
                          : null,
                      onTap: () {
                        HapticFeedback.lightImpact();
                        ref.read(chatProvider.notifier).setPersona(persona);
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Reusable M3 action button for the input toolbar
class _InputActionButton extends StatefulWidget {
  /// The icon (see `AppIcons`). Plays its motion when tapped.
  final AppIconSpec icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool isDisabled;
  final ColorScheme colorScheme;
  final bool isLoading;
  final Color? iconColor;

  const _InputActionButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    required this.isDisabled,
    required this.colorScheme,
    this.isLoading = false,
    this.iconColor,
  });

  @override
  State<_InputActionButton> createState() => _InputActionButtonState();
}

class _InputActionButtonState extends State<_InputActionButton> {
  final _pulsoController = PulsoIconController();

  @override
  Widget build(BuildContext context) {
    final colorScheme = widget.colorScheme;
    final color = widget.iconColor ??
        colorScheme.onSurfaceVariant.withValues(
          alpha: widget.isDisabled ? 0.35 : 0.8,
        );
    return Semantics(
      label: widget.tooltip,
      button: true,
      enabled: !widget.isDisabled,
      child: Tooltip(
        message: widget.tooltip,
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.isDisabled
                ? null
                : () {
                    _pulsoController.play();
                    widget.onTap();
                  },
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: widget.isLoading
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation(
                            colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    : AppIcon(
                        widget.icon,
                        size: 20,
                        color: color,
                        pulsoController: _pulsoController,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SkillHighlightController extends TextEditingController {
  final List<String> Function() getSkillIds;

  SkillHighlightController({
    required this.getSkillIds,
    super.text,
  });

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final textVal = text;
    final skillIds = getSkillIds();
    if (skillIds.isEmpty || textVal.isEmpty) {
      return TextSpan(text: textVal, style: style);
    }

    final children = <TextSpan>[];
    final colorScheme = Theme.of(context).colorScheme;
    final highlightStyle = (style ?? const TextStyle()).copyWith(
      color: colorScheme.primary,
      fontWeight: FontWeight.bold,
    );

    final escapedIds = skillIds.map(RegExp.escape).join('|');
    final pattern = RegExp(r'\/(' + escapedIds + r')\b');

    textVal.splitMapJoin(
      pattern,
      onMatch: (Match match) {
        final matchedText = match[0]!;
        children.add(TextSpan(text: matchedText, style: highlightStyle));
        return '';
      },
      onNonMatch: (String nonMatch) {
        children.add(TextSpan(text: nonMatch, style: style));
        return '';
      },
    );

    return TextSpan(children: children, style: style);
  }
}
