import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';

/// Picks up model downloads that Android kept running (or finished) while the
/// app was closed. Watched once from the app root.
final downloadResumeProvider = Provider<void>((ref) {
  unawaited(ref.read(modelDownloadServiceProvider).resumeWorkerDownloads());
});
