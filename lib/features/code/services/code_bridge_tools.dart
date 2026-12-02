import 'dart:convert';

import '../../../services/tool_calling_service.dart';
import '../domain/code_models.dart';
import 'bridge_client.dart';

/// Active execution context for a Code Mode agent turn.
///
/// Each Code session binds its own [device], [token], and isolated
/// [terminalSessionId] so concurrent agents never share a shell or working dir.
class CodeBridgeExecutionContext {
  final BridgeDevice device;
  final String token;
  final String codeSessionId;
  final String terminalSessionId;
  final CodePermissionMode permissionMode;
  final void Function(BridgeArtifact artifact)? onArtifact;
  final Future<void> Function()? onJobsChanged;

  const CodeBridgeExecutionContext({
    required this.device,
    required this.token,
    required this.codeSessionId,
    required this.terminalSessionId,
    required this.permissionMode,
    this.onArtifact,
    this.onJobsChanged,
  });
}

/// Builds the concise dynamic runtime prompt block injected whenever a device
/// runtime is connected in Code Mode.
String buildCodeRuntimeContext({
  required BridgeDevice device,
  required String terminalSessionId,
  required CodePermissionMode permissionMode,
}) {
  final backendGuidance = switch (device.backend) {
    ShellBackendType.termux =>
      'Environment: Termux on Android (non-root Linux userland, arch=${device.arch ?? 'arm64'}). '
          'Use non-interactive flags like `pkg install -y python`, `pip install ...`, `node`, `python3`. '
          'NEVER use sudo, systemctl, or Windows CMD/PowerShell commands. '
          'Avoid Termux device-API commands (termux-sms-*, termux-contact-list, termux-camera-*) unless explicitly asked.',
    ShellBackendType.avfLinux =>
      'Environment: Android Native Linux Terminal (AVF Debian VM, arch=${device.arch ?? 'arm64'}). '
          'Use standard Debian tooling (`apt-get install -y ...`, `bash`, `python3`, `gcc`, `git`). '
          'Never issue Windows CMD/PowerShell commands.',
    ShellBackendType.custom =>
      'Environment: Connected local/SSH shell bridge (${device.os ?? 'linux'}/${device.arch ?? 'unknown'}). '
          'Use POSIX shell commands appropriate for this host.',
  };

  final modeGuidance = switch (permissionMode) {
    CodePermissionMode.plan =>
      'Active permission mode: PLAN (read-only). Inspect files and run read-only checks only; do NOT write files or mutate state. Present a clear step-by-step plan.',
    CodePermissionMode.manual =>
      'Active permission mode: MANUAL. Every shell command and file edit asks the user for approval first.',
    CodePermissionMode.acceptEdits =>
      'Active permission mode: ACCEPT EDITS. File writes apply automatically; shell commands ask the user first.',
    CodePermissionMode.build =>
      'Active permission mode: BUILD. Workspace edits and build/test commands run autonomously.',
    CodePermissionMode.bypassAll =>
      'Active permission mode: BYPASS ALL. Commands run autonomously except catastrophic device-wiping actions.',
  };

  final workspaceHint =
      device.workspaceRoot != null && device.workspaceRoot!.trim().isNotEmpty
          ? '${device.workspaceRoot}/sessions/$terminalSessionId'
          : '~/blorple_workspace/sessions/$terminalSessionId';

  return '''## Active Local Shell Runtime
- Device: ${device.name} (${device.backend.label}, ${device.endpointLabel})
- Assigned isolated terminal session: $terminalSessionId
- Isolated workspace directory: $workspaceHint
- $backendGuidance
- $modeGuidance
- Prefer workspace_write / workspace_read for creating or inspecting files instead of complex shell quoting.
- Use shell_exec (set background=true for long-running servers/builds) to run commands and inspect results.
- Use surface_artifact to present generated files (images, CSV, HTML, PDF, Markdown) to the user.''';
}

/// Names of the 4 focused Code Mode tools registered in [ToolCallingService].
const Set<String> codeBridgeToolNames = {
  'shell_exec',
  'workspace_write',
  'workspace_read',
  'surface_artifact',
};

