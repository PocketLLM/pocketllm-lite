import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'glass.dart';
import 'glass_app_bar.dart';

/// The standard frame of a screen: the shared adaptive Liquid Glass detached
/// app bar with a back button, and a safe-area body that scrolls beneath it.
/// New screens should start from this so the header, back behaviour and spacing
/// stay consistent everywhere.
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    this.title = '',
    required this.body,
    this.subtitle,
    this.titleWidget,
    this.leading,
    this.actions = const [],
    this.floatingActionButton,
    this.showBack = true,
    this.onBack,
    this.centerTitle = true,
    this.expandTitle = false,
    this.groupActions,
    this.density = GlassDensity.thin,
    this.bottom,
    this.backgroundColor,
    this.resizeToAvoidBottomInset = true,
  });

  final String title;
  final String? subtitle;
  final Widget? titleWidget;
  final Widget? leading;
  final Widget body;
  final List<Widget> actions;
  final Widget? floatingActionButton;
  final bool showBack;
  final VoidCallback? onBack;
  final bool centerTitle;
  final bool expandTitle;
  final bool? groupActions;
  final GlassDensity density;
  final PreferredSizeWidget? bottom;
  final Color? backgroundColor;
  final bool resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) {
    final topInset =
        LiquidGlassDetachedAppBar.bodyInset(context, bottom: bottom);
    return Scaffold(
      backgroundColor: backgroundColor,
      extendBodyBehindAppBar: true,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      appBar: LiquidGlassDetachedAppBar(
        title: title,
        subtitle: subtitle,
        titleWidget: titleWidget,
        leading: leading,
        actions: actions,
        centerTitle: centerTitle,
        expandTitle: expandTitle,
        groupActions: groupActions,
        density: density,
        bottom: bottom,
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
        showBack: showBack,
      ),
      floatingActionButton: floatingActionButton,
      body: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(top: topInset),
          child: body,
        ),
      ),
    );
  }
}
