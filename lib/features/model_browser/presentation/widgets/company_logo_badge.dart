import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:simple_icons/simple_icons.dart';

/// Renders official company brand logos using the `simple_icons` brand library
/// (plus exact vector marks for Microsoft and OpenAI) inside a clean,
/// light/dark-adaptive studio tile.
class CompanyLogoBadge extends StatelessWidget {
  const CompanyLogoBadge({
    super.key,
    required this.modelName,
    this.modelId = '',
    this.source = '',
    this.size = 52,
  });

  final String modelName;
  final String modelId;
  final String source;
  final double size;

  static _BrandSpec _resolve(String name, String id, String source) {
    // The engine name "llama.cpp" says nothing about who made the model.
    final hay = '$name $id $source'.toLowerCase().replaceAll('llama.cpp', '');

    // SmolLM / SmolVLM come from Hugging Face; check them before Meta.
    if (hay.contains('smol')) {
      return const _BrandSpec(
        company: 'Hugging Face',
        icon: SimpleIcons.huggingface,
        color: Color(0xFFFFB000),
      );
    }

    if (hay.contains('qwen') ||
        hay.contains('alibaba') ||
        hay.contains('tongyi')) {
      return const _BrandSpec(
        company: 'Qwen · Alibaba',
        icon: SimpleIcons.qwen,
        color: Color(0xFF615CED),
      );
    }
    if (hay.contains('gemma') ||
        hay.contains('gemini') ||
        hay.contains('google')) {
      return const _BrandSpec(
        company: 'Google',
        icon: SimpleIcons.googlegemini,
        color: Color(0xFF4285F4),
      );
    }
    if (hay.contains('llama') || hay.contains('meta')) {
      return const _BrandSpec(
        company: 'Meta',
        icon: SimpleIcons.meta,
        color: Color(0xFF0081FB),
      );
    }
    if (hay.contains('phi') ||
        hay.contains('microsoft') ||
        hay.contains('orca')) {
      return const _BrandSpec(
        company: 'Microsoft',
        svg: _microsoftOfficialSvg,
        color: Color(0xFF00A4EF),
      );
    }
    if (hay.contains('deepseek')) {
      return const _BrandSpec(
        company: 'DeepSeek',
        icon: SimpleIcons.deepseek,
        color: Color(0xFF4D6BFE),
      );
    }
    if (hay.contains('mistral') ||
        hay.contains('mixtral') ||
        hay.contains('ministral')) {
      return const _BrandSpec(
        company: 'Mistral AI',
        icon: SimpleIcons.mistralai,
        color: Color(0xFFFA520F),
      );
    }
    if (hay.contains('whisper') ||
        hay.contains('openai') ||
        hay.contains('gpt')) {
      return const _BrandSpec(
        company: 'OpenAI',
        svg: _openAiOfficialSvg,
        color: Color(0xFF10A37F),
      );
    }
    if (hay.contains('claude') || hay.contains('anthropic')) {
      return const _BrandSpec(
        company: 'Anthropic',
        icon: SimpleIcons.anthropic,
        color: Color(0xFFD97757),
      );
    }
    if (hay.contains('nvidia') || hay.contains('nemotron')) {
      return const _BrandSpec(
        company: 'NVIDIA',
        icon: SimpleIcons.nvidia,
        color: Color(0xFF76B900),
      );
    }
    if (hay.contains('ollama')) {
      return const _BrandSpec(
        company: 'Ollama',
        icon: SimpleIcons.ollama,
        color: Color(0xFF64748B),
        adaptMonochrome: true,
      );
    }
    if (hay.contains('smol') ||
        hay.contains('hugging') ||
        hay.contains('bartowski') ||
        hay.contains('unsloth') ||
        hay.contains('gguf')) {
      return const _BrandSpec(
        company: 'Hugging Face',
        icon: SimpleIcons.huggingface,
        color: Color(0xFFFFB000),
      );
    }
    return const _BrandSpec(
      company: 'On-Device AI',
      icon: LucideIcons.cpu,
      color: Color(0xFF6750A4),
    );
  }

