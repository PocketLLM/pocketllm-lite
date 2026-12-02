import '../domain/code_models.dart';

enum CommandRiskClass {
  readOnly,
  workspaceMutating,
  sensitiveTermuxApi,
  catastrophicDestructive,
}

enum PermissionDecision {
  autoAllow,
  requireApproval,
  blockInPlanMode,
}

class CommandSafetyAssessment {
  final CommandRiskClass riskClass;
  final PermissionDecision decision;
  final String reason;

  const CommandSafetyAssessment({
    required this.riskClass,
    required this.decision,
    required this.reason,
  });
}

/// Evaluates shell commands and file operations against the 5 Code Mode
/// permission policies and hard catastrophic-destruction guardrails.
class CommandSafetyGuard {
  const CommandSafetyGuard();

  static final List<RegExp> _catastrophicPatterns = [
    // Root / home / Android sdcard recursive wipe
    RegExp(
        r'\brm\s+(-[a-zA-Z]*[rf][a-zA-Z]*\s+)+(/(\s|$|\*)|~(/|\s|$)|\$HOME|\$PREFIX|/data|/sdcard|/storage)',
        caseSensitive: false),
    RegExp(r'\brm\s+-[a-zA-Z]*r[a-zA-Z]*\s+-[a-zA-Z]*f\s+(/|~|\*)'),
    // Raw disk/partition writes & formatters
    RegExp(r'\b(mkfs(\.[a-z0-9]+)?|fdisk|parted|wipefs|shred)\b',
        caseSensitive: false),
    RegExp(r'\bdd\b.*\bof=/dev/', caseSensitive: false),
    // Fork bomb
    RegExp(r':\(\)\s*\{\s*:\s*\|\s*:\s*&\s*\}\s*;\s*:'),
    // Mass permission/ownership break on root or system
    RegExp(
        r'\b(chmod|chown)\s+(-R|--recursive)\s+\S+\s+(/(\s|$)|/data|/system|/sdcard)',
        caseSensitive: false),
    // Reboot / shutdown / factory reset
    RegExp(r'\b(reboot|shutdown|poweroff|halt|fastboot\s+erase)\b',
        caseSensitive: false),
    // Piping remote script straight to shell
    RegExp(r'\b(curl|wget)\b[^|]*\|\s*(sh|bash|zsh|python3?)\b',
        caseSensitive: false),
  ];

  static final List<RegExp> _sensitiveTermuxApiPatterns = [
    RegExp(
      r'\btermux-(sms-list|sms-send|contact-list|call-log|camera-photo|'
      r'microphone-record|clipboard-get|clipboard-set|location|telephony-|'
      r'fingerprint|keystore)\b',
      caseSensitive: false,
    ),
  ];

  static final List<RegExp> _readOnlyPrefixes = [
    RegExp(
      r'^\s*(ls|ll|pwd|whoami|id|uname|cat|head|tail|wc|grep|rg|find|stat|file|'
      r'du|df|free|ps|env|printenv|which|echo|date|git\s+(status|log|diff|branch|show)|'
      r'python3?\s+--version|node\s+-v|go\s+version|rustc\s+--version)\b',
      caseSensitive: false,
    ),
  ];

  static final RegExp _shellWriteOps = RegExp(r'(>>?|<<|\|\s*tee\b|;|&&|\|\|)');

  CommandRiskClass classifyCommand(String command) {
    final trimmed = command.trim();
    for (final p in _catastrophicPatterns) {
      if (p.hasMatch(trimmed)) {
        return CommandRiskClass.catastrophicDestructive;
      }
    }
    for (final p in _sensitiveTermuxApiPatterns) {
      if (p.hasMatch(trimmed)) {
        return CommandRiskClass.sensitiveTermuxApi;
      }
    }
    if (!_shellWriteOps.hasMatch(trimmed)) {
      for (final p in _readOnlyPrefixes) {
        if (p.hasMatch(trimmed)) {
          return CommandRiskClass.readOnly;
        }
      }
    }
    return CommandRiskClass.workspaceMutating;
  }

