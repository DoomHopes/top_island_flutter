import '../../core/result/result.dart';
import '../entities/sound_effect_kind.dart';

/// Контракт воспроизведения звуков уведомлений/звонков и выбора пользовательских `.wav`.
abstract interface class SoundRepository {
  /// Воспроизводит звук указанного типа (или пользовательский `.wav`, если задан и существует).
  Future<Result<bool>> play(
    SoundEffectKind kind, {
    String? customPath,
    bool loop = false,
  });

  /// Немедленно останавливает текущее воспроизведение (например, рингтон звонка).
  Future<Result<void>> stop();

  /// Открывает системный диалог выбора `.wav` файла на диске.
  Future<Result<String?>> pickCustomWavFile();
}

