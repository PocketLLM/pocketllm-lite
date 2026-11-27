import 'package:flutter/material.dart';

import '../../core/widgets/pulso/pulso_icon.dart';
import '../icons/app_icon.dart';
import '../icons/app_icon_spec.dart';
import '../tokens/app_sizes.dart';

/// The standard icon button: at least 48 dp, always labelled for screen
/// readers, and its icon plays its motion when pressed.
class AppIconButton extends StatefulWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.filled = false,
    this.color,
    this.size = AppSizes.iconLg,
  });

  final AppIconSpec icon;

  /// Tooltip and screen reader label. Required on purpose.
  final String tooltip;
  final VoidCallback? onPressed;

  /// Tonal filled style.
  final bool filled;
  final Color? color;
  final double size;

  @override
  State<AppIconButton> createState() => _AppIconButtonState();
}

class _AppIconButtonState extends State<AppIconButton> {
  final _controller = PulsoIconController();

  @override
  Widget build(BuildContext context) {
    final onPressed = widget.onPressed;
    final child = AppIcon(
      widget.icon,
      size: widget.size,
      color: widget.color,
      pulsoController: _controller,
    );
    final callback = onPressed == null
        ? null
        : () {
            _controller.play();
            onPressed();
          };
    return widget.filled
        ? IconButton.filledTonal(
            onPressed: callback,
            tooltip: widget.tooltip,
            icon: child,
          )
        : IconButton(
            onPressed: callback,
            tooltip: widget.tooltip,
            icon: child,
          );
  }
}
