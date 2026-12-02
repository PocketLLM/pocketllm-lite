import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocketllm_lite/services/mcp_client_service.dart';
import 'package:pocketllm_lite/services/skill_markdown_parser.dart';
import 'package:pocketllm_lite/services/tool_calling_service.dart';

void main() {
  group('SkillMarkdownParser', () {
    test('parses YAML frontmatter including multiline description and body',
        () {
      const md = '''---
name: Code Reviewer
title: "Senior Code Reviewer"
description: >
  Reviews pull requests for security
  and readability issues.
---

# Instructions
Always check input validation first.
''';
      final result = SkillMarkdownParser.parseMarkdown(md);
      expect(result.isOk, isTrue);
      expect(result.skills, hasLength(1));
      final skill = result.skills.single;
      expect(skill.id, 'code-reviewer');
      expect(skill.title, 'Senior Code Reviewer');
      expect(
        skill.description,
        'Reviews pull requests for security and readability issues.',
      );
      expect(skill.body, contains('Always check input validation first.'));
      expect(skill.isEnabled, isFalse);

      // Round-trip encode -> parse.
      final encoded = SkillMarkdownParser.encode(skill);
      final roundTrip = SkillMarkdownParser.parseMarkdown(encoded);
      expect(roundTrip.isOk, isTrue);
      expect(roundTrip.skills.single.id, skill.id);
      expect(roundTrip.skills.single.body, skill.body);
    });

    test('parses a ZIP skill folder archive with multiple SKILL.md entries',
        () {
      final archive = Archive();
      final s1 = utf8.encode(
        '---\nname: sql-helper\ndescription: Helps write SQL\n---\nUse CTEs.',
      );
      final s2 = utf8.encode(
        '---\nname: regex-helper\ndescription: Explains regex\n---\nBreak down groups.',
      );
      archive.addFile(ArchiveFile('sql-helper/SKILL.md', s1.length, s1));
      archive.addFile(ArchiveFile('regex-helper/SKILL.md', s2.length, s2));
      final zipBytes = Uint8List.fromList(ZipEncoder().encode(archive));

      final result = SkillMarkdownParser.parseZipArchive(
        zipBytes,
        existingIds: {'sql-helper'},
      );
      expect(result.isOk, isTrue);
      expect(result.skills, hasLength(2));
      // Deduplicates existing id cleanly.
      expect(result.skills.map((s) => s.id), contains('sql-helper-2'));
      expect(result.skills.map((s) => s.id), contains('regex-helper'));
    });
  });

  group('load_skill native tool', () {
    test('loads instructions on demand via injected handler', () async {
      final toolService = ToolCallingService(
        skillLoaderHandler: (id) async => jsonEncode({
          'loaded': true,
          'skill_id': id,
          'instructions': 'Follow TDD strictly.',
        }),
      );

      final res = await toolService.execute(
        const ParsedToolCall(
          id: 'call_1',
          name: 'load_skill',
          arguments: {'skill_id': 'tdd'},
        ),
        allowedTools: {'load_skill'},
      );
      expect(res.success, isTrue);
      expect(res.output, contains('Follow TDD strictly.'));
    });
  });

  group('McpToolClient (Streamable HTTP + SSE)', () {
    test(
        'discovers and executes tools over Streamable HTTP (JSON & SSE replies)',
        () async {
      final client = MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final method = body['method'] as String;
        final id = body['id'];

        if (method == 'initialize') {
          return http.Response(
            jsonEncode({
              'jsonrpc': '2.0',
              'id': id,
              'result': {'protocolVersion': '2025-06-18', 'capabilities': {}},
            }),
            200,
            headers: {
              'content-type': 'application/json',
              'mcp-session-id': 'sess-abc',
            },
          );
        }
        if (method == 'notifications/initialized') {
          return http.Response('', 202);
        }
        if (method == 'tools/list') {
          expect(request.headers['Mcp-Session-Id'], 'sess-abc');
          return http.Response(
            'event: message\ndata: ${jsonEncode({
                  'jsonrpc': '2.0',
                  'id': id,
                  'result': {
                    'tools': [
                      {
                        'name': 'get_weather',
                        'description': 'Get local weather',
                        'inputSchema': {
                          'type': 'object',
                          'properties': {
                            'city': {'type': 'string'},
                          },
                          'required': ['city'],
                        },
                      },
                    ],
                  },
                })}\n\n',
            200,
            headers: {'content-type': 'text/event-stream'},
          );
        }
        if (method == 'tools/call') {
          final params = body['params'] as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'jsonrpc': '2.0',
              'id': id,
              'result': {
                'content': [
                  {
                    'type': 'text',
                    'text':
                        'Sunny 22C in ${(params['arguments'] as Map)['city']}',
                  },
                ],
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('not found', 404);
      });

      final mcp = McpToolClient(
        config: const McpToolServerConfig(
          id: 'weather_srv',
          name: 'Weather MCP',
          url: 'https://mcp.example.com/mcp',
          transport: McpTransportMode.streamableHttp,
        ),
        authToken: 'secret-token',
        httpClient: client,
      );

      final tools = await mcp.listTools();
      expect(tools, hasLength(1));
      expect(tools.single.registeredName, 'mcp__weather_srv__get_weather');

      final output = await mcp.callTool('get_weather', {'city': 'Berlin'});
      expect(output, 'Sunny 22C in Berlin');
    });

    test('supports legacy SSE transport (GET endpoint + POST RPC)', () async {
      final sseController = StreamController<List<int>>();
      final client = MockClient.streaming((request, bodyStream) async {
        if (request.method == 'GET') {
          scheduleMicrotask(() {
            sseController
                .add(utf8.encode('event: endpoint\ndata: /messages\n\n'));
          });
          return http.StreamedResponse(
            sseController.stream,
            200,
            headers: {'content-type': 'text/event-stream'},
          );
        }
        final rawBody = await bodyStream.bytesToString();
        final payload = jsonDecode(rawBody) as Map<String, dynamic>;
        final id = payload['id'];
        final method = payload['method'];
        final reply = method == 'tools/list'
            ? {
                'jsonrpc': '2.0',
                'id': id,
                'result': {
                  'tools': [
                    {'name': 'ping', 'description': 'Ping server'},
                  ],
                },
              }
            : {
                'jsonrpc': '2.0',
                'id': id,
                'result': {'protocolVersion': '2025-06-18'},
              };
        scheduleMicrotask(() {
          sseController.add(
            utf8.encode('event: message\ndata: ${jsonEncode(reply)}\n\n'),
          );
        });
        return http.StreamedResponse(
          const Stream.empty(),
          202,
        );
      });

      final mcp = McpToolClient(
        config: const McpToolServerConfig(
          id: 'legacy',
          name: 'Legacy SSE',
          url: 'http://127.0.0.1:9000/sse',
          transport: McpTransportMode.sse,
        ),
        httpClient: client,
      );

      final tools = await mcp.listTools();
      await sseController.close();
      expect(tools, hasLength(1));
      expect(tools.single.toolName, 'ping');
    });
  });
}
