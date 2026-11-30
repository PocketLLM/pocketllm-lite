/// Native search grounding offered by the model providers themselves
/// (OpenAI web search, Gemini Google Search grounding, Anthropic web search).
///
/// This is not a [WebSearchProvider]: instead of returning results, it
/// changes the completion request so the model searches on its own. The
/// harness only uses it when the person turned it on, the active model runs
/// on that vendor's own API with their key, and no dedicated search key is
/// set.
library;

enum GroundingVendor { openAi, gemini, anthropic, other }

class NativeGroundingPlan {
  const NativeGroundingPlan({
    required this.vendor,
    required this.supported,
    this.bodyPatch = const {},
    this.reason,
  });

  final GroundingVendor vendor;

  /// Whether [bodyPatch] can be merged into this request.
  final bool supported;

  /// Keys to merge into the request body.
  final Map<String, dynamic> bodyPatch;

  /// Plain-language reason when it is not supported.
  final String? reason;
}

class NativeGroundingPlanner {
  const NativeGroundingPlanner();

  static GroundingVendor vendorFor(String baseUrl) {
    final host = Uri.tryParse(baseUrl)?.host.toLowerCase() ?? '';
    if (host == 'api.openai.com') return GroundingVendor.openAi;
    if (host == 'generativelanguage.googleapis.com') {
      return GroundingVendor.gemini;
    }
    if (host == 'api.anthropic.com') return GroundingVendor.anthropic;
    return GroundingVendor.other;
  }

  /// Patch for an OpenAI-compatible `/chat/completions` request.
  ///
  /// * OpenAI: Chat Completions searches only with its search models (model
  ///   ids containing `search`, such as `gpt-5-search-api`), configured by
  ///   `web_search_options`. Other OpenAI models need the Responses API.
  /// * Gemini and Anthropic: their OpenAI-compatible endpoints do not
  ///   document a search tool, so nothing is sent; the native request shapes
  ///   are available from [geminiGoogleSearchTool] and
  ///   [anthropicWebSearchTool] for runtimes that call those APIs directly.
  NativeGroundingPlan planForChatCompletions({
    required String baseUrl,
    required String modelId,
    String? region,
    bool deep = false,
  }) {
    final vendor = vendorFor(baseUrl);
    switch (vendor) {
      case GroundingVendor.openAi:
        if (!modelId.toLowerCase().contains('search')) {
          return const NativeGroundingPlan(
            vendor: GroundingVendor.openAi,
            supported: false,
            reason: 'OpenAI searches in Chat Completions only with its search '
                'models (for example gpt-5-search-api).',
          );
        }
        return NativeGroundingPlan(
          vendor: vendor,
          supported: true,
          bodyPatch: {
            'web_search_options': {
              'search_context_size': deep ? 'high' : 'medium',
              if (region != null)
                'user_location': {
                  'type': 'approximate',
                  'approximate': {'country': region.toUpperCase()},
                },
            },
          },
        );
      case GroundingVendor.gemini:
        return const NativeGroundingPlan(
          vendor: GroundingVendor.gemini,
          supported: false,
          reason: "Gemini's OpenAI-compatible endpoint does not document "
              'Google Search grounding for chat.',
        );
      case GroundingVendor.anthropic:
        return const NativeGroundingPlan(
          vendor: GroundingVendor.anthropic,
          supported: false,
          reason: "Anthropic's web search tool needs the Messages API, not "
              'the OpenAI-compatible endpoint.',
        );
      case GroundingVendor.other:
        return const NativeGroundingPlan(
          vendor: GroundingVendor.other,
          supported: false,
          reason: 'This provider has no known built-in web search.',
        );
    }
  }

  /// OpenAI Responses API tool.
  static Map<String, dynamic> openAiResponsesWebSearchTool({
    String contextSize = 'medium',
    String? country,
  }) =>
      {
        'type': 'web_search',
        'search_context_size': contextSize,
        if (country != null)
          'user_location': {'type': 'approximate', 'country': country},
      };

  /// Gemini `generateContent` tool for current models.
  static Map<String, dynamic> geminiGoogleSearchTool() => {'google_search': {}};

  /// Anthropic Messages API server tool. Use either [allowedDomains] or
  /// [blockedDomains], not both.
  static Map<String, dynamic> anthropicWebSearchTool({
    int maxUses = 5,
    List<String>? allowedDomains,
    List<String>? blockedDomains,
    String? country,
  }) =>
      {
        'type': 'web_search_20250305',
        'name': 'web_search',
        'max_uses': maxUses,
        if (allowedDomains != null && allowedDomains.isNotEmpty)
          'allowed_domains': allowedDomains
        else if (blockedDomains != null && blockedDomains.isNotEmpty)
          'blocked_domains': blockedDomains,
        if (country != null)
          'user_location': {'type': 'approximate', 'country': country},
      };
}
