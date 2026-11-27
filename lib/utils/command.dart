import 'package:flutter/foundation.dart';

import 'result.dart';

typedef CommandAction0<T> = Future<Result<T>> Function();
typedef CommandAction1<T, A> = Future<Result<T>> Function(A argument);

/// Encapsula acciones asíncronas de un ViewModel, exponiendo estados de
/// ejecución/resultado y evitando ejecuciones concurrentes duplicadas.
abstract class Command<T> extends ChangeNotifier {
  bool _running = false;
  Result<T>? _result;

  bool get running => _running;
  Result<T>? get result => _result;
  bool get error => _result is Error<T>;
  bool get completed => _result is Ok<T>;

  Exception? get errorValue {
    final current = _result;
    return current is Error<T> ? current.error : null;
  }

  void clearResult() {
    if (_result == null) return;
    _result = null;
    notifyListeners();
  }

  Future<void> _execute(CommandAction0<T> action) async {
    if (_running) return;

    _running = true;
    _result = null;
    notifyListeners();

    try {
      _result = await action();
    } on Exception catch (e) {
      _result = Result.error(e);
    } catch (e) {
      _result = Result.error(Exception(e.toString()));
    } finally {
      _running = false;
      notifyListeners();
    }
  }
}

/// Comando sin parámetros.
final class Command0<T> extends Command<T> {
  Command0(this._action);

  final CommandAction0<T> _action;

  Future<void> execute() => _execute(_action);
}

/// Comando con un argumento de tipo [A].
final class Command1<T, A> extends Command<T> {
  Command1(this._action);

  final CommandAction1<T, A> _action;

  Future<void> execute(A argument) => _execute(() => _action(argument));
}