  static String companyName(String name, String id, String source) =>
      _resolve(name, id, source).company;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = Theme.of(context).colorScheme;
    final spec = _resolve(modelName, modelId, source);
    final radius = size * 0.30;
    final iconColor = spec.adaptMonochrome ? colors.onSurface : spec.color;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: spec.color.withValues(alpha: isDark ? 0.18 : 0.11),
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: spec.svg != null
          ? SvgPicture.string(
              spec.svg!,
              width: size * 0.54,
              height: size * 0.54,
            )
          : Icon(
              spec.icon,
              size: size * 0.52,
              color: iconColor,
            ),
    );
  }
}

class _BrandSpec {
  const _BrandSpec({
    required this.company,
    required this.color,
    this.icon,
    this.svg,
    this.adaptMonochrome = false,
  });

  final String company;
  final Color color;
  final IconData? icon;
  final String? svg;
  final bool adaptMonochrome;
}

const String _microsoftOfficialSvg = '''
<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
  <rect x="1" y="1" width="10.4" height="10.4" fill="#F25022"/>
  <rect x="12.6" y="1" width="10.4" height="10.4" fill="#7FBA00"/>
  <rect x="1" y="12.6" width="10.4" height="10.4" fill="#00A4EF"/>
  <rect x="12.6" y="12.6" width="10.4" height="10.4" fill="#FFB900"/>
</svg>
''';

const String _openAiOfficialSvg = '''
<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg" fill="#10A37F">
  <path d="M22.282 9.821a5.985 5.985 0 0 0-.516-4.91 6.046 6.046 0 0 0-6.51-2.9A6.065 6.065 0 0 0 4.981 4.18a5.985 5.985 0 0 0-3.998 2.9 6.046 6.046 0 0 0 .743 7.097 5.98 5.98 0 0 0 .51 4.911 6.051 6.051 0 0 0 6.515 2.9A5.985 5.985 0 0 0 13.26 24a6.056 6.056 0 0 0 5.772-4.206 5.99 5.99 0 0 0 3.997-2.9 6.056 6.056 0 0 0-.747-7.073zM13.26 22.43a4.476 4.476 0 0 1-2.876-1.04l.141-.081 4.779-2.758a.795.795 0 0 0 .392-.681v-6.737l2.02 1.168a.071.071 0 0 1 .038.052v5.583a4.504 4.504 0 0 1-4.494 4.494zM3.6 18.304a4.47 4.47 0 0 1-.535-3.014l.142.085 4.783 2.759a.771.771 0 0 0 .78 0l5.843-3.369v2.332a.08.08 0 0 1-.033.062L9.74 19.95a4.5 4.5 0 0 1-6.14-1.646zM2.34 7.896a4.485 4.485 0 0 1 2.366-1.973V11.6a.766.766 0 0 0 .388.676l5.815 3.355-2.02 1.168a.076.076 0 0 1-.071 0l-4.83-2.786A4.504 4.504 0 0 1 2.34 7.872zm16.597 3.855l-5.833-3.387L15.119 7.2a.076.076 0 0 1 .071 0l4.83 2.791a4.494 4.494 0 0 1-.676 8.105v-5.678a.79.79 0 0 0-.407-.667zm2.01-3.023l-.141-.085-4.774-2.782a.776.776 0 0 0-.785 0L9.409 9.23V6.897a.066.066 0 0 1 .028-.061l4.83-2.787a4.5 4.5 0 0 1 6.68 4.66zm-12.64 4.135l-2.02-1.164a.08.08 0 0 1-.038-.057V6.075a4.5 4.5 0 0 1 7.375-3.453l-.142.08L8.704 5.46a.795.795 0 0 0-.393.681zm1.097-2.365l2.602-1.5 2.607 1.5v2.999l-2.597 1.5-2.607-1.5z"/>
</svg>
''';
