import 'untrusted_context.dart';

class PromptLayer {
  final String name;
  final String content;

  const PromptLayer({required this.name, required this.content});
}

/// Split prompt output designed for KV / radix prefix caching (MLC-style):
///
/// - [stableSystemPrompt] contains only byte-stable leading layers
///   (policy, model instructions, persona, sorted skill index, sorted active
///   skills, sorted tool instructions) so llama.cpp / MLC / LiteRT-LM prompt
///   caches hit across turns.
/// - [ephemeralTurnContext] holds per-turn changing context (retrieved
///   memories, document excerpts, runtime clock/telemetry) to attach to the
///   latest user message instead of mutating the system prompt.
class PromptComposition {
  final String stableSystemPrompt;
  final String? ephemeralTurnContext;

  const PromptComposition({
    required this.stableSystemPrompt,
    this.ephemeralTurnContext,
  });
}

class PromptComposer {
  const PromptComposer();

  /// Composes a single combined prompt (legacy callers & tests).
  String compose({
    String? basePolicy,
    String? modelInstructions,
    String? persona,
    Iterable<String> skillIndex = const [],
    Iterable<String> skills = const [],
    String? toolInstructions,
    String? memoryContext,
    String? documentContext,
  }) {
    final sortedIndex = skillIndex.where(_present).map((s) => s.trim()).toList()
      ..sort();
    final sortedSkills = skills.where(_present).map((s) => s.trim()).toList()
      ..sort();

    final layers = <PromptLayer>[
      if (_present(basePolicy))
        PromptLayer(name: 'Base assistant policy', content: basePolicy!.trim()),
      if (_present(modelInstructions))
        PromptLayer(
          name: 'Model instructions',
          content: modelInstructions!.trim(),
        ),
      if (_present(persona))
        PromptLayer(name: 'Persona', content: persona!.trim()),
      if (sortedIndex.isNotEmpty)
        PromptLayer(
          name: 'Available skills',
          content:
              'Call load_skill(skill_id) when a task matches a skill below:\n'
              '${sortedIndex.join('\n')}',
        ),
      for (final skill in sortedSkills)
        PromptLayer(name: 'Active skill', content: skill),
      if (_present(toolInstructions))
        PromptLayer(name: 'Tool schemas', content: toolInstructions!.trim()),
      if (_present(memoryContext))
        PromptLayer(
          name: 'Relevant memory',
          content:
              frameUntrusted('notes saved from past chats', memoryContext!),
        ),
      if (_present(documentContext))
        PromptLayer(
          name: 'Retrieved documents',
          content: frameUntrusted(
            "excerpts from the user's documents",
            documentContext!,
          ),
        ),
    ];

    return layers
        .map((layer) => '## ${layer.name}\n${layer.content}')
        .join('\n\n');
  }

  /// Composes a prefix-stable system prompt plus an ephemeral per-turn context
  /// block so changing RAG excerpts, memories, or timestamps never invalidate
  /// the KV prefix cache.
  PromptComposition composePrefixStable({
    String? basePolicy,
    String? modelInstructions,
    String? persona,
    Iterable<String> skillIndex = const [],
    Iterable<String> skills = const [],
    String? toolInstructions,
    String? memoryContext,
    String? documentContext,
    String? runtimeContext,
  }) {
    final stable = compose(
      basePolicy: basePolicy,
      modelInstructions: modelInstructions,
      persona: persona,
      skillIndex: skillIndex,
      skills: skills,
      toolInstructions: toolInstructions,
    );

    final ephemeralParts = <String>[
      if (_present(runtimeContext)) runtimeContext!.trim(),
      if (_present(memoryContext))
        '## Relevant memory\n'
            '${frameUntrusted('notes saved from past chats', memoryContext!)}',
      if (_present(documentContext))
        '## Retrieved documents\n'
            '${frameUntrusted("excerpts from the user's documents", documentContext!)}',
    ];

    return PromptComposition(
      stableSystemPrompt: stable,
      ephemeralTurnContext:
          ephemeralParts.isEmpty ? null : ephemeralParts.join('\n\n'),
    );
  }

  bool _present(String? value) => value != null && value.trim().isNotEmpty;
}
