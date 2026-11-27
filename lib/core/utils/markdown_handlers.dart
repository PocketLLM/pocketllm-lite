import '../../design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Centralized handlers for Markdown rendering to ensure security and privacy.
class MarkdownHandlers {
  /// Custom image builder that blocks network images to prevent IP leakage.
  ///
  /// This is a privacy measure for "Offline First" apps. Loading images from
  /// arbitrary URLs in LLM output allows remote servers to track user IPs.
  static Widget imageBuilder(Uri uri, String? title, String? alt) {
    final scheme = uri.scheme.toLowerCase();

    // Block network images
    if (scheme == 'http' || scheme == 'https') {
      return Builder(
        builder: (context) {
          final colors = Theme.of(context).colorScheme;
          return Tooltip(
            message: 'Network image blocked for privacy',
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(
                    AppIcons.brokenImage,
                    size: 16,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      alt ?? 'Image blocked',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    }

    // We don't expect local assets or file images from LLM output in this app context.
    // If we did (e.g. generated images saved to disk), we would handle 'file' scheme here
    // with strict path validation. For now, block everything else too.
    return const SizedBox.shrink();
  }
}
