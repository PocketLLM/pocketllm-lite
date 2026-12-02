import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../core/providers.dart';
import '../../../../design_system/design_system.dart';
import '../../../../l10n/app_localizations.dart';
import '../providers/chat_provider.dart';
import '../widgets/increase_context_sheet.dart';

class ChatSettingsDialog extends ConsumerStatefulWidget {
  const ChatSettingsDialog({super.key});

  @override
  ConsumerState<ChatSettingsDialog> createState() => _ChatSettingsDialogState();
}

class _ChatSettingsDialogState extends ConsumerState<ChatSettingsDialog> {
  double _temp = 0.7;
  double _topP = 0.9;
  String? _selectedSystemPromptId;
  bool _useRag = false;
  bool _useTools = false;

  @override
  void initState() {
    super.initState();
    final state = ref.read(chatProvider);
    _temp = state.temperature;
    _topP = state.topP;
    _useRag = state.useRag;
    _useTools = state.useTools;
    _selectedSystemPromptId = state.systemPromptId;
  }

  void _apply() {
    HapticFeedback.mediumImpact();
    final storage = ref.read(storageServiceProvider);

    String? promptContent;
    if (_selectedSystemPromptId != null) {
      final box = storage.promptBoxListenable.value;
      try {
        final prompt = box.values.firstWhere(
          (p) => p.id == _selectedSystemPromptId,
        );
        promptContent = prompt.content;
      } catch (_) {}
    }

    if (ref.read(chatProvider).useRag != _useRag) {
      ref.read(chatProvider.notifier).toggleRag();
    }

    if (ref.read(chatProvider).useTools != _useTools) {
      ref.read(chatProvider.notifier).toggleTools();
    }

    ref.read(chatProvider.notifier).updateSettings(
          temperature: _temp,
          topP: _topP,
          systemPrompt: promptContent,
          systemPromptId: _selectedSystemPromptId,
        );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final storage = ref.watch(storageServiceProvider);
    final tokens = PocketDesignTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: GlassPanel(
            radius: 28,
            density: GlassDensity.regular,
            shadow: true,
            child: Material(
              type: MaterialType.transparency,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.chatSettings,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: tokens.textStrong,
                              letterSpacing: -0.4,
                            ),
                          ),
                        ),
                        GlassCloseCircleButton(
                          tooltip: l10n.cancel,
                          onTap: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Text(
                          'SYSTEM PROMPT',
                          style: TextStyle(
                            fontSize: 11.2,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                            color: tokens.textMuted,
                          ),
                        ),
                        const Spacer(),
                        if (_selectedSystemPromptId != null)
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedSystemPromptId = null);
                            },
                            child: Text(
                              'Reset',
                              style: TextStyle(
                                fontSize: 12.0,
                                fontWeight: FontWeight.w600,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ValueListenableBuilder(
                      valueListenable: storage.promptBoxListenable,
                      builder: (context, box, _) {
                        final prompts = box.values.toList();
                        var selectedTitle = 'Persona default';
                        if (_selectedSystemPromptId != null) {
                          for (final p in prompts) {
                            if (p.id == _selectedSystemPromptId) {
                              selectedTitle = p.title;
                              break;
                            }
                          }
                        }
                        return PocketGlassSelectRow(
                          value: selectedTitle,
                          statusDotColor: _selectedSystemPromptId != null
                              ? tokens.accent
                              : null,
                          onTap: () async {
                            final picked =
                                await PocketGlassPickerSheet.show<String>(
                              context: context,
                              title: 'System Prompt',
                              selectedValue: _selectedSystemPromptId,
                              emptyMessage: 'No saved system prompts yet.',
                              items: [
                                for (final p in prompts)
                                  PocketPickerItem<String>(
                                    value: p.id,
                                    title: p.title,
                                    icon: LucideIcons.sparkles,
                                  ),
                              ],
                            );
                            if (picked != null && mounted) {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _selectedSystemPromptId = picked;
                              });
                            }
                          },
                        );
                      },
                    ),
                    if (_selectedSystemPromptId != null) ...[
                      const SizedBox(height: 10),
                      const PocketEditorialCallout(
                        title: 'System prompt override active',
                        message:
                            'This template will override the current persona prompt for this chat.',
                      ),
                    ],
                    const SizedBox(height: 20),
                    PocketPrecisionBarSlider(
                      label: 'Temperature',
                      value: _temp,
                      min: 0.0,
                      max: 2.0,
                      step: 0.1,
                      decimals: 1,
                      onChanged: (val) => setState(() => _temp = val),
                    ),
                    const SizedBox(height: 16),
                    PocketPrecisionBarSlider(
                      label: 'Top P',
                      value: _topP,
                      min: 0.0,
                      max: 1.0,
                      step: 0.05,
                      decimals: 2,
                      onChanged: (val) => setState(() => _topP = val),
                    ),
                    const SizedBox(height: 18),
                    Divider(height: 1, color: tokens.hairline),
                    LiquidGlassToggleListTile(
                      contentPadding: const EdgeInsets.symmetric(vertical: 6),
                      title: const Text('Knowledge Base (RAG)'),
                      value: _useRag,
                      onChanged: (val) {
                        HapticFeedback.selectionClick();
                        setState(() => _useRag = val);
                      },
                    ),
                    Divider(height: 1, color: tokens.hairline),
                    LiquidGlassToggleListTile(
                      contentPadding: const EdgeInsets.symmetric(vertical: 6),
                      title: const Text('Native Agentic Tools'),
                      value: _useTools,
                      onChanged: (val) {
                        HapticFeedback.selectionClick();
                        setState(() => _useTools = val);
                      },
                    ),
                    Divider(height: 1, color: tokens.hairline),
                    const SizedBox(height: 10),
                    Text(
                      'CONTEXT & KV CACHE',
                      style: TextStyle(
                        fontSize: 11.2,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: tokens.textMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Builder(
                      builder: (ctx) {
                        final chat = ref.watch(chatProvider);
                        final ctxLabel = chat.activeContextLength >= 1024
                            ? '${chat.activeContextLength ~/ 1024}K tokens'
                            : '${chat.activeContextLength} tokens';
                        return PocketGlassSelectRow(
                          value:
                              '$ctxLabel · KV ${chat.activeKvCacheType.toUpperCase()} · ${chat.activeComputeDevice.toUpperCase()}',
                          onTap: () {
                            HapticFeedback.selectionClick();
                            showIncreaseContextSheet(ctx);
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: PocketActionButton(
                            label: l10n.cancel,
                            variant: PocketButtonVariant.secondary,
                            onPressed: () => Navigator.pop(context),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: PocketActionButton(
                            label: l10n.applyChanges,
                            variant: PocketButtonVariant.primary,
                            onPressed: _apply,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
