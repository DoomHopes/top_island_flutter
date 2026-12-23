import 'package:meta/meta.dart';

/// Базовая иерархия ошибок приложения с исчерпывающим pattern matching.
@immutable
sealed class AppFailure {
  const AppFailure(this.message);

  /// Читаемое описание ошибки.
  final String message;

  @override
  String toString() => '$runtimeType($message)';
}

/// Ошибка вызова нативного моста Windows (MethodChannel / Win32 / WinRT).
@immutable
final class NativeChannelFailure extends AppFailure {
  const NativeChannelFailure(super.message, {this.code});

  /// Код платформенной ошибки, если передан.
  final String? code;
}

/// Ошибка чтения или записи локальных данных на диск.
@immutable
final class StorageFailure extends AppFailure {
  const StorageFailure(super.message);
}

/// Ошибка валидации входных параметров или состояния сущности.
@immutable
final class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message);
}

/// Запрошенная системная возможность не поддерживается текущей средой.
@immutable
final class UnsupportedFeatureFailure extends AppFailure {
  const UnsupportedFeatureFailure(super.message);
}

