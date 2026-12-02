import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/avatar/pixel_orb_avatar.dart';
import '../../../../core/avatar/pixel_orb_engine.dart';
import '../../../../core/design_system/pocket_design_tokens.dart';
import '../../../../core/widgets/context_window_packer.dart';
import '../../../../core/widgets/liquid_glass_chat/liquid_glass_composer.dart';
import '../../../../design_system/design_system.dart';
import '../../../../providers/model_manager_provider.dart';
import '../../../chat/domain/models/chat_message.dart';
import '../../../chat/presentation/providers/chat_provider.dart';
import '../../../chat/presentation/providers/models_provider.dart';
import '../../../chat/presentation/providers/trace_style_provider.dart';
import '../../../chat/presentation/widgets/active_persona_orb.dart';
import '../../../chat/presentation/widgets/chat_bubble.dart';
import '../../../chat/presentation/widgets/increase_context_sheet.dart';
import '../../../chat/presentation/widgets/model_picker_chip.dart';
import '../../../chat/presentation/widgets/model_setup_sheet.dart';
import '../../domain/code_models.dart';
import '../../providers/code_providers.dart';
import '../widgets/background_tasks_sheet.dart';
import '../widgets/device_setup_sheet.dart';
import '../widgets/multi_terminal_sheet.dart';
import '../widgets/permission_mode_sheet.dart';

/// Active Code Mode session screen (`/code/session/:id`).
///
/// Preserves Blorple's existing top app bar (`ModelPickerChip` + `ActivePersonaOrb`)
/// and `LiquidGlassComposerShell`, adding the connected device picker pill,
/// multi-terminal switcher, 5-mode permission selector (in toolbar & `+` sheet),
/// background tasks monitor, inline approval cards, and artifact preview/export.
class CodeSessionScreen extends ConsumerStatefulWidget {
  const CodeSessionScreen({super.key, required this.sessionId});

  final String sessionId;

  @override
  ConsumerState<CodeSessionScreen> createState() => _CodeSessionScreenState();
}

