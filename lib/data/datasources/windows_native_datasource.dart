import 'package:flutter/services.dart';

import '../../core/errors/app_failure.dart';
import '../../core/result/result.dart';

/// Контракт низкоуровневого источника вызовов нативного моста Windows.
abstract interface class NativeBridgeDataSource {
  Future<Result<T?>> invoke<T>(String method, [Object? arguments]);
}

/// Реализация источника данных поверх `MethodChannel('top_island/native')`.
final class WindowsNativeDataSource implements NativeBridgeDataSource {
  WindowsNativeDataSource({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('top_island/native');

  final MethodChannel _channel;

  @override
  Future<Result<T?>> invoke<T>(String method, [Object? arguments]) async {
    try {
      final response = await _channel.invokeMethod<T>(method, arguments);
      return Success<T?>(response);
    } on MissingPluginException catch (e) {
      return Failure<T?>(
        UnsupportedFeatureFailure(
          'Метод "$method" недоступен на текущей платформе: ${e.message ?? ''}',
        ),
      );
    } on PlatformException catch (e) {
      return Failure<T?>(
        NativeChannelFailure(
          e.message ?? 'Ошибка платформенного вызова "$method"',
          code: e.code,
        ),
      );
    } catch (e) {
      return Failure<T?>(
        NativeChannelFailure('Неожиданная ошибка канала "$method": $e'),
      );
    }
  }
}

