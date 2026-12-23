import 'dart:convert';
import 'dart:io';

import '../../core/errors/app_failure.dart';
import '../../core/result/result.dart';

/// Контракт локального JSON-хранилища приложения.
abstract interface class JsonStorageDataSource {
  Future<Result<Map<String, Object?>?>> readJson(String fileName);
  Future<Result<void>> writeJson(String fileName, Map<String, Object?> payload);
}

/// Файловое JSON-хранилище в `%APPDATA%/TopIslandFlutter` с атомарной записью.
final class LocalJsonStorageDataSource implements JsonStorageDataSource {
  LocalJsonStorageDataSource({Directory? baseDirectory})
      : _baseDirectory = baseDirectory ?? _resolveDefaultDirectory();

  final Directory _baseDirectory;

  static Directory _resolveDefaultDirectory() {
    final appData = Platform.environment['APPDATA'];
    if (appData != null && appData.isNotEmpty) {
      return Directory('$appData${Platform.pathSeparator}TopIslandFlutter');
    }
    return Directory(
      '${Directory.systemTemp.path}${Platform.pathSeparator}TopIslandFlutter',
    );
  }

  File _resolveFile(String fileName) {
    return File('${_baseDirectory.path}${Platform.pathSeparator}$fileName');
  }

  @override
  Future<Result<Map<String, Object?>?>> readJson(String fileName) async {
    try {
      final file = _resolveFile(fileName);
      if (!await file.exists()) {
        return const Success<Map<String, Object?>?>(null);
      }
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) {
        return const Success<Map<String, Object?>?>(null);
      }
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        await _backupCorruptedFile(file);
        return const Failure<Map<String, Object?>?>(
          StorageFailure('Ожидался JSON-объект в файле хранилища'),
        );
      }
      final result = <String, Object?>{};
      for (final entry in decoded.entries) {
        result[entry.key.toString()] = entry.value;
      }
      return Success<Map<String, Object?>?>(result);
    } on FormatException catch (e) {
      await _backupCorruptedFile(_resolveFile(fileName));
      return Failure<Map<String, Object?>?>(
        StorageFailure('Повреждён формат JSON ($fileName): ${e.message}'),
      );
    } catch (e) {
      return Failure<Map<String, Object?>?>(
        StorageFailure('Не удалось прочитать $fileName: $e'),
      );
    }
  }

  @override
  Future<Result<void>> writeJson(
    String fileName,
    Map<String, Object?> payload,
  ) async {
    try {
      if (!await _baseDirectory.exists()) {
        await _baseDirectory.create(recursive: true);
      }
      final target = _resolveFile(fileName);
      final temp = _resolveFile('$fileName.tmp');
      const encoder = JsonEncoder.withIndent('  ');
      await temp.writeAsString(encoder.convert(payload), flush: true);
      if (await target.exists()) {
        await target.delete();
      }
      await temp.rename(target.path);
      return const Success<void>(null);
    } catch (e) {
      return Failure<void>(
        StorageFailure('Не удалось сохранить $fileName: $e'),
      );
    }
  }

  Future<void> _backupCorruptedFile(File file) async {
    try {
      if (await file.exists()) {
        final backupPath =
            '${file.path}.corrupted_${DateTime.now().millisecondsSinceEpoch}';
        await file.copy(backupPath);
      }
    } catch (_) {
      // Игнорируем вторичную ошибку резервного копирования.
    }
  }
}