class _CodeSessionScreenState extends ConsumerState<CodeSessionScreen> {
  final TextEditingController _inputCtrl = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final ScrollController _scrollCtrl = ScrollController();
  final ImagePicker _imagePicker = ImagePicker();
  final List<Uint8List> _attachedImages = [];
  ChatMessage? _editingMessage;
  bool _stickToBottom = true;
  bool _followScheduled = false;
  double _lastBottomInset = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(codeSessionsProvider.notifier).openSession(widget.sessionId);
    });
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _focusNode.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    final metrics = notification.metrics;
    final distance = metrics.maxScrollExtent - metrics.pixels;
    final userDriven = notification is ScrollUpdateNotification &&
        notification.dragDetails != null;
    if (userDriven || notification is ScrollEndNotification) {
      _stickToBottom = distance <= 180;
    }
    return false;
  }

  void _follow({bool force = false}) {
    if (force) _stickToBottom = true;
    if (!_stickToBottom || _followScheduled) return;
    _followScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _followScheduled = false;
      if (!mounted || !_scrollCtrl.hasClients || !_stickToBottom) return;
      final position = _scrollCtrl.position;
      final target = position.maxScrollExtent;
      final distance = target - position.pixels;
      if (distance <= 0.5) return;
      if (force && distance > 24) {
        _scrollCtrl.animateTo(
          target,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      } else {
        _scrollCtrl.jumpTo(target);
      }
    });
  }

  void _scrollToBottom() => _follow(force: true);

  Future<void> _send(CodeSession session) async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty) return;
    HapticFeedback.lightImpact();
    final editing = _editingMessage;
    final imgs = [for (final bytes in _attachedImages) base64Encode(bytes)];
    _inputCtrl.clear();
    setState(() {
      _attachedImages.clear();
      _editingMessage = null;
    });
    _scrollToBottom();
    if (editing != null) {
      await ref.read(codeSessionsProvider.notifier).editMessage(
            session.id,
            editing,
            text,
          );
    } else {
      await ref.read(codeSessionsProvider.notifier).sendMessage(
            session.id,
            text,
            images: imgs.isNotEmpty ? imgs : null,
          );
    }
    _scrollToBottom();
  }

  Future<void> _pickPermission(CodeSession session) async {
    final next = await showPermissionModeSheet(
      context,
      currentMode: session.permissionMode,
    );
    if (next != null && mounted) {
      await ref
          .read(codeSessionsProvider.notifier)
          .setPermissionMode(session.id, next);
    }
  }

  Future<void> _openPlusSheet(
    CodeSession session,
    BridgeDevice? device,
  ) async {
    HapticFeedback.selectionClick();
    final choice = await showGlassSheet<String>(
      context: context,
      builder: (sheetCtx) {
        final colors = Theme.of(sheetCtx).colorScheme;
        final mode = session.permissionMode;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _PlusRow(
                icon: LucideIcons.camera,
                label: 'Camera',
                onTap: () => Navigator.pop(sheetCtx, 'camera'),
              ),
              const SizedBox(height: 6),
              _PlusRow(
                icon: LucideIcons.image,
                label: 'Photos',
                onTap: () => Navigator.pop(sheetCtx, 'photos'),
              ),
              const SizedBox(height: 6),
              _PlusRow(
                icon: LucideIcons.terminal,
                label: 'Terminals',
                onTap: () => Navigator.pop(sheetCtx, 'terminal'),
              ),
              const SizedBox(height: 10),
              _PlusRow(
                icon: permissionModeIcon(mode),
                label: 'Permission',
                trailingText: mode.title,
                trailingColor:
                    mode.isDangerous ? colors.error : colors.onSurfaceVariant,
                onTap: () => Navigator.pop(sheetCtx, 'permission'),
              ),
            ],
          ),
        );
      },
    );
    if (!mounted || choice == null) return;
    switch (choice) {
      case 'camera':
        final img = await _imagePicker.pickImage(
          source: ImageSource.camera,
          maxWidth: 1024,
        );
        if (img != null && mounted) {
          final bytes = await img.readAsBytes();
          setState(() => _attachedImages.add(bytes));
        }
      case 'photos':
        final img = await _imagePicker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 1024,
        );
        if (img != null && mounted) {
          final bytes = await img.readAsBytes();
          setState(() => _attachedImages.add(bytes));
        }
      case 'terminal':
        if (device == null) {
          await showConnectDeviceSheet(context, ref);
        } else {
          await showMultiTerminalSheet(
            context,
            device: device,
            initialSessionId: session.terminalSessionId,
            onShareOutput: (cmd, out) {
              ref
                  .read(codeSessionsProvider.notifier)
                  .appendTerminalOutputToSession(
                    session.id,
                    command: cmd,
                    output: out,
                  );
            },
          );
        }
      case 'permission':
        await _pickPermission(session);
    }
  }

  Future<void> _previewArtifact(BridgeArtifact artifact) async {
    await showGlassSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final colors = theme.colorScheme;
        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.82,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            artifact.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontFamily: 'monospace',
                            ),
                          ),
                          Text(
                            '${artifact.formattedSize} · ${artifact.mimeType}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Export / Share',
                      onPressed: () async {
                        final tmp = await getTemporaryDirectory();
                        final file = File('${tmp.path}/${artifact.name}');
                        await file.writeAsBytes(artifact.bytes);
                        await SharePlus.instance.share(
                          ShareParams(files: [XFile(file.path)]),
                        );
                      },
                      icon: const Icon(LucideIcons.share2, size: 18),
                    ),
                    GlassCloseCircleButton(
                      size: 36,
                      onTap: () => Navigator.pop(sheetCtx),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    child: artifact.isImage
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.memory(artifact.bytes),
                          )
                        : Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerHighest
                                  .withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: SelectableText(
                              artifact.isTextLike
                                  ? utf8.decode(
                                      artifact.bytes,
                                      allowMalformed: true,
                                    )
                                  : 'Binary file (${artifact.formattedSize}). Use Share to export.',
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12,
                                height: 1.45,
                              ),
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketDesignTokens.of(context);

    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    if (bottomInset > _lastBottomInset + 20 && _stickToBottom) {
      _lastBottomInset = bottomInset;
      _follow(force: true);
    } else if ((bottomInset - _lastBottomInset).abs() > 2) {
      _lastBottomInset = bottomInset;
    }

    ref.listen(codeSessionsProvider.select((s) => s.streamingContent.length), (
      prev,
      next,
    ) {
      if (next != (prev ?? 0)) _follow();
    });
    ref.listen(
      codeSessionsProvider.select((s) => s.streamingThinkingContent.length),
      (prev, next) {
        if (next != (prev ?? 0)) _follow();
      },
    );
    ref.listen(codeSessionsProvider.select((s) => s.activeToolCalls.length), (
      prev,
      next,
    ) {
      if (next != (prev ?? 0)) _follow(force: true);
    });
    ref.listen(codeSessionsProvider.select((s) => s.isGenerating), (
      prev,
      next,
    ) {
      if (prev == false && next == true) _follow(force: true);
      if (prev == true && next == false) _follow();
    });

    final sessionsState = ref.watch(codeSessionsProvider);
    final session = sessionsState.sessions
        .where((s) => s.id == widget.sessionId)
        .firstOrNull;

    if (session == null) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: FilledButton(
              onPressed: () => context.go('/code'),
              child: const Text('Back to Code'),
            ),
          ),
        ),
      );
    }

    final devicesState = ref.watch(codeDevicesProvider);
    final device = (session.deviceId != null
            ? devicesState.devices
                .where((d) => d.id == session.deviceId)
                .firstOrNull
            : null) ??
        devicesState.activeDevice;
    final deviceSessions = devicesState.sessionsFor(device?.id);
    final runningJobs = devicesState.runningJobsCount;

    final modelsAsync = ref.watch(unifiedModelsProvider);
    final localState = ref.watch(modelManagerProvider);
    final traceStyle = ref.watch(traceStyleProvider);
    final detailedTrace =
        traceStyle == TraceStyle.detailed || traceStyle == TraceStyle.auto;
    final selectedModel = session.model.isNotEmpty
        ? session.model
        : ref.watch(chatProvider.select((s) => s.selectedModel));
    final isGenerating = sessionsState.isGenerating;
    final permMode = session.permissionMode;

    return Scaffold(
      backgroundColor: colors.surface,
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        showBack: true,
        backTooltip: 'Back to Code',
        expandTitle: true,
        centerTitle: false,
        onBack: () {
          HapticFeedback.selectionClick();
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/code');
          }
        },
        titleWidget: Row(
          children: [
            const ActivePersonaOrb(size: 26),
            const SizedBox(width: 8),
            Expanded(
              child: modelsAsync.when(
                data: (models) {
                  if (models.isEmpty) {
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        showModelSetupSheet(context);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                'Set up a model',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.expand_more_rounded,
                              size: 16,
                              color: colors.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  return ModelPickerChip(
                    title: session.messages.isNotEmpty ? session.title : 'Code',
                    models: models,
                    selectedId: selectedModel,
                    activeLoadedId: localState.activeLoadedId,
                    onGetModels: () => showModelSetupSheet(context),
                    onSelected: (newModel) {
                      ref
                          .read(codeSessionsProvider.notifier)
                          .setSessionModel(session.id, newModel);
                      ref.read(chatProvider.notifier).setModel(newModel);
                    },
                  );
                },
                loading: () => const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                error: (_, __) => Text(
                  'Code',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: [
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              IconButton(
                tooltip: 'Background tasks',
                onPressed: () => showBackgroundTasksSheet(
                  context,
                  onJumpToTerminal: (job) {
                    final target = devicesState.devices
                        .where((d) => d.id == job.deviceId)
                        .firstOrNull;
                    if (target != null) {
                      showMultiTerminalSheet(
                        context,
                        device: target,
                        initialSessionId: job.sessionId,
                      );
                    }
                  },
                ),
                icon: runningJobs > 0
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: colors.onSurface,
                        ),
                      )
                    : Icon(
                        LucideIcons.layers,
                        size: 19,
                        color: colors.onSurface,
                      ),
              ),
              if (runningJobs > 0)
                Positioned(
                  right: 4,
                  top: 4,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.success,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '$runningJobs',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: colors.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          GlassMenuButton<String>(
            tooltip: 'Session options',
            icon: const Icon(Icons.more_vert_rounded),
            itemBuilder: (_) => [
              const GlassMenuItem(
                value: 'context',
                label: 'Context',
                icon: LucideIcons.gauge,
              ),
              const GlassMenuItem(
                value: 'tasks',
                label: 'Background tasks',
                icon: LucideIcons.layers,
              ),
              const GlassMenuItem(
                value: 'terminals',
                label: 'Open terminals',
                icon: LucideIcons.terminal,
              ),
              const GlassMenuItem(
                value: 'device',
                label: 'Switch device',
                icon: LucideIcons.smartphone,
              ),
              const GlassMenuItem(
                value: 'guide',
                label: 'Code Mode Guide',
                icon: LucideIcons.info,
              ),
              const GlassMenuItem.divider(),
              const GlassMenuItem(
                value: 'settings',
                label: 'App settings',
                icon: LucideIcons.settings,
              ),
            ],
            onSelected: (action) async {
              switch (action) {
                case 'context':
                  await showIncreaseContextSheet(
                    context,
                    modelIdOverride: selectedModel,
                    liveItems: buildLiveContextBlocks(
                      systemPrompt:
                          'Blorple Code local agent + connected shell runtime context',
                      messages: session.messages,
                      toolSchemaTokens: device != null ? 520 : 0,
                    ),
                  );
                case 'tasks':
                  await showBackgroundTasksSheet(context);
                case 'terminals':
                  if (device == null) {
                    await showConnectDeviceSheet(context, ref);
                  } else {
                    await showMultiTerminalSheet(
                      context,
                      device: device,
                      initialSessionId: session.terminalSessionId,
                      onShareOutput: (cmd, out) {
                        ref
                            .read(codeSessionsProvider.notifier)
                            .appendTerminalOutputToSession(
                              session.id,
                              command: cmd,
                              output: out,
                            );
                      },
                    );
                  }
                case 'device':
                  final picked = await showDevicePickerSheet(
                    context,
                    ref,
                    selectedDeviceId: device?.id,
                  );
                  if (picked != null) {
                    await ref
                        .read(codeSessionsProvider.notifier)
                        .setSessionDevice(session.id, picked);
                  }
                case 'guide':
                  if (context.mounted) {
                    context.push('/code/docs');
                  }
                case 'settings':
                  if (context.mounted) {
                    context.push('/settings');
                  }
              }
            },
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Main chat / empty state area (full-bleed beneath subtle top & bottom blur)
          if (session.messages.isEmpty && !isGenerating)
            Padding(
              padding: EdgeInsets.only(
                top: LiquidGlassDetachedAppBar.bodyInset(context),
                bottom: 180,
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      RepaintBoundary(
                        child: PixelOrbAvatar(
                          seed: 'av1_c0de42fa',
                          fallbackKey: 'blorple_code',
                          size: 68,
                          motion: PixelOrbMotion.calm,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'What are we building?',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            NotificationListener<ScrollNotification>(
              onNotification: _onScrollNotification,
              child: EdgeFade(
                top: LiquidGlassDetachedAppBar.bodyInset(context) + 10,
                bottom: 200 + MediaQuery.paddingOf(context).bottom,
                child: ListView.builder(
                  controller: _scrollCtrl,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    0,
                    LiquidGlassDetachedAppBar.bodyInset(context) + 12,
                    0,
                    214 + MediaQuery.paddingOf(context).bottom,
                  ),
                  itemCount: session.messages.length +
                      (isGenerating ? 1 : 0) +
                      (session.artifacts.isNotEmpty ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index < session.messages.length) {
                      final msg = session.messages[index];
                      return ChatBubble(
                        key: ValueKey(msg),
                        message: msg,
                        detailedTrace: detailedTrace,
                        starSessionId: 'code_${session.id}',
                        reportModelName: selectedModel,
                        onSaveEdit: (target, newContent) {
                          ref
                              .read(codeSessionsProvider.notifier)
                              .editMessage(session.id, target, newContent);
                        },
                        onRequestEdit: (target) {
                          setState(() {
                            _editingMessage = target;
                            _inputCtrl.text = target.content;
                            _inputCtrl.selection = TextSelection.collapsed(
                              offset: target.content.length,
                            );
                          });
                          _focusNode.requestFocus();
                        },
                      );
                    }
                    final streamIdx = session.messages.length;
                    if (isGenerating && index == streamIdx) {
                      final liveMessage = ChatMessage(
                        role: 'assistant',
                        content: sessionsState.streamingContent,
                        timestamp: DateTime.now(),
                        thinkingContent:
                            sessionsState.streamingThinkingContent.isNotEmpty
                                ? sessionsState.streamingThinkingContent
                                : null,
                      );
                      return ChatBubble(
                        key: const ValueKey('code_streaming_turn'),
                        message: liveMessage,
                        isStreaming: true,
                        isModelLoading: sessionsState.isModelLoading,
                        detailedTrace: detailedTrace,
                        streamingToolCalls: sessionsState.activeToolCalls,
                        starSessionId: 'code_${session.id}',
                        reportModelName: selectedModel,
                        onConfirmToolStep: (callId, approved, {editedArgs}) {
                          ref
                              .read(codeSessionsProvider.notifier)
                              .resolveToolConfirmation(
                                callId,
                                approved,
                                editedArgs: editedArgs,
                              );
                        },
                      );
                    }
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _ArtifactsStrip(
                        artifacts: session.artifacts,
                        onOpen: _previewArtifact,
                      ),
                    );
                  },
                ),
              ),
            ),

          // Floating Device/Shell pills + LiquidGlassComposerShell directly on page
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Connected Device pill + Multi-Terminal pill directly above composer
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
                    child: Row(
                      children: [
                        _DeviceSelectorPill(
                          device: device,
                          onTap: () async {
                            HapticFeedback.selectionClick();
                            final picked = await showDevicePickerSheet(
                              context,
                              ref,
                              selectedDeviceId: device?.id,
                            );
                            if (picked != null) {
                              await ref
                                  .read(codeSessionsProvider.notifier)
                                  .setSessionDevice(session.id, picked);
                            }
                          },
                        ),
                        const SizedBox(width: 8),
                        _TerminalShortcutPill(
                          shellCount: deviceSessions.length,
                          connected: device?.isConnected == true,
                          onTap: () async {
                            HapticFeedback.selectionClick();
                            if (device == null) {
                              await showConnectDeviceSheet(context, ref);
                            } else {
                              await showMultiTerminalSheet(
                                context,
                                device: device,
                                initialSessionId: session.terminalSessionId,
                                onShareOutput: (cmd, out) {
                                  ref
                                      .read(codeSessionsProvider.notifier)
                                      .appendTerminalOutputToSession(
                                        session.id,
                                        command: cmd,
                                        output: out,
                                      );
                                },
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),

                  // Existing LiquidGlassComposerShell with Permission Mode pill in bottom toolbar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                    child: LiquidGlassComposerShell(
                      focusNode: _focusNode,
                      showEnhanceButton: false,
                      topBanner: (_editingMessage != null ||
                              _attachedImages.isNotEmpty)
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_editingMessage != null)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colors.onSurface
                                            .withValues(alpha: 0.08),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            LucideIcons.pencil,
                                            size: 14,
                                            color: colors.onSurface,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              'Editing message',
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                color: colors.onSurface,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          InkWell(
                                            borderRadius:
                                                BorderRadius.circular(99),
                                            onTap: () {
                                              setState(
                                                  () => _editingMessage = null);
                                              _inputCtrl.clear();
                                            },
                                            child: Padding(
                                              padding: const EdgeInsets.all(4),
                                              child: Icon(
                                                Icons.close_rounded,
                                                size: 16,
                                                color: colors.onSurface,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                if (_attachedImages.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: SizedBox(
                                      height: 54,
                                      child: ListView.separated(
                                        scrollDirection: Axis.horizontal,
                                        itemCount: _attachedImages.length,
                                        separatorBuilder: (_, __) =>
                                            const SizedBox(width: 8),
                                        itemBuilder: (_, idx) => Stack(
                                          clipBehavior: Clip.none,
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              child: Image.memory(
                                                _attachedImages[idx],
                                                width: 52,
                                                height: 52,
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                            Positioned(
                                              right: -4,
                                              top: -4,
                                              child: GestureDetector(
                                                onTap: () => setState(
                                                  () => _attachedImages
                                                      .removeAt(idx),
                                                ),
                                                child: Container(
                                                  width: 18,
                                                  height: 18,
                                                  decoration: BoxDecoration(
                                                    color: colors.error,
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: Icon(
                                                    Icons.close_rounded,
                                                    size: 12,
                                                    color: colors.onError,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            )
                          : null,
                      inputChild: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: TextField(
                          controller: _inputCtrl,
                          focusNode: _focusNode,
                          enabled: !isGenerating,
                          minLines: 1,
                          maxLines: 5,
                          textInputAction: TextInputAction.newline,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 16,
                            height: 1.45,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Describe a task or ask a question',
                            hintStyle: TextStyle(
                              color: colors.onSurfaceVariant
                                  .withValues(alpha: 0.55),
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
                      leadingActions: [
                        Material(
                          color: colors.onSurface.withValues(alpha: 0.08),
                          shape: const CircleBorder(),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => _openPlusSheet(session, device),
                            child: SizedBox(
                              width: 36,
                              height: 36,
                              child: Icon(
                                Icons.add_rounded,
                                size: 20,
                                color: colors.onSurface,
                              ),
                            ),
                          ),
                        ),
                        // Permission mode pill right in the composer bar (replaces model pill from reference)
                        Material(
                          color: permMode.isDangerous
                              ? colors.errorContainer.withValues(alpha: 0.45)
                              : colors.onSurface.withValues(alpha: 0.08),
                          shape: StadiumBorder(
                            side: BorderSide(
                              color: permMode.isDangerous
                                  ? colors.error.withValues(alpha: 0.55)
                                  : colors.outlineVariant
                                      .withValues(alpha: 0.3),
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => _pickPermission(session),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    permissionModeIcon(permMode),
                                    size: 14,
                                    color: permMode.isDangerous
                                        ? colors.error
                                        : colors.onSurface,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    permMode.title,
                                    style:
                                        theme.textTheme.labelMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: permMode.isDangerous
                                          ? colors.error
                                          : colors.onSurface,
                                    ),
                                  ),
                                  const SizedBox(width: 3),
                                  Icon(
                                    Icons.expand_more_rounded,
                                    size: 15,
                                    color: permMode.isDangerous
                                        ? colors.error
                                        : colors.onSurfaceVariant,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                      trailingAction: Material(
                        color: isGenerating ? colors.error : colors.onSurface,
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: isGenerating
                              ? () => ref
                                  .read(codeSessionsProvider.notifier)
                                  .stopGeneration()
                              : () => _send(session),
                          child: SizedBox(
                            width: 38,
                            height: 38,
                            child: Icon(
                              isGenerating
                                  ? Icons.stop_rounded
                                  : LucideIcons.arrowUp,
                              size: 18,
                              color: isGenerating
                                  ? colors.onError
                                  : colors.surface,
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
        ],
      ),
    );
  }
}

class _DeviceSelectorPill extends StatelessWidget {
  const _DeviceSelectorPill({required this.device, required this.onTap});

  final BridgeDevice? device;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tokens = PocketDesignTokens.of(context);
    final connected = device?.isConnected == true;

    return Flexible(
      child: Material(
        color: colors.onSurface.withValues(alpha: 0.08),
        shape: StadiumBorder(
          side: BorderSide(
            color: colors.outlineVariant.withValues(alpha: 0.3),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      device == null
                          ? LucideIcons.plus
                          : device!.backend == ShellBackendType.termux
                              ? LucideIcons.smartphone
                              : LucideIcons.cpu,
                      size: 14,
                      color: colors.onSurface,
                    ),
                    if (device != null)
                      Positioned(
                        right: -3,
                        top: -3,
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: connected ? tokens.success : tokens.warning,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    device?.name ?? 'Connect device',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colors.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 3),
                Icon(
                  Icons.expand_more_rounded,
                  size: 15,
                  color: colors.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TerminalShortcutPill extends StatelessWidget {
  const _TerminalShortcutPill({
    required this.shellCount,
    required this.connected,
    required this.onTap,
  });

  final int shellCount;
  final bool connected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Material(
      color: colors.onSurface.withValues(alpha: 0.08),
      shape: StadiumBorder(
        side: BorderSide(
          color: colors.outlineVariant.withValues(alpha: 0.3),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.terminal, size: 14, color: colors.onSurface),
              const SizedBox(width: 6),
              Text(
                shellCount > 0 ? '$shellCount' : 'Shell',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colors.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlusRow extends StatelessWidget {
  const _PlusRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailingText,
    this.trailingColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final String? trailingText;
  final Color? trailingColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    return Material(
      color: colors.surfaceBright.withValues(alpha: isDark ? 0.08 : 0.55),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 19, color: trailingColor ?? colors.onSurface),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (trailingText != null)
                Text(
                  trailingText!,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: trailingColor ?? colors.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArtifactsStrip extends StatelessWidget {
  const _ArtifactsStrip({required this.artifacts, required this.onOpen});

  final List<BridgeArtifact> artifacts;
  final ValueChanged<BridgeArtifact> onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final a in artifacts)
            ActionChip(
              avatar: Icon(
                a.isImage ? LucideIcons.image : LucideIcons.fileText,
                size: 15,
                color: colors.onSurface,
              ),
              label: Text('${a.name} · ${a.formattedSize}'),
              onPressed: () => onOpen(a),
              shape: const StadiumBorder(),
              side: BorderSide(color: colors.outlineVariant),
            ),
        ],
      ),
    );
  }
}
