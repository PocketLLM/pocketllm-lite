import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocketllm_lite/services/inference_error_messages.dart';
import 'package:pocketllm_lite/services/inference_service.dart';

void main() {
  test('out of memory suggests a smaller model', () {
    final text = friendlyInferenceError(const InsufficientMemoryError('x'));
    expect(text, contains('ran out of memory'));
    expect(text, contains('smaller model'));
  });

  test('a damaged model says to download it again', () {
    expect(friendlyInferenceError(const ModelCorruptedError('x')),
        contains('download it again'));
  });

  test('a missing model points at the Model Store', () {
    final text = friendlyInferenceError(
      const InferenceError('This model is not installed on the device.'),
    );
    expect(text, contains('Model Store'));
  });

  test('network failures name the server, not a stack trace', () {
    expect(friendlyInferenceError(const SocketException('refused')),
        contains('Could not reach the model server'));
    expect(friendlyInferenceError(TimeoutException('slow')),
        contains('Could not reach the model server'));
  });

  test('unknown errors stay honest and offer a retry', () {
    final text = friendlyInferenceError(StateError('boom'));
    expect(text, contains('try again'));
    expect(text, contains('boom'));
  });
}
