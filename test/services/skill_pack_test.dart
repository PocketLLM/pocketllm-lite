import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/features/chat/domain/models/skill.dart';
import 'package:pocketllm_lite/services/skill_pack.dart';

Skill _skill(String id, {String body = 'Be concise.'}) => Skill(
      id: id,
      title: 'Skill $id',
      description: 'Does $id things',
      body: body,
      githubUrl: 'https://example.com/$id',
    );

String _pack(List<Map<String, Object?>> skills, {int version = 1}) =>
    jsonEncode({
      'format': 'pocketllm-skillpack',
      'version': version,
      'skills': skills
    });

void main() {
  test('export then import round-trips and never carries install links', () {
    final text = SkillPack.encode([_skill('writer'), _skill('coder')]);
    expect(text, isNot(contains('example.com')));
    final result = SkillPack.decode(text);
    expect(result.isOk, isTrue);
    expect(result.skills.map((s) => s.id), ['writer', 'coder']);
    expect(result.skills.first.body, 'Be concise.');
  });

  test('imported skills start disabled until the person turns them on', () {
    final result = SkillPack.decode(SkillPack.encode([_skill('writer')]));
    expect(result.skills.single.isEnabled, isFalse);
    expect(result.skills.single.githubUrl, isNull);
  });

  test('an id that already exists gets a new one instead of overwriting', () {
    final result = SkillPack.decode(
      SkillPack.encode([_skill('writer')]),
      existingIds: {'writer', 'writer-2'},
    );
    expect(result.skills.single.id, 'writer-3');
  });

  test('bad files are refused with a plain message', () {
    expect(SkillPack.decode('not json').error, contains('not a valid'));
    expect(SkillPack.decode('{"format":"other","skills":[]}').error,
        contains('not a PocketLLM'));
    expect(SkillPack.decode(_pack([], version: 99)).error,
        contains('newer version'));
    expect(SkillPack.decode('x' * (SkillPack.maxPackBytes + 1)).error,
        contains('too large'));
    expect(
        SkillPack.decode(_pack([
          for (var i = 0; i < 60; i++)
            {'id': 'skill-$i', 'title': 't', 'body': 'b'},
        ])).error,
        contains('at most'));
  });

  test('one bad skill is rejected without losing the good ones', () {
    final result = SkillPack.decode(_pack([
      {'id': 'good-one', 'title': 'Good', 'description': '', 'body': 'Do it.'},
      {'id': '../etc/passwd', 'title': 'Evil', 'body': 'x'},
      {'id': 'no-body', 'title': 'Empty', 'body': ''},
      {'id': 'long-title', 'title': 'x' * 200, 'body': 'x'},
    ]));
    expect(result.skills.map((s) => s.id), ['good-one']);
    expect(result.rejected, hasLength(3));
  });

  test('control characters are removed from imported text', () {
    final result = SkillPack.decode(_pack([
      {
        'id': 'clean',
        'title': 'Ti\u0007tle\nline',
        'description': 'd\u001b[31mred',
        'body': 'Line one\nLine two\u0000',
      },
    ]));
    final skill = result.skills.single;
    expect(skill.title, isNot(contains('\u0007')));
    expect(skill.title, isNot(contains('\n')));
    expect(skill.description, isNot(contains('\u001b')));
    expect(skill.body, 'Line one\nLine two');
  });
}
