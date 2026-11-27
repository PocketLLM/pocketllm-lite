import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/providers.dart';

/// How the chat shows a model's reasoning and tool use.
enum TraceStyle {
  /// Simple for everyday chat and web search; detailed when agent tools are
  /// on or a reply used tools other than web search.
  auto,

  /// Always the calm view: a moving headline, then "Show thinking".
  simple,

  /// Always the activity rail: every thought and tool call as a row.
  detailed,
}

class TraceStyleNotifier extends Notifier<TraceStyle> {
  @override
  TraceStyle build() {
    final raw = ref
        .read(storageServiceProvider)
        .getSetting(AppConstants.traceStyleKey, defaultValue: 'auto');
    return TraceStyle.values.firstWhere(
      (style) => style.name == raw,
      orElse: () => TraceStyle.auto,
    );
  }

  Future<void> set(TraceStyle style) async {
    state = style;
    await ref
        .read(storageServiceProvider)
        .saveSetting(AppConstants.traceStyleKey, style.name);
  }
}

final traceStyleProvider =
    NotifierProvider<TraceStyleNotifier, TraceStyle>(TraceStyleNotifier.new);
