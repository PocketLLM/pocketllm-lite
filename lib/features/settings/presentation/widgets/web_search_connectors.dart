/// Web search inside Connectors: provider rows with their logos, the glass
/// sheets that configure each provider, MCP servers and search behaviour,
/// and the picker the chat composer opens to choose the active search.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/design_system/pocket_controls.dart';
import '../../../../core/providers.dart';
import '../../../../design_system/design_system.dart';
import '../../../../services/network_gateway.dart';
import '../../../../services/search/search_module.dart';

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------

class WebSearchViewState {
  const WebSearchViewState(this.runtime, this.plan);

  final SearchRuntimeConfig runtime;
  final SearchPlan plan;

  SearchSettings get settings => runtime.settings;

  bool isEnabled(ProviderInfo info) =>
      settings.isEnabled(info.id, defaultEnabled: info.defaultEnabled);

  bool hasKey(ProviderInfo info) => runtime.credential(info.keyEnvVar) != null;

  bool isReady(ProviderInfo info) {
    if (info.keyRequired && !hasKey(info)) return false;
    for (final envVar in info.extraEnvVars.values) {
      if (info.id == 'brightdata' &&
          runtime.credential(envVar) == null &&
          settings.extras[info.id]?['zone'] == null) {
        return false;
      }
    }
    if (info.id == 'crawl4ai') {
      return (settings.baseUrls['crawl4ai']?.isNotEmpty ?? false) ||
          runtime.credential(info.baseUrlEnvVar) != null;
    }
    return true;
  }

  /// Self-hosted servers count only once the person gave an address; the
  /// `localhost:8080` SearXNG default stays a silent fallback.
  bool userConfigured(String id) {
    final info = providerInfoFor(id);
    if (info == null || !info.selfHosted) return true;
    final saved = settings.baseUrls[id]?.trim();
    return (saved != null && saved.isNotEmpty) ||
        runtime.credential(info.baseUrlEnvVar) != null;
  }

  /// Providers offered as the active search.
  List<PlannedProvider> get choosable =>
      plan.providers.where((p) => userConfigured(p.id)).toList(growable: false);

  PlannedProvider? planned(String id) =>
      plan.providers.where((p) => p.id == id).firstOrNull;

  /// The provider the model searches with first.
  String? get activeId {
    final preferred = settings.preferredProvider;
    if (preferred != null && planned(preferred) != null) return preferred;
    return null;
  }
}

final webSearchViewProvider =
    FutureProvider.autoDispose<WebSearchViewState>((ref) async {
  final source = ref.watch(searchConfigSourceProvider);
  final router = ref.watch(searchRouterProvider);
  final runtime = await source.load();
  final plan = await router.refreshPlan();
  return WebSearchViewState(runtime, plan);
});

ProviderInfo? providerInfoFor(String id) =>
    searchProviderCatalog.where((info) => info.id == id).firstOrNull;

String providerDisplayName(String id, WebSearchViewState? view) {
  if (id.startsWith('mcp:') && view != null) {
    final server =
        view.runtime.mcpServers.where((s) => s.providerId == id).firstOrNull;
    if (server != null) return server.name;
  }
  return providerInfoFor(id)?.name ?? id;
}

// ---------------------------------------------------------------------------
// Logo
// ---------------------------------------------------------------------------

/// The provider's own logo, bundled with the app so it shows offline.
class SearchProviderLogo extends StatelessWidget {
  const SearchProviderLogo(
      {super.key, required this.providerId, this.size = 40});

  final String providerId;
  final double size;

  static String _base(String id) {
    if (id.startsWith('mcp:')) return 'mcp';
    return switch (id) {
      'jina_reader' => 'jina',
      'tinyfish_fetch' => 'tinyfish',
      _ => id,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final base = _base(providerId);
    final fallback = Icon(
      LucideIcons.globe,
      size: size * 0.5,
      color: colors.onSurfaceVariant,
    );
    final Widget image = base == 'searxng'
        ? SvgPicture.asset(
            'assets/search_logos/searxng.svg',
            fit: BoxFit.contain,
            placeholderBuilder: (_) => fallback,
          )
        : Image.asset(
            'assets/search_logos/$base.png',
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            errorBuilder: (_, __, ___) => fallback,
          );
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.16),
      decoration: BoxDecoration(
        // Logos are drawn for light backgrounds, so the tile stays light.
        color: isDark
            ? colors.onSurface.withValues(alpha: 0.92)
            : colors.surfaceBright,
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: isDark ? 0.2 : 0.45),
        ),
      ),
      child: ExcludeSemantics(child: image),
    );
  }
}

// ---------------------------------------------------------------------------
// Section shown in Connectors › Tools
// ---------------------------------------------------------------------------

class WebSearchConnectorsSection extends ConsumerWidget {
  const WebSearchConnectorsSection({super.key, required this.toolRows});

  /// The web tool toggles (web_search, fetch_url, ...) from the catalog.
  final List<Widget> toolRows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(webSearchViewProvider);
    final view = async.asData?.value;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final activeId = view?.activeId;
    final choosable = view?.choosable ?? const <PlannedProvider>[];
    final firstId = choosable.isEmpty ? null : choosable.first.id;
    final shownId = activeId ?? firstId;

