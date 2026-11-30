/// Decides, before a reply is generated, what the turn actually needs.
///
/// Small on-device models call a tool whenever one is offered and think for
/// as long as they are allowed to. Instead of hoping the prompt holds them
/// back, the app only offers the tools a message asks for, skips document and
/// memory lookups for small talk, and lets the model reason only when the
/// request calls for it.
library;

class TurnIntent {
  const TurnIntent({
    required this.chitChat,
    required this.needsReasoning,
    required this.tools,
    required this.wantsDocuments,
    required this.wantsWeb,
    this.forcedTool,
  });

  /// Greetings, thanks and other small talk: no tools, no lookups, no
  /// thinking.
  final bool chitChat;

  /// Maths, code, analysis or a long request that benefits from reasoning.
  final bool needsReasoning;

  /// Tool ids the message points at.
  final Set<String> tools;

  /// The message refers to the user's own documents or files.
  final bool wantsDocuments;

  /// The message asks for something current or factual that a web search
  /// would help with.
  final bool wantsWeb;

  /// A tool the request unambiguously needs (an arithmetic expression, a
  /// timer, an alarm). Small models often answer these from memory and get
  /// them wrong, so the first step must call this tool.
  final String? forcedTool;
}

class TurnIntentClassifier {
  const TurnIntentClassifier();

  static final RegExp _chitChat = RegExp(
    r"^\s*(hi|hii+|hello+|hey+|yo|hola|namaste|good\s+(morning|afternoon|evening|night)|"
    r"how\s+are\s+you|how'?s\s+it\s+going|what'?s\s+up|sup|thanks?|thank\s+you|thx|ty|"
    r"ok(ay)?|cool|nice|great|awesome|got\s+it|sure|bye|goodbye|see\s+you|good\s+job|"
    r"lol|haha+|who\s+are\s+you|what'?s\s+your\s+name|what\s+can\s+you\s+do)"
    r"[\s!.?,:;)(*\-]*(there|buddy|friend|bro|man|pocket\s*llm|again|so\s+much|a\s+lot)?[\s!.?,:;)(*\-]*$",
    caseSensitive: false,
  );

  static final RegExp _reasoning = RegExp(
    r'\b(why|how\s+(does|do|would|can|to)|explain|prove|proof|solve|derive|'
    r'step[\s-]+by[\s-]+step|compare|comparison|analy[sz]e|analysis|debug|'
    r'refactor|algorithm|optimi[sz]e|plan|strategy|reason|equation|integral|'
    r'derivative|probability|puzzle|riddle|logic|trade-?offs?|pros\s+and\s+cons|'
    r'difference\s+between|write\s+(a|an|the)\s+(function|program|script|class|essay|report))\b',
    caseSensitive: false,
  );

  static final RegExp _code = RegExp(
      r'```|\b(def|class|function|import|SELECT|const|var|let)\b|[{};]\s*$',
      multiLine: true);

  static final Map<String, RegExp> _toolPatterns = {
    'calculator': RegExp(
      r'\d\s*[-+*/x×÷^%]\s*\d|\b(calculate|calculation|compute|sum of|square root|sqrt|percent(age)? of|how much is|what is \d)\b',
      caseSensitive: false,
    ),
    'system_info': RegExp(
      r'\b(my (phone|device)|device (info|spec)|ram|storage|cpu|processor|battery|android version|specs?)\b',
      caseSensitive: false,
    ),
    'device_telemetry': RegExp(
      r'\b(battery|temperature|thermal|ram|memory usage|storage|network|wi-?fi|signal)\b',
      caseSensitive: false,
    ),
    'notes': RegExp(r'\b(notes?|jot|write (this|it) down|save (this|that))\b',
        caseSensitive: false),
    'reminders': RegExp(r'\b(remind|reminder|notify me|alert me)\b',
        caseSensitive: false),
    'clipboard': RegExp(r'\b(copy|clipboard)\b', caseSensitive: false),
    'read_clipboard':
        RegExp(r'\b(clipboard|what i copied|paste)\b', caseSensitive: false),
    'draft_email': RegExp(r'\b(e-?mail|mail to)\b', caseSensitive: false),
    'open_url': RegExp(
        r'\b(open|visit|go to)\b.*\b(https?://|www\.|\.com|website|link|url)',
        caseSensitive: false),
    'list_calendar_events': RegExp(
      r'\b(calendar|schedule|agenda|meetings?|events?|appointments?|what.*(today|tomorrow|this week))\b',
      caseSensitive: false,
    ),
    'create_calendar_event': RegExp(
      r'\b(calendar|schedule|book|add (an? )?(event|meeting|appointment)|set up a meeting)\b',
      caseSensitive: false,
    ),
    'search_contacts': RegExp(
      r"\b(contacts?|phone number|number of|'s number|email address of|call\b)",
      caseSensitive: false,
    ),
    'draft_sms': RegExp(
        r'\b(sms|text message|text (him|her|them|mom|dad)|message (him|her|them))\b',
        caseSensitive: false),
    'send_sms': RegExp(r'\b(send (an? )?(sms|text))\b', caseSensitive: false),
    'read_sms': RegExp(
        r'\b(my (sms|texts|messages)|read (my )?(sms|texts|messages)|inbox)\b',
        caseSensitive: false),
    'set_timer': RegExp(r'\b(timer|countdown)\b', caseSensitive: false),
    'set_alarm': RegExp(r'\b(alarm|wake me)\b', caseSensitive: false),
    'search_maps': RegExp(
        r'\b(map|maps|directions|navigate|near me|nearby|route to|where is)\b',
        caseSensitive: false),
    'dial_number': RegExp(r'\b(call|dial|ring)\b', caseSensitive: false),
    'local_rag_search': RegExp(
      r'\b(my (documents?|files?|pdfs?|notes)|the (document|pdf|file)|knowledge base|in the (doc|pdf|file))\b',
      caseSensitive: false,
    ),
    'handoff_persona': RegExp(
        r'\b(delegate|hand ?off|ask the .* (persona|assistant))\b',
        caseSensitive: false),
    'wikipedia_search': RegExp(r'\b(wikipedia|wiki)\b', caseSensitive: false),
    'arxiv_search': RegExp(r'\b(arxiv|papers?|preprints?|research on)\b',
        caseSensitive: false),
    'fetch_url': RegExp(
        r'https?://\S+|\b(read|summari[sz]e|open) (this|that|the) (page|link|article|url)\b',
        caseSensitive: false),
  };

