import 'failures.dart';

sealed class Result<T, E> {
  const Result();

  bool get isOk => this is Ok<T, E>;

  bool get isErr => this is Err<T, E>;

  T? get valueOrNull => switch (this) {
    Ok<T, E>(:final value) => value,
    Err<T, E>() => null,
  };

  E? get failureOrNull => switch (this) {
    Ok<T, E>() => null,
    Err<T, E>(:final failure) => failure,
  };

  R fold<R>({required R Function(T value) ok, required R Function(E failure) err}) {
    return switch (this) {
      Ok<T, E>(:final value) => ok(value),
      Err<T, E>(:final failure) => err(failure),
    };
  }

  void onError(void Function(E failure) err) {
    switch (this) {
      case Ok<T, E>():
        return;
      case Err<T, E>(:final failure):
        return err(failure);
    }
  }

  @override
  String toString() {
    return switch (this) {
      Ok<T, E>(:final value) => 'Ok($value)',
      Err<T, E>(:final failure) => 'Err($failure)',
    };
  }
}

final class Ok<T, E> extends Result<T, E> {
  const Ok(this.value);

  final T value;
}

final class Err<T, E> extends Result<T, E> {
  const Err(this.failure);

  final E failure;
}

/// A result whose failure is any [AppFailure].
typedef AppResult<T> = Result<T, AppFailure>;