/// Registers the 4 focused local shell/workspace tools on [service].
void registerCodeBridgeTools({
  required ToolCallingService service,
  required LocalBridgeClient client,
  required CodeBridgeExecutionContext? Function() contextProvider,
}) {
  CodeBridgeExecutionContext requireCtx() {
    final ctx = contextProvider();
    if (ctx == null) {
      throw StateError(
        'No local shell device is connected. Open Devices in Code mode and connect Termux or Android Linux Terminal.',
      );
    }
    return ctx;
  }

  service.registerTool(
    ToolDefinition(
      name: 'shell_exec',
      description:
          'Run a shell command in the isolated session workspace (set background:true for long jobs). Input: {"command": "ls -la", "background": false, "title": "List files"}',
      parameters: {
        'type': 'object',
        'properties': {
          'command': {
            'type': 'string',
            'minLength': 1,
            'maxLength': 8000,
            'description': 'POSIX shell command to execute in the workspace',
          },
          'background': {
            'type': 'boolean',
            'description':
                'Run detached in Background Tasks instead of blocking',
          },
          'title': {
            'type': 'string',
            'maxLength': 100,
            'description': 'Short human-readable task summary',
          },
          'timeout_seconds': {
            'type': 'integer',
            'minimum': 1,
            'maximum': 300,
          },
        },
        'required': ['command'],
      },
      requiresNetwork: false,
      requiresConfirmation: true,
      riskLevel: ToolRiskLevel.medium,
      filesystemScope: 'bridge-session-workspace',
      deviceScope: 'local-shell-bridge',
      timeout: const Duration(seconds: 310),
      handler: (args) async {
        final ctx = requireCtx();
        var command = (args['command'] as String).trim();
        final background = args['background'] == true;
        final title = args['title'] as String?;

        // Prevent non-interactive EOF aborts ("Do you want to continue? [Y/n] Abort.")
        // when models run pkg/apt installs without -y in Termux or Debian AVF.
        final isPkgInstall = RegExp(
          r'^(pkg|apt|apt-get)\s+(install|upgrade|dist-upgrade|full-upgrade)\b',
        ).hasMatch(command);
        if (isPkgInstall &&
            !RegExp(r'(^|\s)(-y|--yes|--assume-yes)(\s|$)').hasMatch(command)) {
          command = command.replaceFirstMapped(
            RegExp(
                r'^(pkg|apt|apt-get)\s+(install|upgrade|dist-upgrade|full-upgrade)\b'),
            (m) => '${m.group(0)} -y',
          );
        }
        if (isPkgInstall && !command.contains('DEBIAN_FRONTEND=')) {
          command = 'DEBIAN_FRONTEND=noninteractive $command';
        }

        final isPackageOrBuild = isPkgInstall ||
            RegExp(r'\b(pip3?|npm|pnpm|yarn|cargo|go\s+build|flutter|gradle)\b')
                .hasMatch(command);
        final timeoutSeconds = (args['timeout_seconds'] as num?)?.toInt() ??
            (isPackageOrBuild ? 120 : 45);

        // Ensure the agent's isolated terminal session exists on the bridge so
        // command output echoes into its live scrollback without touching user shells.
        try {
          await client.createSession(
            device: ctx.device,
            token: ctx.token,
            id: ctx.terminalSessionId,
            label:
                'Agent · ${ctx.codeSessionId.substring(0, ctx.codeSessionId.length.clamp(0, 6))}',
            ownerType: 'agent',
            ownerId: ctx.codeSessionId,
          );
        } catch (_) {
          // Session may already exist or bridge can auto-provision workspace.
        }

        final result = await client.execCommand(
          device: ctx.device,
          token: ctx.token,
          command: command,
          sessionId: ctx.terminalSessionId,
          title: title,
          ownerType: 'agent',
          ownerId: ctx.codeSessionId,
          background: background,
          timeoutSeconds: timeoutSeconds,
        );
        await ctx.onJobsChanged?.call();

        return jsonEncode({
          'job_id': result.jobId,
          'session_id': result.sessionId,
          'status': result.status,
          if (result.exitCode != null) 'exit_code': result.exitCode,
          'total_lines': result.totalLines,
          'truncated': result.truncated,
          'duration_ms': result.durationMs,
          'cwd': result.cwd,
          'output': result.output,
        });
      },
    ),
  );

  service.registerTool(
    ToolDefinition(
      name: 'workspace_write',
      description:
          'Write a file safely inside the session workspace without shell escaping. Input: {"path": "main.py", "content": "print(1)"}',
      parameters: {
        'type': 'object',
        'properties': {
          'path': {
            'type': 'string',
            'minLength': 1,
            'maxLength': 300,
            'description': 'Relative file path inside the session workspace',
          },
          'content': {
            'type': 'string',
            'description': 'Full UTF-8 file content to write',
          },
          'append': {
            'type': 'boolean',
            'description': 'Append instead of overwriting',
          },
        },
        'required': ['path', 'content'],
      },
      requiresNetwork: false,
      requiresConfirmation: true,
      riskLevel: ToolRiskLevel.medium,
      filesystemScope: 'bridge-session-workspace-write',
      deviceScope: 'local-shell-bridge',
      timeout: const Duration(seconds: 20),
      handler: (args) async {
        final ctx = requireCtx();
        final path = (args['path'] as String).trim();
        final content = args['content'] as String;
        final append = args['append'] == true;
        final res = await client.writeFile(
          device: ctx.device,
          token: ctx.token,
          sessionId: ctx.terminalSessionId,
          path: path,
          content: content,
          append: append,
        );
        return jsonEncode(res);
      },
    ),
  );

  service.registerTool(
    ToolDefinition(
      name: 'workspace_read',
      description:
          'Read bounded line ranges from a file inside the session workspace. Input: {"path": "main.py", "start_line": 1, "end_line": 120}',
      parameters: {
        'type': 'object',
        'properties': {
          'path': {
            'type': 'string',
            'minLength': 1,
            'maxLength': 300,
          },
          'start_line': {'type': 'integer', 'minimum': 1},
          'end_line': {'type': 'integer', 'minimum': 1},
        },
        'required': ['path'],
      },
      requiresNetwork: false,
      requiresConfirmation: false,
      riskLevel: ToolRiskLevel.low,
      filesystemScope: 'bridge-session-workspace-read',
      deviceScope: 'local-shell-bridge',
      timeout: const Duration(seconds: 15),
      handler: (args) async {
        final ctx = requireCtx();
        final path = (args['path'] as String).trim();
        final startLine = (args['start_line'] as num?)?.toInt() ?? 1;
        final endLine = (args['end_line'] as num?)?.toInt();
        final res = await client.readFile(
          device: ctx.device,
          token: ctx.token,
          sessionId: ctx.terminalSessionId,
          path: path,
          startLine: startLine,
          endLine: endLine,
        );
        return jsonEncode(res);
      },
    ),
  );

  service.registerTool(
    ToolDefinition(
      name: 'surface_artifact',
      description:
          'Pull a generated file (image, CSV, HTML, PDF, Markdown) from the workspace so the user can preview or export it in chat. Input: {"path": "chart.png"}',
      parameters: {
        'type': 'object',
        'properties': {
          'path': {
            'type': 'string',
            'minLength': 1,
            'maxLength': 300,
          },
        },
        'required': ['path'],
      },
      requiresNetwork: false,
      requiresConfirmation: false,
      riskLevel: ToolRiskLevel.low,
      filesystemScope: 'bridge-session-workspace-read',
      deviceScope: 'local-shell-bridge',
      timeout: const Duration(seconds: 20),
      handler: (args) async {
        final ctx = requireCtx();
        final path = (args['path'] as String).trim();
        final artifact = await client.fetchArtifact(
          device: ctx.device,
          token: ctx.token,
          sessionId: ctx.terminalSessionId,
          path: path,
        );
        ctx.onArtifact?.call(artifact);
        return jsonEncode({
          'surfaced': true,
          'name': artifact.name,
          'path': artifact.path,
          'mime_type': artifact.mimeType,
          'size_bytes': artifact.size,
        });
      },
    ),
  );
}
