import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/services/json_schema_validator.dart';

void main() {
  const schema = {
    'type': 'object',
    'properties': {
      'minutes': {'type': 'integer', 'minimum': 1, 'maximum': 1440},
      'label': {'type': 'string', 'maxLength': 20},
      'mode': {
        'type': 'string',
        'enum': ['silent', 'loud'],
      },
      'tags': {
        'type': 'array',
        'maxItems': 2,
        'items': {'type': 'string'},
      },
      'urgent': {'type': 'boolean'},
    },
    'required': ['minutes'],
  };

  test('accepts a valid call', () {
    expect(
      validateAgainstSchema(
          {'minutes': 5, 'label': 'tea', 'urgent': false}, schema),
      isNull,
    );
  });

  test('rejects missing, extra and mistyped arguments', () {
    expect(validateAgainstSchema({}, schema), contains('Missing required'));
    expect(validateAgainstSchema({'minutes': 5, 'x': 1}, schema),
        contains('Unsupported argument: x'));
    expect(validateAgainstSchema({'minutes': '5'}, schema),
        contains('whole number'));
    expect(validateAgainstSchema({'minutes': 5.5}, schema),
        contains('whole number'));
    expect(validateAgainstSchema({'minutes': 5, 'urgent': 'yes'}, schema),
        contains('true or false'));
  });

  test('enforces ranges, lengths, enums and list limits', () {
    expect(
        validateAgainstSchema({'minutes': 0}, schema), contains('at least 1'));
    expect(
        validateAgainstSchema({'minutes': 5000}, schema), contains('at most'));
    expect(validateAgainstSchema({'minutes': 5, 'label': 'x' * 21}, schema),
        contains('longer than 20'));
    expect(validateAgainstSchema({'minutes': 5, 'mode': 'quiet'}, schema),
        contains('one of'));
    expect(
        validateAgainstSchema({
          'minutes': 5,
          'tags': ['a', 'b', 'c']
        }, schema),
        contains('more than 2'));
    expect(
        validateAgainstSchema({
          'minutes': 5,
          'tags': [1]
        }, schema),
        contains('tags[0]'));
  });

  test('checks patterns and refuses unknown schema types', () {
    const phone = {
      'type': 'object',
      'properties': {
        'number': {'type': 'string', 'pattern': r'^\+?[0-9 ()-]{3,20}$'},
      },
      'required': ['number'],
    };
    expect(validateAgainstSchema({'number': '+1 555 0100'}, phone), isNull);
    expect(
        validateAgainstSchema({'number': 'rm -rf'}, phone), contains('format'));
    expect(
        validateAgainstSchema(1, {'type': 'weird'}), contains('unsupported'));
  });
}
