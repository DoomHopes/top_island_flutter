import '../../core/result/result.dart';
import '../entities/messenger_alert.dart';

/// Контракт мониторинга запущенных окон мессенджеров Telegram и Discord.
abstract interface class MessengerMonitorRepository {
  /// Опрашивает открытые окна поддерживаемых мессенджеров и их счётчики непрочитанных.
  Future<Result<List<MessengerWindowState>>> pollMessengerWindows();
}

