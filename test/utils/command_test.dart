import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kallpa_train/utils/command.dart';
import 'package:kallpa_train/utils/result.dart';

void main() {
  test('Command0 ignores duplicate executions while running', () async {
    var executions = 0;
    final completer = Completer<Result<int>>();
    final command = Command0<int>(() {
      executions += 1;
      return completer.future;
    });

    final firstRun = command.execute();
    expect(command.running, isTrue);

    await command.execute();
    expect(executions, 1);

    completer.complete(const Result.ok(42));
    await firstRun;

    expect(command.running, isFalse);
    expect(command.completed, isTrue);
    expect((command.result as Ok<int>).value, 42);
  });

  test('Command1 captures Error results cleanly', () async {
    final command = Command1<void, String>((value) async {
      return Result.error(Exception('fallo:$value'));
    });

    await command.execute('auth');

    expect(command.running, isFalse);
    expect(command.error, isTrue);
    expect(command.completed, isFalse);
    expect(command.errorValue.toString(), contains('fallo:auth'));

    command.clearResult();
    expect(command.result, isNull);
  });
}
