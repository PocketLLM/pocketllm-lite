import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/design_system/pocket_design_system.dart';
import '../../../../design_system/design_system.dart';
import '../../../model_browser/presentation/widgets/company_logo_badge.dart';
import '../providers/models_provider.dart';

/// The model control in the chat top bar.
///
/// One tappable chip that always shows the active model and opens a sheet to
/// change it. It replaces a narrow dropdown that truncated the name and shared
/// the bar with six icon buttons on a 360 dp screen.
class ModelPickerChip extends StatelessWidget {
  final List<UnifiedModel> models;
  final String selectedId;
  final String? activeLoadedId;
  final ValueChanged<String> onSelected;

  /// Opens model setup (store / import). Offered in the empty state and as a
  /// footer action in the sheet.
  final VoidCallback onGetModels;

  /// When set, the control shows this chat title with the model name in a
  /// smaller line beneath it, on no background, instead of a filled chip.
  final String? title;

  const ModelPickerChip({
    super.key,
    required this.models,
    required this.selectedId,
    required this.activeLoadedId,
    required this.onSelected,
    required this.onGetModels,
    this.title,
  });

  UnifiedModel? get _selected {
    for (final model in models) {
      if (model.id == selectedId) return model;
    }
    return models.isEmpty ? null : models.first;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final selected = _selected;

    if (selected == null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Semantics(
          button: true,
          label: 'Set up a model. Download a model or connect a server.',
          excludeSemantics: true,
          child: Material(
            color: colors.surfaceContainerLow,
            shape: StadiumBorder(
              side: BorderSide(color: colors.outlineVariant),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                onGetModels();
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.only(left: 12, right: 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const _ModelBarStatusDot(ready: false),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Set up a model',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: colors.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      AppIcon(
                        AppIcons.expandMoreRounded,
                        size: 18,
                        color: colors.onSurfaceVariant,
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

    final loaded = selected.id == activeLoadedId;
    final chatTitle = title;
    if (chatTitle != null) {
      return _titled(context, chatTitle, selected, loaded);
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        button: true,
        label: 'Model: ${selected.name}. Double tap to change model.',
        excludeSemantics: true,
        child: Material(
          color: colors.surfaceContainerLow,
          shape: StadiumBorder(
            side: BorderSide(color: colors.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              _openSheet(context);
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.only(left: 12, right: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const _ModelBarStatusDot(ready: true),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        selected.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (loaded) ...[
                      const SizedBox(width: 6),
                      AppIcon(
                        AppIcons.boltRounded,
                        size: 16,
                        color: colors.onSurfaceVariant,
                      ),
                    ],
                    AppIcon(
                      AppIcons.expandMoreRounded,
                      color: colors.onSurfaceVariant,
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

  /// Chat title on top, model name and a chevron below, both cut with "…".
  Widget _titled(
    BuildContext context,
    String chatTitle,
    UnifiedModel selected,
    bool loaded,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      button: true,
      label: '$chatTitle. Model: ${selected.name}. Double tap to change model.',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          HapticFeedback.selectionClick();
          _openSheet(context);
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  chatTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 1),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        selected.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                    if (loaded) ...[
                      const SizedBox(width: 3),
                      AppIcon(
                        AppIcons.boltRounded,
                        size: 12,
                        color: colors.onSurfaceVariant,
                      ),
                    ],
                    AppIcon(
                      AppIcons.expandMoreRounded,
                      size: 16,
                      color: colors.onSurfaceVariant,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openSheet(BuildContext context) {
    showGlassSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _ModelSheet(
        models: models,
        selectedId: _selected?.id,
        activeLoadedId: activeLoadedId,
        onSelected: (id) {
          Navigator.pop(sheetContext);
          onSelected(id);
        },
        onGetModels: () {
          Navigator.pop(sheetContext);
          onGetModels();
        },
      ),
    );
  }
}

/// Model list inside the shared glass sheet. Neutral by design: the selected
/// row is a brighter frosted pane with an ink check, so the sheet reads as one
/// calm material rather than a purple form.
class _ModelSheet extends StatefulWidget {
  final List<UnifiedModel> models;
  final String? selectedId;
  final String? activeLoadedId;
  final ValueChanged<String> onSelected;
  final VoidCallback onGetModels;

  const _ModelSheet({
    required this.models,
    required this.selectedId,
    required this.activeLoadedId,
    required this.onSelected,
    required this.onGetModels,
  });

  @override
  State<_ModelSheet> createState() => _ModelSheetState();
}

class _ModelSheetState extends State<_ModelSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce) {
      _intro.value = 1;
    } else if (_intro.value == 0 && !_intro.isAnimating) {
      _intro.forward();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  Widget _staggered(int index, Widget child) {
    final start = (0.08 + index * 0.07).clamp(0.0, 0.55);
    final animation = CurvedAnimation(
      parent: _intro,
      curve: Interval(start, start + 0.45, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.18),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final local = widget.models.where((m) => m.isLocal).toList();
    final remote = widget.models.where((m) => !m.isLocal).toList();

    var row = 0;
    final children = <Widget>[
      if (local.isNotEmpty) ...[
        _staggered(row++, const _SectionLabel('On this device')),
        for (final model in local) _staggered(row++, _tile(context, model)),
      ],
      if (remote.isNotEmpty) ...[
        _staggered(row++, const _SectionLabel('Connected server')),
        for (final model in remote) _staggered(row++, _tile(context, model)),
      ],
    ];

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.74,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 14, 4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          'Models',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Local models never leave this phone.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                _InkCircleButton(
                  icon: Icons.close_rounded,
                  tooltip: 'Close',
                  onTap: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
              children: children,
            ),
          ),
          _staggered(
            row,
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: widget.onGetModels,
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text('Get more models'),
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.onSurface,
                    foregroundColor: colors.surface,
                    minimumSize: const Size(0, 54),
                    shape: const StadiumBorder(),
                    textStyle: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, UnifiedModel model) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isSelected = model.id == widget.selectedId;
    final loaded = model.id == widget.activeLoadedId;
    final details = <String>[
      if (model.size > 0) _formatSize(model.size),
      model.backend,
      if (model.supportsVision) 'Vision',
    ].join(' · ');
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Semantics(
        selected: isSelected,
        button: true,
        label: '${model.name}${loaded ? ', loaded' : ''}',
        excludeSemantics: true,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: isSelected
                ? (isDark
                    ? colors.onSurface.withValues(alpha: 0.12)
                    : colors.surfaceBright.withValues(alpha: 0.92))
                : colors.surfaceBright.withValues(alpha: isDark ? 0.06 : 0.34),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isSelected
                  ? colors.onSurface.withValues(alpha: isDark ? 0.32 : 0.16)
                  : colors.outlineVariant.withValues(alpha: 0.28),
            ),
            boxShadow: isSelected && !isDark
                ? [
                    BoxShadow(
                      color: colors.shadow.withValues(alpha: 0.06),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Material(
            type: MaterialType.transparency,
            borderRadius: BorderRadius.circular(24),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                widget.onSelected(model.id);
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
                child: Row(
                  children: [
                    CompanyLogoBadge(
                      modelName: model.name,
                      modelId: model.id,
                      source: model.backend,
                      size: 44,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            model.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              if (loaded) ...[
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: colors.tertiary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'Loaded',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colors.onSurface,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (details.isNotEmpty)
                                  Text('  ·  ', style: muted),
                              ],
                              Expanded(
                                child: Text(
                                  details,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: muted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    _SelectionDot(selected: isSelected),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _formatSize(int bytes) {
    const gib = 1024 * 1024 * 1024;
    const mib = 1024 * 1024;
    return bytes >= gib
        ? '${(bytes / gib).toStringAsFixed(1)} GB'
        : '${(bytes / mib).toStringAsFixed(0)} MB';
  }
}

/// Radio-style mark that fills with ink and a check when selected.
class _SelectionDot extends StatelessWidget {
  const _SelectionDot({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: selected ? colors.onSurface : Colors.transparent,
        shape: BoxShape.circle,
        border: Border.all(
          color: selected
              ? colors.onSurface
              : colors.outline.withValues(alpha: 0.4),
          width: 1.5,
        ),
      ),
      child: AnimatedScale(
        scale: selected ? 1 : 0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        child: Icon(Icons.check_rounded, size: 15, color: colors.surface),
      ),
    );
  }
}

/// A solid ink circle with a light glyph: the sheet's close control.
class _InkCircleButton extends StatelessWidget {
  const _InkCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: colors.onSurface,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, size: 20, color: colors.surface),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 8),
      child: Text(
        text,
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

/// Disciplined amber/emerald signal status dot inside the top-bar model pill.
class _ModelBarStatusDot extends StatelessWidget {
  const _ModelBarStatusDot({required this.ready});

  final bool ready;

  @override
  Widget build(BuildContext context) {
    final tokens = PocketDesignTokens.of(context);
    final coreColor = ready ? tokens.success : tokens.warning;
    final haloColor = coreColor.withValues(alpha: 0.16);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: 7,
      height: 7,
      decoration: BoxDecoration(
        color: coreColor,
        shape: BoxShape.circle,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: haloColor,
            spreadRadius: 3,
          ),
        ],
      ),
    );
  }
}
