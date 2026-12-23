import 'package:flutter/services.dart';

import '../../core/errors/app_failure.dart';
import '../../core/logging/app_logger.dart';
import '../../core/result/result.dart';

/// Контракт низкоуровневого источника вызовов нативного моста Windows.
abstract interface class NativeBridgeDataSource {
  Future<Result<T?>> invoke<T>(String method, [Object? arguments]);

  /// Регистрирует обработчик входящего сигнала от нативного `NotificationChanged`.
  void setNotificationSignalHandler(VoidCallback? handler);
}

/// Реализация источника данных поверх `MethodChannel('top_island/native')`.
final class WindowsNativeDataSource implements NativeBridgeDataSource {
  WindowsNativeDataSource({
    MethodChannel? channel,
    this._logger,
  }) : _channel = channel ?? const MethodChannel('top_island/native') {
    _channel.setMethodCallHandler(_handleIncomingCall);
  }

  final MethodChannel _channel;
  final AppLogger? _logger;
  VoidCallback? _notificationSignalHandler;

  Future<Object?> _handleIncomingCall(MethodCall call) async {
    if (call.method == 'onSystemNotificationSignal') {
      _logger?.debug('Получен push-сигнал UserNotificationListener от Windows');
      _notificationSignalHandler?.call();
    }
    return null;
  }

  @override
  void setNotificationSignalHandler(VoidCallback? handler) {
    _notificationSignalHandler = handler;
  }

  @override
  Future<Result<T?>> invoke<T>(String method, [Object? arguments]) async {
    try {
      final response = await _channel.invokeMethod<T>(method, arguments);
      return Success<T?>(response);
    } on MissingPluginException catch (e) {
      _logger?.warning('Метод "$method" недоступен на текущей платформе');
      return Failure<T?>(
        UnsupportedFeatureFailure(
          'Метод "$method" недоступен на текущей платформе: ${e.message ?? ''}',
        ),
      );
    } on PlatformException catch (e, st) {
      _logger?.error('Ошибка канала "$method" (${e.code}): ${e.message}', e, st);
      return Failure<T?>(
        NativeChannelFailure(
          e.message ?? 'Ошибка платформенного вызова "$method"',
          code: e.code,
        ),
      );
    } catch (e, st) {
      _logger?.error('Неожиданная ошибка канала "$method"', e, st);
      return Failure<T?>(
        NativeChannelFailure('Неожиданная ошибка канала "$method": $e'),
      );
    }
  }
}
