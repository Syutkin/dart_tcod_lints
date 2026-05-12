import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  final fixtureRoot = p.join(Directory.current.path, 'test', 'fixtures');

  group('owned_native_resource_must_be_disposed', () {
    test('reports missing dispose', () async {
      final result = await _runCustomLint(
        fixtureRoot,
        'lib/bad_missing_dispose.dart',
      );

      expect(result.output, contains('owned_native_resource_must_be_disposed'));
      expect(result.output, contains('bad_missing_dispose.dart'));
    });

    test('reports dispose outside finally', () async {
      final result = await _runCustomLint(
        fixtureRoot,
        'lib/bad_dispose_outside_finally.dart',
      );

      expect(result.output, contains('owned_native_resource_must_be_disposed'));
      expect(result.output, contains('bad_dispose_outside_finally.dart'));
    });

    test(
      'reports resource passed to function without ownership transfer',
      () async {
        final result = await _runCustomLint(
          fixtureRoot,
          'lib/bad_passed_to_function.dart',
        );

        expect(
          result.output,
          contains('owned_native_resource_must_be_disposed'),
        );
        expect(result.output, contains('bad_passed_to_function.dart'));
      },
    );

    test('allows dispose in finally', () async {
      final result = await _runCustomLint(
        fixtureRoot,
        'lib/good_dispose_in_finally.dart',
      );

      expect(result.output, isNot(contains('good_dispose_in_finally.dart')));
    });

    test('allows returning resource', () async {
      final result = await _runCustomLint(
        fixtureRoot,
        'lib/good_return_resource.dart.dart',
      );

      expect(result.output, isNot(contains('good_return_resource.dart.dart')));
    });

    test('allows storing resource in field', () async {
      final result = await _runCustomLint(
        fixtureRoot,
        'lib/good_store_in_field.dart.dart',
      );

      expect(result.output, isNot(contains('good_store_in_field.dart')));
    });
  });
}

Future<_LintResult> _runCustomLint(String fixtureRoot, String target) async {
  final result = await Process.run(
    'dart',
    ['run', 'custom_lint', target],
    workingDirectory: fixtureRoot,
    runInShell: true,
  );

  return _LintResult(
    exitCode: result.exitCode,
    stdout: result.stdout.toString(),
    stderr: result.stderr.toString(),
  );
}

final class _LintResult {
  const _LintResult({
    required this.exitCode,
    required this.stdout,
    required this.stderr,
  });

  final int exitCode;
  final String stdout;
  final String stderr;

  String get output => '$stdout\n$stderr';
}