  static final RegExp _web = RegExp(
    r'\b(latest|news|today|tonight|this (week|month|year)|current(ly)?|right now|'
    r'recent(ly)?|update|price|cost|stock|weather|forecast|score|result|released?|'
    r'launch(ed)?|who (is|was|won)|when (is|was|did)|where (is|can)|search|look up|'
    r'google|find (out|info)|20[2-3]\d|version)\b',
    caseSensitive: false,
  );

  static final RegExp _affirmation = RegExp(
    r'^\s*(yes|yeah|yep|sure|ok(ay)?|go ahead|do it|please do|proceed|confirm(ed)?|sounds good)\b',
    caseSensitive: false,
  );

  static final RegExp _arithmetic = RegExp(
    r'\d[\d,.]*\s*([-+*/×÷^]|\bx\b|\btimes\b|\bdivided by\b|\bplus\b|\bminus\b)\s*\(?\d',
    caseSensitive: false,
  );
  static final RegExp _timerRequest = RegExp(
    r'\b(set|start)\b.*\btimer\b|\btimer for\b',
    caseSensitive: false,
  );
  static final RegExp _alarmRequest = RegExp(
    r'\b(set|create|add)\b.*\balarm\b|\bwake me (up )?at\b',
    caseSensitive: false,
  );

  static final RegExp _nonLatin = RegExp(r'[^\x00-\x7FÀ-ɏ]');

  /// Classifies [message]. When it is a short "yes, do it" reply,
  /// [previousUserMessage] supplies the request it confirms.
  TurnIntent classify(String message, {String? previousUserMessage}) {
    final text = message.trim();
    var source = text;
    if (_affirmation.hasMatch(text) &&
        text.split(RegExp(r'\s+')).length <= 6 &&
        previousUserMessage != null) {
      source = '$previousUserMessage\n$text';
    }

    // Scripts the patterns do not cover: do not hide anything.
    if (_nonLatin.allMatches(text).length > text.length / 3) {
      return TurnIntent(
        chitChat: false,
        needsReasoning: text.length > 160,
        tools: _toolPatterns.keys.toSet(),
        wantsDocuments: true,
        wantsWeb: true,
      );
    }

    final chitChat = source == text && _chitChat.hasMatch(text);
    if (chitChat) {
      return const TurnIntent(
        chitChat: true,
        needsReasoning: false,
        tools: {},
        wantsDocuments: false,
        wantsWeb: false,
      );
    }

    final tools = <String>{
      for (final entry in _toolPatterns.entries)
        if (entry.value.hasMatch(source)) entry.key,
    };
    final wantsWeb = _web.hasMatch(source) ||
        (source.contains('?') && source.split(RegExp(r'\s+')).length >= 4);
    String? forcedTool;
    if (_timerRequest.hasMatch(text)) {
      forcedTool = 'set_timer';
    } else if (_alarmRequest.hasMatch(text)) {
      forcedTool = 'set_alarm';
    } else if (_arithmetic.hasMatch(text) && text.length <= 160) {
      forcedTool = 'calculator';
    }
    if (forcedTool != null) tools.add(forcedTool);
    return TurnIntent(
      forcedTool: forcedTool,
      chitChat: false,
      needsReasoning: _reasoning.hasMatch(source) ||
          _code.hasMatch(source) ||
          source.length > 220,
      tools: tools,
      wantsDocuments: tools.contains('local_rag_search') ||
          source.split(RegExp(r'\s+')).length >= 3,
      wantsWeb: wantsWeb,
    );
  }
}
