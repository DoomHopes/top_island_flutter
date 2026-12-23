import '../../core/result/result.dart';
import '../../domain/entities/system_metrics.dart';
import '../../domain/repositories/system_metrics_repository.dart';
import '../datasources/windows_native_datasource.dart';
import '../models/system_metrics_dto.dart';

/// Репозиторий системных метрик Windows (Win32 + PDH).
final class WindowsSystemMetricsRepository implements SystemMetricsRepository {
  const WindowsSystemMetricsRepository(this._nativeDataSource);

  final NativeBridgeDataSource _nativeDataSource;

  @override
  Future<Result<SystemMetrics>> getCurrentMetrics() async {
    final raw = await _nativeDataSource
        .invoke<Map<Object?, Object?>>('getSystemMetrics');
    return raw.map(SystemMetricsDto.fromChannelMap);
  }
}

