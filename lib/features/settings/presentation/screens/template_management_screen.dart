import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../design_system/components/glass_app_bar.dart';
import '../../../chat/presentation/widgets/templates_sheet.dart';

class TemplateManagementScreen extends ConsumerStatefulWidget {
  const TemplateManagementScreen({super.key});

  @override
  ConsumerState<TemplateManagementScreen> createState() =>
      _TemplateManagementScreenState();
}

class _TemplateManagementScreenState
    extends ConsumerState<TemplateManagementScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassDetachedAppBar(
        title: 'Message Templates',
        onBack: () {
          if (GoRouter.of(context).canPop()) {
            context.pop();
          } else {
            context.go('/settings');
          }
        },
      ),
      body: Padding(
        padding: EdgeInsets.only(
          top: LiquidGlassDetachedAppBar.bodyInset(context),
        ),
        child: TemplatesSheet(
          // In management mode, selection is not primary, but we can allow copying or editing.
          // The sheet handles editing/deleting. Selection returns content.
          onSelect: (content) {
            Clipboard.setData(ClipboardData(text: content));
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(
              const SnackBar(content: Text('Copied to clipboard')),
            );
          },
        ),
      ),
    );
  }
}
