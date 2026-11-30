import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/m3_app_bar.dart';

/// The standard frame of a screen: the shared app bar with a back button, and
/// a safe-area body. New screens should start from this so the header, back
/// behaviour and spacing stay the same everywhere.
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.title,
    required this.body,
    this.subtitle,
    this.actions,
    this.floatingActionButton,
    this.showBack = true,
    this.onBack,
    this.resizeToAvoidBottomInset = true,
  });

  final String title;
  final String? subtitle;
  final Widget body;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final bool showBack;
  final VoidCallback? onBack;
  final bool resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      appBar: M3AppBar(
        title: title,
        subtitle: subtitle,
        actions: actions,
        onBack: showBack
            ? (onBack ??
                () {
                  final router = GoRouter.maybeOf(context);
                  if (router != null && router.canPop()) {
                    router.pop();
                  } else {
                    Navigator.maybePop(context);
                  }
                })
            : null,
        automaticallyImplyLeading: showBack,
      ),
      floatingActionButton: floatingActionButton,
      body: SafeArea(child: body),
    );
  }
}
