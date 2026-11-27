/// A small JSON Schema validator for tool arguments.
///
/// Tool calls come from a language model, so every argument is treated as
/// untrusted input and checked against the tool's declared schema before any
/// code runs. This covers the parts of JSON Schema that tool definitions use:
/// `type`, `enum`, `required`, `properties`, `additionalProperties`,
/// `items`, `minimum`/`maximum`, `minLength`/`maxLength`, `pattern`,
/// `minItems`/`maxItems`.
///
/// It returns a plain-language message for the first problem found, or null
/// when the value is valid.
String? validateAgainstSchema(
  Object? value,
  Map<String, dynamic> schema, {
  String path = 'arguments',
}) {
  final type = schema['type'];
  final allowed = schema['enum'];
  if (allowed is List && !allowed.contains(value)) {
    return '$path must be one of: ${allowed.join(', ')}';
  }
  switch (type) {
    case 'string':
      if (value is! String) return '$path must be a string';
      final min = schema['minLength'];
      final max = schema['maxLength'];
      if (min is int && value.length < min) {
        return '$path must be at least $min characters';
      }
      if (max is int && value.length > max) {
        return '$path is longer than $max characters';
      }
      final pattern = schema['pattern'];
      if (pattern is String && !RegExp(pattern).hasMatch(value)) {
        return '$path has an invalid format';
      }
    case 'integer':
      if (value is! int) return '$path must be a whole number';
      return _range(value, schema, path);
    case 'number':
      if (value is! num) return '$path must be a number';
      return _range(value, schema, path);
    case 'boolean':
      if (value is! bool) return '$path must be true or false';
    case 'array':
      if (value is! List) return '$path must be a list';
      final min = schema['minItems'];
      final max = schema['maxItems'];
      if (min is int && value.length < min) {
        return '$path needs at least $min items';
      }
      if (max is int && value.length > max) {
        return '$path has more than $max items';
      }
      final items = schema['items'];
      if (items is Map) {
        for (var i = 0; i < value.length; i++) {
          final problem = validateAgainstSchema(
            value[i],
            Map<String, dynamic>.from(items),
            path: '$path[$i]',
          );
          if (problem != null) return problem;
        }
      }
    case 'object':
      if (value is! Map) return '$path must be an object';
      final properties = schema['properties'] is Map
          ? Map<String, dynamic>.from(schema['properties'] as Map)
          : <String, dynamic>{};
      final required = schema['required'] is List
          ? List<String>.from(schema['required'] as List)
          : const <String>[];
      for (final name in required) {
        if (!value.containsKey(name)) return 'Missing required argument: $name';
      }
      final extra = schema['additionalProperties'];
      for (final entry in value.entries) {
        final child = properties[entry.key];
        if (child == null) {
          if (extra == false || extra == null) {
            return 'Unsupported argument: ${entry.key}';
          }
          continue;
        }
        final problem = validateAgainstSchema(
          entry.value,
          Map<String, dynamic>.from(child as Map),
          path: entry.key.toString(),
        );
        if (problem != null) return problem;
      }
    case null:
      break;
    default:
      return '$path uses an unsupported schema type: $type';
  }
  return null;
}

String? _range(num value, Map<String, dynamic> schema, String path) {
  final min = schema['minimum'];
  final max = schema['maximum'];
  if (min is num && value < min) return '$path must be at least $min';
  if (max is num && value > max) return '$path must be at most $max';
  return null;
}