  CommandSafetyAssessment evaluateTool({
    required String toolName,
    required Map<String, dynamic> arguments,
    required CodePermissionMode mode,
  }) {
    if (toolName == 'workspace_read' || toolName == 'surface_artifact') {
      return const CommandSafetyAssessment(
        riskClass: CommandRiskClass.readOnly,
        decision: PermissionDecision.autoAllow,
        reason: 'Read-only workspace inspection.',
      );
    }

    if (toolName == 'workspace_write') {
      return switch (mode) {
        CodePermissionMode.plan => const CommandSafetyAssessment(
            riskClass: CommandRiskClass.workspaceMutating,
            decision: PermissionDecision.blockInPlanMode,
            reason:
                'Plan mode is read-only. Switch to Accept edits, Build, or Manual to write files.',
          ),
        CodePermissionMode.manual => const CommandSafetyAssessment(
            riskClass: CommandRiskClass.workspaceMutating,
            decision: PermissionDecision.requireApproval,
            reason: 'Manual mode requires approval before writing files.',
          ),
        CodePermissionMode.acceptEdits ||
        CodePermissionMode.build ||
        CodePermissionMode.bypassAll =>
          const CommandSafetyAssessment(
            riskClass: CommandRiskClass.workspaceMutating,
            decision: PermissionDecision.autoAllow,
            reason: 'Workspace file write allowed by current mode.',
          ),
      };
    }

    if (toolName == 'shell_exec') {
      final cmd = (arguments['command'] as String? ?? '').trim();
      final risk = classifyCommand(cmd);

      // Even in Bypass all, catastrophic device/data destruction is ALWAYS held.
      if (risk == CommandRiskClass.catastrophicDestructive) {
        return const CommandSafetyAssessment(
          riskClass: CommandRiskClass.catastrophicDestructive,
          decision: PermissionDecision.requireApproval,
          reason:
              'Potentially destructive command held for explicit confirmation even in Bypass all mode.',
        );
      }

      if (mode == CodePermissionMode.plan) {
        if (risk == CommandRiskClass.readOnly) {
          return const CommandSafetyAssessment(
            riskClass: CommandRiskClass.readOnly,
            decision: PermissionDecision.autoAllow,
            reason: 'Read-only inspection allowed in Plan mode.',
          );
        }
        return CommandSafetyAssessment(
          riskClass: risk,
          decision: PermissionDecision.blockInPlanMode,
          reason:
              'Plan mode only permits read-only commands. Switch to Manual, Build, or Bypass all to execute changes.',
        );
      }

      if (risk == CommandRiskClass.sensitiveTermuxApi) {
        if (mode == CodePermissionMode.bypassAll) {
          return const CommandSafetyAssessment(
            riskClass: CommandRiskClass.sensitiveTermuxApi,
            decision: PermissionDecision.requireApproval,
            reason:
                'Device-level Termux API access (SMS/contacts/camera/clipboard/location) requires explicit confirmation.',
          );
        }
        return const CommandSafetyAssessment(
          riskClass: CommandRiskClass.sensitiveTermuxApi,
          decision: PermissionDecision.requireApproval,
          reason:
              'Sensitive Termux device API blocked by default until explicitly approved.',
        );
      }

      return switch (mode) {
        CodePermissionMode.manual => const CommandSafetyAssessment(
            riskClass: CommandRiskClass.workspaceMutating,
            decision: PermissionDecision.requireApproval,
            reason:
                'Manual mode requires approval before running shell commands.',
          ),
        CodePermissionMode.acceptEdits => const CommandSafetyAssessment(
            riskClass: CommandRiskClass.workspaceMutating,
            decision: PermissionDecision.requireApproval,
            reason:
                'Accept edits mode still asks before running shell commands.',
          ),
        CodePermissionMode.build => const CommandSafetyAssessment(
            riskClass: CommandRiskClass.workspaceMutating,
            decision: PermissionDecision.autoAllow,
            reason: 'Build mode auto-runs non-destructive workspace commands.',
          ),
        CodePermissionMode.bypassAll => const CommandSafetyAssessment(
            riskClass: CommandRiskClass.workspaceMutating,
            decision: PermissionDecision.autoAllow,
            reason: 'Bypass all mode auto-runs non-catastrophic commands.',
          ),
        CodePermissionMode.plan => const CommandSafetyAssessment(
            riskClass: CommandRiskClass.readOnly,
            decision: PermissionDecision.autoAllow,
            reason: 'Read-only command.',
          ),
      };
    }

    return const CommandSafetyAssessment(
      riskClass: CommandRiskClass.workspaceMutating,
      decision: PermissionDecision.requireApproval,
      reason: 'Tool confirmation required.',
    );
  }
}
