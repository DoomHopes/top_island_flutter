import 'package:meta/meta.dart';

import '../errors/app_failure.dart';

/// Универсальный результат операции для явной обработки успеха и ошибок.
@immutable
sealed class Result<T> {
  const Result();

  /// Возвращает `true`, если операция завершилась успешно.
  bool get isSuccess => this is Success<T>;

  /// Возвращает значение при успехе или `null` при ошибке.
  T? get valueOrNull => switch (this) {
        Success<T>(:final value) => value,
        Failure<T>() => null,
      };

  /// Возвращает ошибку или `null` при успехе.
  AppFailure? get failureOrNull => switch (this) {
        Success<T>() => null,
        Failure<T>(:final failure) => failure,
      };

  /// Преобразует успешное значение, сохраняя ошибку без изменений.
  Result<R> map<R>(R Function(T value) transform) => switch (this) {
        Success<T>(:final value) => Success<R>(transform(value)),
        Failure<T>(:final failure) => Failure<R>(failure),
      };
}

/// Успешный результат операции.
@immutable
final class Success<T> extends Result<T> {
  const Success(this.value);

  /// Полезная нагрузка успешного результата.
  final T value;
}

/// Неуспешный результат операции с доменной ошибкой.
@immutable
final class Failure<T> extends Result<T> {
  const Failure(this.failure);

  /// Описание причины сбоя.
  final AppFailure failure;
}