    String providerStatus(ProviderInfo info) {
      if (view == null) return info.blurb;
      if (!view.isEnabled(info)) return 'Off';
      final planned = view.planned(info.id);
      if (planned?.coolingDown ?? false) {
        return 'Paused · ${planned!.cooldownReason ?? 'cooling down'}';
      }
      if (info.keyRequired) {
        return view.hasKey(info) ? 'Key saved' : 'Add your key';
      }
      if (info.selfHosted) {
        return view.userConfigured(info.id) && view.isReady(info)
            ? 'Server set'
            : 'Add your server';
      }
      return info.keyOptional && view.hasKey(info)
          ? 'Ready · key saved'
          : 'Ready · no key';
    }

    Widget providerRow(ProviderInfo info) => _ProviderRow(
          providerId: info.id,
          title: info.name,
          subtitle: providerStatus(info),
          active: info.id == activeId,
          off: view != null && !view.isEnabled(info),
          onTap: () => showSearchProviderSheet(context, info),
        );

    List<ProviderInfo> where(bool Function(ProviderInfo) test) =>
        searchProviderCatalog.where(test).toList();

    final free = where((i) =>
        i.tier == SearchTier.free && !contentExtractorIds.contains(i.id));
    final readers = where((i) => contentExtractorIds.contains(i.id));
    final aiNative = where((i) =>
        i.tier == SearchTier.aiNative && !contentExtractorIds.contains(i.id));
    final serp = where((i) => i.tier == SearchTier.serpGrounding);
    final enterprise = where((i) =>
        i.tier == SearchTier.browser && !contentExtractorIds.contains(i.id));
    final mcpServers = view?.runtime.mcpServers ?? const <McpServerConfig>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const M3SectionHeader(
          title: 'Web Search & Research',
          icon: LucideIcons.globe,
          padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
        ),
        AppGroup(
          children: [
            _ProviderRow(
              providerId: shownId ?? 'duckduckgo',
              title: 'Active search',
              subtitle: view == null
                  ? 'Loading…'
                  : view.plan.blockedReason ??
                      (activeId != null
                          ? providerDisplayName(activeId, view)
                          : firstId != null
                              ? 'Automatic · ${providerDisplayName(firstId, view)} first'
                              : 'Nothing set up yet'),
              trailingLabel: 'Change',
              onTap: () => showWebSearchPickerSheet(context),
            ),
            _IconRow(
              icon: LucideIcons.slidersHorizontal,
              title: 'Search behaviour',
              subtitle: view == null
                  ? ' '
                  : 'Order: ${SearchPlan(choosable).describe(max: 3)}',
              onTap: () => showSearchBehaviourSheet(context),
            ),
            ...toolRows,
          ],
        ),
        _GroupLabel('Free & self-hosted'),
        AppGroup(children: [for (final info in free) providerRow(info)]),
        _GroupLabel('AI search · your key'),
        AppGroup(children: [for (final info in aiNative) providerRow(info)]),
        _GroupLabel('Google results & grounding · your key'),
        AppGroup(
          children: [
            for (final info in serp) providerRow(info),
            _IconRow(
              icon: LucideIcons.sparkles,
              title: "Model's own web search",
              subtitle: view?.settings.nativeGrounding ?? false
                  ? 'On · OpenAI search models search by themselves'
                  : 'Off · used only when no search key is set',
              onTap: () => showSearchBehaviourSheet(context),
            ),
          ],
        ),
        _GroupLabel('Enterprise · your key'),
        AppGroup(children: [for (final info in enterprise) providerRow(info)]),
        _GroupLabel('Page readers'),
        AppGroup(children: [for (final info in readers) providerRow(info)]),
        _GroupLabel('MCP servers'),
        AppGroup(
          children: [
            for (final server in mcpServers)
              _ProviderRow(
                providerId: server.providerId,
                title: server.name,
                subtitle: server.enabled
                    ? '${server.preset.label} · ${Uri.tryParse(server.url)?.host ?? server.url}'
                    : 'Off',
                active: server.providerId == activeId,
                off: !server.enabled,
                onTap: () => showMcpServerSheet(context, existing: server),
              ),
            _IconRow(
              icon: LucideIcons.plus,
              title: 'Add MCP search server',
              subtitle: 'Tavily, Brave, Exa, Firecrawl, Bright Data, SearXNG',
              onTap: () => showMcpServerSheet(context),
            ),
          ],
        ),
        if (async.hasError)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              'Could not read web search settings: ${async.error}',
              style: theme.textTheme.bodySmall?.copyWith(color: colors.error),
            ),
          ),
      ],
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 18, 20, 8),
      child: Text(
        text,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ProviderRow extends StatelessWidget {
  const _ProviderRow({
    required this.providerId,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.active = false,
    this.off = false,
    this.trailingLabel,
  });

  final String providerId;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool active;
  final bool off;
  final String? trailingLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          child: Row(
            children: [
              Opacity(
                opacity: off ? 0.45 : 1,
                child: SearchProviderLogo(providerId: providerId, size: 38),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (active) ...[
                const _StatusPill(label: 'Active', strong: true),
                const SizedBox(width: 6),
              ],
              if (trailingLabel != null) ...[
                _StatusPill(label: trailingLabel!),
                const SizedBox(width: 4),
              ],
              Icon(
                LucideIcons.chevronRight,
                size: 18,
                color: colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconRow extends StatelessWidget {
  const _IconRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          child: Row(
            children: [
              LiquidGlassIconBadge(
                icon: icon,
                tone: GlassIconTone.neutral,
                size: 38,
                iconSize: 18,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                LucideIcons.chevronRight,
                size: 18,
                color: colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, this.strong = false});

  final String label;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: strong ? colors.onSurface : colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: strong ? colors.surface : colors.onSurfaceVariant,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Shared sheet pieces
// ---------------------------------------------------------------------------

InputDecoration glassFieldDecoration(
  BuildContext context, {
  required String label,
  String? hint,
  String? errorText,
  Widget? suffix,
}) {
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final isDark = theme.brightness == Brightness.dark;
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: color, width: width),
      );
  final idle = colors.outlineVariant.withValues(alpha: isDark ? 0.28 : 0.34);
  return InputDecoration(
    labelText: label,
    hintText: hint,
    errorText: errorText,
    suffixIcon: suffix,
    filled: true,
    fillColor: isDark
        ? colors.surfaceBright.withValues(alpha: 0.08)
        : colors.surfaceBright.withValues(alpha: 0.72),
    border: border(idle),
    enabledBorder: border(idle),
    focusedBorder: border(colors.primary.withValues(alpha: 0.45), 1.4),
    errorBorder: border(colors.error.withValues(alpha: 0.75)),
    focusedErrorBorder: border(colors.error, 1.4),
  );
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({
    required this.title,
    this.subtitle,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      children: [
        if (leading != null) ...[leading!, const SizedBox(width: 12)],
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.35,
                  ),
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 8),
        GlassCloseCircleButton(
          tooltip: 'Close',
          size: 38,
          onTap: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

/// Frame shared by every sheet here: header, scrollable body, keyboard-safe.
class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.header, required this.children});

  final Widget header;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.86),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              header,
              const SizedBox(height: 14),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlassToggleRow extends StatelessWidget {
  const _GlassToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      decoration: BoxDecoration(
        color: isDark
            ? colors.surfaceBright.withValues(alpha: 0.06)
            : colors.surfaceBright.withValues(alpha: 0.56),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: isDark ? 0.24 : 0.3),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          LiquidGlassToggle(
            value: value,
            style: LiquidGlassToggleStyle.compact,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _ResultBanner extends StatelessWidget {
  const _ResultBanner({required this.ok, required this.message});

  final bool ok;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: AppBanner(
        kind: ok ? AppBannerKind.success : AppBannerKind.error,
        message: message,
        liveRegion: true,
      ),
    );
  }
}

Future<void> _openLink(BuildContext context, WidgetRef ref, String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  try {
    await ref
        .read(externalNavigationServiceProvider)
        .openHttpUrl(uri, trigger: 'search_provider_link');
  } catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$error'), behavior: SnackBarBehavior.floating),
    );
  }
}

String _describeFailure(Object error) {
  if (error is SearchUnavailableError) {
    if (error.attempts.isEmpty) return error.message;
    final attempt = error.attempts.last;
    return '${attempt.providerName}: ${attempt.message ?? attempt.outcome}';
  }
  return '$error';
}

// ---------------------------------------------------------------------------
// Provider sheet
// ---------------------------------------------------------------------------

Future<void> showSearchProviderSheet(BuildContext context, ProviderInfo info) {
  return showGlassSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ProviderSheet(info: info),
  );
}

class _ProviderSheet extends ConsumerStatefulWidget {
  const _ProviderSheet({required this.info});
  final ProviderInfo info;

  @override
  ConsumerState<_ProviderSheet> createState() => _ProviderSheetState();
}

class _ProviderSheetState extends ConsumerState<_ProviderSheet> {
  final _keyCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();
  final Map<String, TextEditingController> _extraCtrls = {};
  bool _obscure = true;
  bool _busy = false;
  bool _loaded = false;
  String? _savedKey;
  bool? _testOk;
  String? _testMessage;

  ProviderInfo get info => widget.info;
  bool get _isReader => contentExtractorIds.contains(info.id);
  bool get _takesKey => info.keyEnvVar != null;

  @override
  void initState() {
    super.initState();
    for (final key in info.extraEnvVars.keys) {
      _extraCtrls[key] = TextEditingController();
    }
    _keyCtrl.addListener(_refresh);
    _urlCtrl.addListener(_refresh);
    _load();
  }

  Future<void> _load() async {
    final source = ref.read(searchConfigSourceProvider);
    final settings = source.readSettings();
    if (info.keyEnvVar != null) {
      _savedKey = await source.readCredential(info.keyEnvVar!);
    }
    _urlCtrl.text = settings.baseUrls[info.id] ?? '';
    for (final entry in _extraCtrls.entries) {
      entry.value.text = settings.extras[info.id]?[entry.key] ??
          await source.readCredential(info.extraEnvVars[entry.key]!) ??
          '';
    }
    if (mounted) setState(() => _loaded = true);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  /// A keyed provider can only become the active search once it has a key.
  bool get _canActivate {
    if (info.keyRequired && _savedKey == null && _keyCtrl.text.trim().isEmpty) {
      return false;
    }
    if (info.id == 'brightdata' &&
        (_extraCtrls['zone']?.text.trim().isEmpty ?? true)) {
      return false;
    }
    return true;
  }

  @override
  void dispose() {
    _keyCtrl.removeListener(_refresh);
    _urlCtrl.removeListener(_refresh);
    _keyCtrl.dispose();
    _urlCtrl.dispose();
    for (final ctrl in _extraCtrls.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  Future<void> _save({bool quiet = false}) async {
    final source = ref.read(searchConfigSourceProvider);
    var settings = source.readSettings();
    final newKey = _keyCtrl.text.trim();
    if (_takesKey && newKey.isNotEmpty) {
      await source.saveCredential(info.keyEnvVar!, newKey);
      _savedKey = newKey;
      _keyCtrl.clear();
    }
    if (info.selfHosted) {
      final url = _urlCtrl.text.trim();
      final baseUrls = {...settings.baseUrls};
      if (url.isEmpty) {
        baseUrls.remove(info.id);
      } else {
        baseUrls[info.id] = url;
      }
      settings = settings.copyWith(baseUrls: baseUrls);
    }
    if (_extraCtrls.isNotEmpty) {
      final extras = {...settings.extras};
      extras[info.id] = {
        for (final entry in _extraCtrls.entries)
          if (entry.value.text.trim().isNotEmpty)
            entry.key: entry.value.text.trim(),
      };
      settings = settings.copyWith(extras: extras);
    }
    await source.saveSettings(settings);
    ref.invalidate(webSearchViewProvider);
    if (!quiet && mounted) {
      HapticFeedback.lightImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${info.name} saved'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _removeKey() async {
    if (info.keyEnvVar == null) return;
    await ref
        .read(searchConfigSourceProvider)
        .saveCredential(info.keyEnvVar!, '');
    ref.invalidate(webSearchViewProvider);
    if (mounted) setState(() => _savedKey = null);
  }

  Future<void> _setEnabled(bool enabled) async {
    final source = ref.read(searchConfigSourceProvider);
    var settings = source.readSettings().withProviderEnabled(
          info.id,
          enabled,
          defaultEnabled: info.defaultEnabled,
        );
    if (!enabled && settings.preferredProvider == info.id) {
      settings = settings.copyWith(clearPreferred: true);
    }
    await source.saveSettings(settings);
    ref.invalidate(webSearchViewProvider);
    if (mounted) setState(() {});
  }

  Future<void> _makeActive() async {
    await _save(quiet: true);
    final source = ref.read(searchConfigSourceProvider);
    final settings = source.readSettings().withProviderEnabled(
          info.id,
          true,
          defaultEnabled: info.defaultEnabled,
        );
    await source.saveSettings(settings.copyWith(preferredProvider: info.id));
    ref.invalidate(webSearchViewProvider);
    if (!mounted) return;
    HapticFeedback.lightImpact();
    Navigator.of(context).pop();
  }

  Future<void> _test() async {
    setState(() {
      _busy = true;
      _testOk = null;
      _testMessage = null;
    });
    await _save(quiet: true);
    final router = ref.read(searchRouterProvider);
    try {
      if (_isReader) {
        final page = await router.fetchPageWith(
          info.id,
          Uri.parse('https://en.wikipedia.org/wiki/Large_language_model'),
        );
        _testOk = true;
        _testMessage = 'Read a test page: ${page.markdown.length} characters.';
      } else {
        final stopwatch = Stopwatch()..start();
        final response = await router.search(
          SearchRequest(
              query: 'open source on-device language models', maxResults: 3),
          onlyProvider: info.id,
        );
        _testOk = response.results.isNotEmpty;
        _testMessage = response.results.isEmpty
            ? 'Connected, but no results came back.'
            : '${response.results.length} results in '
                '${stopwatch.elapsedMilliseconds} ms · '
                '${response.results.first.title}';
      }
    } catch (error) {
      _testOk = false;
      _testMessage = _describeFailure(error);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final view = ref.watch(webSearchViewProvider).asData?.value;
    final enabled = view?.isEnabled(info) ?? info.defaultEnabled;
    final isActive = view?.settings.preferredProvider == info.id;
    final tierLabel = _isReader ? 'Page reader' : info.tier.label;

    return _SheetFrame(
      header: _SheetHeader(
        title: info.name,
        subtitle: tierLabel,
        leading: SearchProviderLogo(providerId: info.id, size: 44),
      ),
      children: [
        Text(
          info.blurb,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
            height: 1.4,
          ),
        ),
        if (info.freeTierNote != null) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: _StatusPill(label: info.freeTierNote!),
          ),
        ],
        const SizedBox(height: 14),
        _GlassToggleRow(
          title: _isReader ? 'Use to read pages' : 'Use for web search',
          subtitle: enabled ? 'On' : 'Off · never contacted',
          value: enabled,
          onChanged: _setEnabled,
        ),
        if (!_loaded)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
          )
        else ...[
          if (info.selfHosted) ...[
            const SizedBox(height: 6),
            TextField(
              controller: _urlCtrl,
              keyboardType: TextInputType.url,
              autocorrect: false,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13.2),
              decoration: glassFieldDecoration(
                context,
                label: 'Server address',
                hint: info.id == 'searxng'
                    ? 'http://192.168.1.20:8080'
                    : 'http://192.168.1.20:11235',
              ),
            ),
            const SizedBox(height: 4),
            Text(
              info.id == 'searxng'
                  ? 'Empty uses http://localhost:8080. JSON output must be on '
                      'in the server settings.'
                  : 'The Crawl4AI Docker server (port 11235 by default).',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
          if (_takesKey) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _keyCtrl,
              obscureText: _obscure,
              autocorrect: false,
              enableSuggestions: false,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13.2),
              decoration: glassFieldDecoration(
                context,
                label: info.keyRequired ? 'API key' : 'API key (optional)',
                hint: _savedKey == null
                    ? info.keyEnvVar
                    : 'Saved ••••${_savedKey!.length > 4 ? _savedKey!.substring(_savedKey!.length - 4) : ''} · type to replace',
                suffix: IconButton(
                  tooltip: _obscure ? 'Show key' : 'Hide key',
                  icon: Icon(
                    _obscure ? LucideIcons.eye : LucideIcons.eyeOff,
                    size: 18,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Stored in this phone\'s secure storage. Sent only to ${info.hosts.isEmpty ? info.name : info.hosts.first}.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
          for (final entry in _extraCtrls.entries) ...[
            const SizedBox(height: 12),
            TextField(
              controller: entry.value,
              autocorrect: false,
              decoration: glassFieldDecoration(
                context,
                label: switch (entry.key) {
                  'zone' => 'SERP zone name',
                  'project_id' => 'Project ID (optional)',
                  _ => entry.key,
                },
                hint: info.extraEnvVars[entry.key],
              ),
            ),
          ],
        ],
        if (_testMessage != null)
          _ResultBanner(ok: _testOk ?? false, message: _testMessage!),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: LiquidGlassPrimaryButton(
                label: _busy ? 'Testing…' : 'Test',
                icon: LucideIcons.flaskConical,
                secondary: true,
                onPressed: _busy || !enabled ? null : _test,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: LiquidGlassPrimaryButton(
                label: 'Save',
                onPressed: _busy ? null : () => _save(),
              ),
            ),
          ],
        ),
        if (!_isReader) ...[
          const SizedBox(height: 10),
          LiquidGlassPrimaryButton(
            label: isActive
                ? 'Active search'
                : _canActivate
                    ? 'Use as active search'
                    : 'Add a key to use this search',
            icon: isActive ? LucideIcons.check : LucideIcons.target,
            secondary: isActive,
            onPressed: isActive || _busy || !_canActivate ? null : _makeActive,
          ),
        ],
        const SizedBox(height: 6),
        Wrap(
          spacing: 4,
          children: [
            if (info.signupUrl != null)
              TextButton.icon(
                onPressed: () => _openLink(context, ref, info.signupUrl!),
                icon: const Icon(LucideIcons.keyRound, size: 16),
                label: const Text('Get a key'),
              ),
            if (info.docsUrl != null)
              TextButton.icon(
                onPressed: () => _openLink(context, ref, info.docsUrl!),
                icon: const Icon(LucideIcons.bookOpen, size: 16),
                label: const Text('Docs'),
              ),
            if (_savedKey != null)
              TextButton.icon(
                onPressed: _removeKey,
                style: TextButton.styleFrom(foregroundColor: colors.error),
                icon: const Icon(LucideIcons.trash2, size: 16),
                label: const Text('Remove key'),
              ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Behaviour sheet
// ---------------------------------------------------------------------------

Future<void> showSearchBehaviourSheet(BuildContext context) {
  return showGlassSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _BehaviourSheet(),
  );
}

class _BehaviourSheet extends ConsumerStatefulWidget {
  const _BehaviourSheet();

  @override
  ConsumerState<_BehaviourSheet> createState() => _BehaviourSheetState();
}

class _BehaviourSheetState extends ConsumerState<_BehaviourSheet> {
  late SearchSettings _settings;
  late final TextEditingController _regionCtrl;
  late final TextEditingController _allowlistCtrl;
  final _queryCtrl = TextEditingController(text: 'latest Flutter release');
  bool _searching = false;
  SearchResponse? _response;
  String? _error;

  @override
  void initState() {
    super.initState();
    _settings = ref.read(searchConfigSourceProvider).readSettings();
    _regionCtrl = TextEditingController(text: _settings.defaultRegion ?? '');
    _allowlistCtrl = TextEditingController(
      text: _settings.readUrlAllowlist.join(', '),
    );
  }

  @override
  void dispose() {
    _regionCtrl.dispose();
    _allowlistCtrl.dispose();
    _queryCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveAllowlist() async {
    final parts = _allowlistCtrl.text.split(RegExp(r'[\s,;]+'));
    await _update(_settings.copyWith(readUrlAllowlist: parts));
  }

  Future<void> _update(SearchSettings next) async {
    setState(() => _settings = next);
    await ref.read(searchConfigSourceProvider).saveSettings(next);
    ref.invalidate(webSearchViewProvider);
  }

  Future<void> _saveRegion() async {
    final raw = _regionCtrl.text.trim().toLowerCase();
    if (raw.isEmpty) {
      await _update(_settings.copyWith(clearRegion: true));
    } else if (RegExp(r'^[a-z]{2}$').hasMatch(raw)) {
      await _update(_settings.copyWith(defaultRegion: raw));
    }
  }

  Future<void> _runTest() async {
    final query = _queryCtrl.text.trim();
    if (query.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _searching = true;
      _response = null;
      _error = null;
    });
    try {
      _response = await ref.read(searchRouterProvider).search(
            SearchRequest(
              query: query,
              maxResults: 3,
              region: _settings.defaultRegion,
            ),
          );
    } catch (error) {
      _error = _describeFailure(error);
    }
    if (mounted) setState(() => _searching = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final attempts = (_response?.rawMetadata['attempts'] as List?)
            ?.whereType<Map>()
            .toList() ??
        const <Map>[];

    return _SheetFrame(
      header: const _SheetHeader(
        title: 'Search behaviour',
        subtitle: 'How the model picks and falls back between providers.',
      ),
      children: [
        Text(
          'Order',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        PocketGlassSegmentedControl<SearchRoutingMode>(
          selected: _settings.routingMode,
          options: const [
            PocketSegmentOption(
              value: SearchRoutingMode.auto,
              label: 'Auto',
              icon: LucideIcons.sparkles,
            ),
            PocketSegmentOption(
              value: SearchRoutingMode.freeOnly,
              label: 'Free only',
              icon: LucideIcons.leaf,
            ),
            PocketSegmentOption(
              value: SearchRoutingMode.byokFirst,
              label: 'Keys first',
              icon: LucideIcons.keyRound,
            ),
          ],
          onChanged: (mode) => _update(_settings.copyWith(routingMode: mode)),
        ),
        const SizedBox(height: 6),
        Text(
          switch (_settings.routingMode) {
            SearchRoutingMode.auto =>
              'Your active search first, then your keys, your own server, and free fallbacks.',
            SearchRoutingMode.freeOnly =>
              'Only your own server and keyless services. Keys are never used.',
            SearchRoutingMode.byokFirst =>
              'Every provider with your key before any free service.',
          },
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        _GlassToggleRow(
          title: 'Read result pages',
          subtitle: 'Fetch the top ${_settings.contentPages} pages as text '
              'for better answers. Slower; uses your page reader.',
          value: _settings.fetchContentByDefault,
          onChanged: (v) =>
              _update(_settings.copyWith(fetchContentByDefault: v)),
        ),
        if (_settings.fetchContentByDefault)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: PocketGlassSegmentedControl<int>(
              selected: _settings.contentPages,
              height: 40,
              options: const [
                PocketSegmentOption(value: 1, label: '1 page'),
                PocketSegmentOption(value: 2, label: '2'),
                PocketSegmentOption(value: 3, label: '3'),
                PocketSegmentOption(value: 5, label: '5'),
              ],
              onChanged: (n) => _update(_settings.copyWith(contentPages: n)),
            ),
          ),
        _GlassToggleRow(
          title: 'Free fallbacks',
          subtitle: 'DuckDuckGo, Wikipedia, arXiv and Jina Reader when your '
              'providers fail.',
          value: _settings.keylessFallbacks,
          onChanged: (v) => _update(_settings.copyWith(keylessFallbacks: v)),
        ),
        _GlassToggleRow(
          title: "Model's own web search",
          subtitle: 'When no search key is set and the chat uses an OpenAI '
              'search model with your key, let the model search by itself.',
          value: _settings.nativeGrounding,
          onChanged: (v) => _update(_settings.copyWith(nativeGrounding: v)),
        ),
        const SizedBox(height: 4),
        Text(
          'Search budget per turn',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        PocketGlassSegmentedControl<int>(
          selected: const [1, 3, 5, 10].contains(_settings.searchBudgetPerTurn)
              ? _settings.searchBudgetPerTurn
              : 3,
          height: 40,
          options: const [
            PocketSegmentOption(value: 1, label: '1 call'),
            PocketSegmentOption(value: 3, label: '3'),
            PocketSegmentOption(value: 5, label: '5'),
            PocketSegmentOption(value: 10, label: '10'),
          ],
          onChanged: (n) => _update(_settings.copyWith(searchBudgetPerTurn: n)),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _allowlistCtrl,
          textCapitalization: TextCapitalization.none,
          autocorrect: false,
          decoration: glassFieldDecoration(
            context,
            label: 'Page reader domain allowlist (optional)',
            hint: 'wikipedia.org, docs.flutter.dev (empty = any)',
          ),
          onChanged: (_) => _saveAllowlist(),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _regionCtrl,
          maxLength: 2,
          textCapitalization: TextCapitalization.none,
          autocorrect: false,
          decoration: glassFieldDecoration(
            context,
            label: 'Region (optional)',
            hint: 'us, de, in…',
          ),
          onChanged: (_) => _saveRegion(),
        ),
        const SizedBox(height: 8),
        Text(
          'Try it',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _queryCtrl,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _runTest(),
          decoration: glassFieldDecoration(context, label: 'Test search'),
        ),
        const SizedBox(height: 10),
        LiquidGlassPrimaryButton(
          label: _searching ? 'Searching…' : 'Run test search',
          icon: LucideIcons.search,
          onPressed: _searching ? null : _runTest,
        ),
        if (_error != null) _ResultBanner(ok: false, message: _error!),
        if (_response != null) ...[
          _ResultBanner(
            ok: _response!.results.isNotEmpty,
            message: _response!.results.isEmpty
                ? 'No results.'
                : 'Answered by ${_response!.rawMetadata['provider_name'] ?? _response!.provider} '
                    'with ${_response!.results.length} results.',
          ),
          const SizedBox(height: 8),
          for (final attempt in attempts)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  SearchProviderLogo(
                    providerId: '${attempt['provider']}',
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${attempt['name']} · ${attempt['outcome']}'
                      '${attempt['message'] == null ? '' : ' · ${attempt['message']}'}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  Text(
                    '${attempt['latency_ms']} ms',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// MCP server sheet
// ---------------------------------------------------------------------------

Future<void> showMcpServerSheet(
  BuildContext context, {
  McpServerConfig? existing,
}) {
  return showGlassSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _McpSheet(existing: existing),
  );
}

class _McpSheet extends ConsumerStatefulWidget {
  const _McpSheet({this.existing});
  final McpServerConfig? existing;

  @override
  ConsumerState<_McpSheet> createState() => _McpSheetState();
}

class _McpSheetState extends ConsumerState<_McpSheet> {
  late McpSearchPreset _preset;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _urlCtrl;
  late final TextEditingController _toolCtrl;
  late final TextEditingController _tokenCtrl;
  late final TextEditingController _headerCtrl;
  late final TextEditingController _queryArgCtrl;
  late final TextEditingController _countArgCtrl;
  bool _enabled = true;
  bool _busy = false;
  String? _error;
  bool? _checkOk;
  String? _checkMessage;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _preset = e?.preset ?? McpSearchPreset.tavily;
    _nameCtrl = TextEditingController(text: e?.name ?? _preset.label);
    _urlCtrl = TextEditingController(text: e?.url ?? '');
    _toolCtrl = TextEditingController(text: e?.toolName ?? '');
    _tokenCtrl = TextEditingController(text: e?.authToken ?? '');
    _headerCtrl = TextEditingController(text: e?.authHeader ?? 'Authorization');
    _queryArgCtrl = TextEditingController(text: e?.queryArg ?? 'query');
    _countArgCtrl = TextEditingController(text: e?.countArg ?? '');
    _enabled = e?.enabled ?? true;
  }

  @override
  void dispose() {
    for (final c in [
      _nameCtrl,
      _urlCtrl,
      _toolCtrl,
      _tokenCtrl,
      _headerCtrl,
      _queryArgCtrl,
      _countArgCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  McpServerConfig? _build() {
    final url = _urlCtrl.text.trim();
    final problem = McpServerConfig.validateUrl(url);
    if (problem != null) {
      setState(() => _error = problem);
      return null;
    }
    setState(() => _error = null);
    return McpServerConfig(
      id: widget.existing?.id ?? const Uuid().v4().substring(0, 8),
      name:
          _nameCtrl.text.trim().isEmpty ? _preset.label : _nameCtrl.text.trim(),
      url: url,
      preset: _preset,
      toolName: _toolCtrl.text.trim().isEmpty ? null : _toolCtrl.text.trim(),
      authHeader: _headerCtrl.text.trim().isEmpty
          ? 'Authorization'
          : _headerCtrl.text.trim(),
      authToken: _tokenCtrl.text.trim().isEmpty ? null : _tokenCtrl.text.trim(),
      queryArg: _queryArgCtrl.text.trim().isEmpty
          ? 'query'
          : _queryArgCtrl.text.trim(),
      countArg:
          _countArgCtrl.text.trim().isEmpty ? null : _countArgCtrl.text.trim(),
      enabled: _enabled,
    );
  }

  Future<void> _check() async {
    final config = _build();
    if (config == null) return;
    setState(() {
      _busy = true;
      _checkOk = null;
      _checkMessage = null;
    });
    try {
      final client = McpHttpClient(
        SearchHttp(NetworkGateway()),
        config,
      );
      final tools = await client.listTools();
      final found = tools.contains(config.effectiveTool);
      _checkOk = found;
      _checkMessage = found
          ? 'Connected · ${tools.length} tools · "${config.effectiveTool}" found.'
          : 'Connected, but "${config.effectiveTool}" is not offered. '
              'Tools: ${tools.take(6).join(', ')}';
    } catch (error) {
      _checkOk = false;
      _checkMessage = '$error';
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _save() async {
    final config = _build();
    if (config == null) return;
    final source = ref.read(searchConfigSourceProvider);
    final servers = [...await source.readMcpServers()]
      ..removeWhere((s) => s.id == config.id)
      ..add(config);
    await source.saveMcpServers(servers);
    ref.invalidate(webSearchViewProvider);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null) return;
    final source = ref.read(searchConfigSourceProvider);
    final servers = [...await source.readMcpServers()]
      ..removeWhere((s) => s.id == existing.id);
    await source.saveMcpServers(servers);
    final settings = source.readSettings();
    if (settings.preferredProvider == existing.providerId) {
      await source.saveSettings(settings.copyWith(clearPreferred: true));
    }
    ref.invalidate(webSearchViewProvider);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return _SheetFrame(
      header: _SheetHeader(
        title: widget.existing == null ? 'Add MCP server' : 'MCP server',
        subtitle: 'Streamable HTTP servers only',
        leading: const SearchProviderLogo(providerId: 'mcp:new', size: 44),
      ),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final preset in McpSearchPreset.values)
              ChoiceChip(
                label: Text(preset.label.replaceAll(' MCP', '')),
                selected: preset == _preset,
                showCheckmark: false,
                selectedColor: colors.onSurface,
                labelStyle: theme.textTheme.labelLarge?.copyWith(
                  color: preset == _preset ? colors.surface : colors.onSurface,
                  fontWeight: FontWeight.w600,
                ),
                shape: const StadiumBorder(),
                side: BorderSide(
                  color: colors.outlineVariant.withValues(alpha: 0.4),
                ),
                onSelected: (_) => setState(() {
                  if (_nameCtrl.text.trim().isEmpty ||
                      _nameCtrl.text == _preset.label) {
                    _nameCtrl.text = preset.label;
                  }
                  _preset = preset;
                }),
              ),
          ],
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _nameCtrl,
          decoration: glassFieldDecoration(context, label: 'Name'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _urlCtrl,
          keyboardType: TextInputType.url,
          autocorrect: false,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 13.2),
          decoration: glassFieldDecoration(
            context,
            label: 'Server URL',
            hint: 'https://mcp.example.com/mcp',
            errorText: _error,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _toolCtrl,
          autocorrect: false,
          decoration: glassFieldDecoration(
            context,
            label: 'Search tool name',
            hint: _preset.defaultTool,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _tokenCtrl,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          decoration: glassFieldDecoration(
            context,
            label: 'Access token (optional)',
            hint:
                'Sent as ${_headerCtrl.text.isEmpty ? 'Authorization' : _headerCtrl.text}',
          ),
        ),
        if (_preset == McpSearchPreset.custom) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _queryArgCtrl,
                  decoration:
                      glassFieldDecoration(context, label: 'Query argument'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _countArgCtrl,
                  decoration: glassFieldDecoration(
                    context,
                    label: 'Count argument',
                    hint: 'optional',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _headerCtrl,
            decoration:
                glassFieldDecoration(context, label: 'Token header name'),
          ),
        ],
        const SizedBox(height: 12),
        _GlassToggleRow(
          title: 'Use for web search',
          subtitle: _enabled ? 'On' : 'Off',
          value: _enabled,
          onChanged: (v) => setState(() => _enabled = v),
        ),
        if (_checkMessage != null)
          _ResultBanner(ok: _checkOk ?? false, message: _checkMessage!),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: LiquidGlassPrimaryButton(
                label: _busy ? 'Checking…' : 'Check',
                icon: LucideIcons.plugZap,
                secondary: true,
                onPressed: _busy ? null : _check,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: LiquidGlassPrimaryButton(
                label: 'Save',
                onPressed: _busy ? null : _save,
              ),
            ),
          ],
        ),
        if (widget.existing != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _delete,
              style: TextButton.styleFrom(foregroundColor: colors.error),
              icon: const Icon(LucideIcons.trash2, size: 16),
              label: const Text('Remove server'),
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Chat picker
// ---------------------------------------------------------------------------

/// Lets the person choose the search the model uses. Returns true when they
/// confirmed a choice and web search should be turned on.
Future<bool> showWebSearchPickerSheet(BuildContext context) async {
  final result = await showGlassSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _PickerSheet(),
  );
  return result ?? false;
}

String _pickerReason(PlannedProvider planned) {
  final info = planned.provider.info;
  if (planned.id.startsWith('mcp:')) return 'MCP server';
  if (info.selfHosted) return 'Your server';
  if (info.keyRequired) return 'Your key · ${info.tier.label}';
  return 'Free · no key needed';
}

class _PickerSheet extends ConsumerStatefulWidget {
  const _PickerSheet();

  @override
  ConsumerState<_PickerSheet> createState() => _PickerSheetState();
}

class _PickerSheetState extends ConsumerState<_PickerSheet> {
  String? _selected;
  bool _initialised = false;

  static const _suggested = ['tavily', 'brave', 'exa', 'tinyfish', 'searxng'];

  Future<void> _confirm() async {
    final id = _selected;
    if (id == null) return;
    final source = ref.read(searchConfigSourceProvider);
    final settings = source.readSettings();
    await source.saveSettings(settings.copyWith(preferredProvider: id));
    ref.invalidate(webSearchViewProvider);
    if (!mounted) return;
    HapticFeedback.lightImpact();
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final async = ref.watch(webSearchViewProvider);
    final view = async.asData?.value;
    if (view != null && !_initialised) {
      _initialised = true;
      // Preselect the active search, or the first ready one, so a single
      // tap on "Use web search" is enough.
      final fallback = view.activeId ??
          (view.choosable.isEmpty ? null : view.choosable.first.id);
      _selected ??= fallback;
      if (_selected != null && !view.choosable.any((p) => p.id == _selected)) {
        _selected = fallback;
      }
    }

    final usable = view?.choosable ?? const <PlannedProvider>[];
    final notSetUp = [
      for (final id in _suggested)
        if (view != null &&
            !usable.any((p) => p.id == id) &&
            providerInfoFor(id) != null)
          providerInfoFor(id)!,
    ];
    final nothingChosen = view != null && view.activeId == null;

    return _SheetFrame(
      header: const _SheetHeader(
        title: 'Web search',
        subtitle: 'Choose the search the model uses in this chat.',
      ),
      children: [
        if (view == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
          )
        else if (view.plan.blockedReason != null) ...[
          AppBanner(
            kind: AppBannerKind.warning,
            title: 'Web search is off',
            message: view.plan.blockedReason!,
          ),
          const SizedBox(height: 12),
          LiquidGlassPrimaryButton(
            label: 'Open Privacy & Network',
            onPressed: () {
              final router = GoRouter.of(context);
              Navigator.of(context).pop(false);
              router.push('/settings/privacy-network');
            },
          ),
        ] else ...[
          if (nothingChosen)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppBanner(
                title: 'No web search is set up yet',
                message: usable.isEmpty
                    ? 'Set up a provider below to let the model search.'
                    : 'Pick one below. Free options work right away; add a '
                        'key for better results.',
              ),
            ),
          for (final planned in usable)
            LiquidGlassSheetTile(
              leading: SearchProviderLogo(providerId: planned.id, size: 42),
              title: planned.name,
              subtitle: planned.coolingDown
                  ? 'Paused · ${planned.cooldownReason ?? 'cooling down'}'
                  : _pickerReason(planned),
              selected: _selected == planned.id,
              onTap: () => setState(() => _selected = planned.id),
            ),
          if (notSetUp.isNotEmpty) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
              child: Text(
                'Set up another',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            for (final info in notSetUp)
              LiquidGlassSheetTile(
                leading: SearchProviderLogo(providerId: info.id, size: 42),
                title: info.name,
                subtitle: info.freeTierNote ?? info.blurb,
                badge: info.keyRequired ? 'Add key' : 'Add server',
                badgeTone: GlassIconTone.neutral,
                onTap: () async {
                  await showSearchProviderSheet(context, info);
                  ref.invalidate(webSearchViewProvider);
                  if (mounted) setState(() => _initialised = false);
                },
              ),
          ],
          const SizedBox(height: 10),
          LiquidGlassPrimaryButton(
            label: 'Use web search',
            icon: LucideIcons.globe,
            onPressed: _selected == null ? null : _confirm,
          ),
          const SizedBox(height: 8),
          LiquidGlassPrimaryButton(
            label: 'All connectors',
            secondary: true,
            onPressed: () {
              final router = GoRouter.of(context);
              Navigator.of(context).pop(false);
              router.push('/settings/tool-permissions');
            },
          ),
        ],
      ],
    );
  }
}
