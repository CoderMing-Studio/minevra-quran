import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../catalog/catalog_models.dart';
import '../packs/pack_models.dart';
import '../packs/pack_registry.dart';
import 'pack_installer_worker.dart';

enum DownloadStatus {
  idle,
  downloading,
  paused,
  verifying,
  extracting,
  completed,
  failed,
  canceled,
}

@immutable
class PackDownloadTaskState {
  const PackDownloadTaskState({
    required this.packId,
    required this.status,
    this.receivedBytes = 0,
    this.totalBytes = 0,
    this.errorMessage,
  });

  final String packId;
  final DownloadStatus status;
  final int receivedBytes;
  final int totalBytes;
  final String? errorMessage;

  double? get progress {
    if (totalBytes <= 0) return null;
    final ratio = receivedBytes / totalBytes;
    return ratio.clamp(0.0, 1.0);
  }

  bool get isActive =>
      status == DownloadStatus.downloading ||
      status == DownloadStatus.verifying ||
      status == DownloadStatus.extracting;

  PackDownloadTaskState copyWith({
    DownloadStatus? status,
    int? receivedBytes,
    int? totalBytes,
    String? errorMessage,
  }) {
    return PackDownloadTaskState(
      packId: packId,
      status: status ?? this.status,
      receivedBytes: receivedBytes ?? this.receivedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      errorMessage: errorMessage,
    );
  }
}

/// Manages resumable (HTTP Range) pack downloads, pause/resume/cancel,
/// SHA-256 verification, background gzip extraction, atomic installation,
/// BYOD local import, and pack removal.
class PackDownloadManager {
  PackDownloadManager({
    required Dio dio,
    required PackRegistry registry,
    required String packsRootDir,
    this.onTaskUpdated,
  })  : _dio = dio,
        _registry = registry,
        _packsRootDir = packsRootDir;

  final Dio _dio;
  final PackRegistry _registry;
  final String _packsRootDir;
  final void Function(PackDownloadTaskState state)? onTaskUpdated;

  final Map<String, PackDownloadTaskState> _states =
      <String, PackDownloadTaskState>{};
  final Map<String, CancelToken> _cancelTokens = <String, CancelToken>{};
  final Set<String> _pausedIds = <String>{};
  final Set<String> _canceledIds = <String>{};

  Map<String, PackDownloadTaskState> get states =>
      Map<String, PackDownloadTaskState>.unmodifiable(_states);

  PackDownloadTaskState? stateFor(String packId) => _states[packId];

  String get _tmpDir => p.join(_packsRootDir, '.tmp');

  String _partFilePath(CatalogPack pack) =>
      p.join(_tmpDir, '${pack.id}-${pack.version}.sqlite.gz.part');

  String _tempSqlitePath(String packId, String version) =>
      p.join(_tmpDir, '$packId-$version.sqlite.tmp');

  String finalPackPath(String packId, String version) =>
      p.join(_packsRootDir, packId, '$version.sqlite');

  void _emit(PackDownloadTaskState state) {
    _states[state.packId] = state;
    onTaskUpdated?.call(state);
  }

  /// Starts or resumes downloading [pack] using HTTP `Range` if a `.part` file exists.
  Future<InstalledPack?> downloadAndInstall(CatalogPack pack) async {
    final existingState = _states[pack.id];
    if (existingState != null && existingState.isActive) {
      return null;
    }

    _pausedIds.remove(pack.id);
    _canceledIds.remove(pack.id);

    final partFile = File(_partFilePath(pack));
    partFile.parent.createSync(recursive: true);

    var existingBytes = partFile.existsSync() ? partFile.lengthSync() : 0;
    if (pack.compressedSize > 0 && existingBytes > pack.compressedSize) {
      partFile.deleteSync();
      existingBytes = 0;
    }

    final expectedTotal = pack.compressedSize;
    final cancelToken = CancelToken();
    _cancelTokens[pack.id] = cancelToken;

    _emit(
      PackDownloadTaskState(
        packId: pack.id,
        status: DownloadStatus.downloading,
        receivedBytes: existingBytes,
        totalBytes: expectedTotal,
      ),
    );

    RandomAccessFile? raf;
    try {
      if (expectedTotal == 0 || existingBytes < expectedTotal) {
        final headers = <String, Object?>{};
        if (existingBytes > 0) {
          headers['Range'] = 'bytes=$existingBytes-';
        }

        final response = await _dio.get<ResponseBody>(
          pack.url,
          cancelToken: cancelToken,
          options: Options(
            headers: headers,
            responseType: ResponseType.stream,
            validateStatus: (int? code) =>
                code != null && (code == 200 || code == 206),
          ),
        );

        final statusCode = response.statusCode ?? 200;
        final isPartialResponse = statusCode == 206 && existingBytes > 0;

        if (!isPartialResponse) {
          existingBytes = 0;
        }

        final contentLengthHeader =
            response.headers.value(Headers.contentLengthHeader);
        final parsedContentLength =
            int.tryParse(contentLengthHeader ?? '') ?? 0;
        final totalBytes = expectedTotal > 0
            ? expectedTotal
            : (isPartialResponse
                ? existingBytes + parsedContentLength
                : parsedContentLength);

        raf = partFile.openSync(
          mode: isPartialResponse ? FileMode.append : FileMode.write,
        );

        var received = existingBytes;
        final stream = response.data?.stream;
        if (stream == null) {
          throw const PackValidationException('Empty download response stream.');
        }

        await for (final chunk in stream) {
          if (cancelToken.isCancelled) {
            break;
          }
          raf.writeFromSync(chunk);
          received += chunk.length;
          _emit(
            PackDownloadTaskState(
              packId: pack.id,
              status: DownloadStatus.downloading,
              receivedBytes: received,
              totalBytes: totalBytes,
            ),
          );
        }

        raf.flushSync();
        raf.closeSync();
        raf = null;

        if (cancelToken.isCancelled) {
          return _handleCancelled(pack, partFile, received, totalBytes);
        }
      }

      // Verify SHA-256 + extract gzip + validate SQLite in background isolate.
      _emit(
        PackDownloadTaskState(
          packId: pack.id,
          status: DownloadStatus.verifying,
          receivedBytes: partFile.lengthSync(),
          totalBytes: expectedTotal > 0 ? expectedTotal : partFile.lengthSync(),
        ),
      );

      final isGzipped = pack.url.toLowerCase().endsWith('.gz');
      final tempSqlitePath = _tempSqlitePath(pack.id, pack.version);

      _emit(
        PackDownloadTaskState(
          packId: pack.id,
          status: DownloadStatus.extracting,
          receivedBytes: partFile.lengthSync(),
          totalBytes: expectedTotal > 0 ? expectedTotal : partFile.lengthSync(),
        ),
      );

      final validated = await PackInstallerWorker.verifyExtractAndValidate(
        sourceFilePath: partFile.path,
        tempSqlitePath: tempSqlitePath,
        isGzipped: isGzipped,
        expectedArchiveSha256: pack.sha256,
        expectedTextSha256: pack.textSha256,
      );

      final installed = _commitAtomically(
        tempSqlitePath: tempSqlitePath,
        validated: validated,
      );

      _safeDeleteFile(partFile);

      _emit(
        PackDownloadTaskState(
          packId: pack.id,
          status: DownloadStatus.completed,
          receivedBytes: validated.sizeBytes,
          totalBytes: validated.sizeBytes,
        ),
      );
      return installed;
    } on DioException catch (e) {
      raf?.closeSync();
      raf = null;

      if (CancelToken.isCancel(e)) {
        final currentLen = partFile.existsSync() ? partFile.lengthSync() : 0;
        return _handleCancelled(pack, partFile, currentLen, expectedTotal);
      }

      final currentLen = partFile.existsSync() ? partFile.lengthSync() : 0;
      _emit(
        PackDownloadTaskState(
          packId: pack.id,
          status: DownloadStatus.failed,
          receivedBytes: currentLen,
          totalBytes: expectedTotal,
          errorMessage: e.message ?? e.toString(),
        ),
      );
      rethrow;
    } catch (e) {
      raf?.closeSync();
      raf = null;

      // Corrupted download or validation failure: remove temp/part files so
      // a broken pack is never installed or resumed from bad bytes.
      if (e is PackValidationException ||
          e is UnsupportedPackSchemaException) {
        _safeDeleteFile(partFile);
      }
      _safeDeleteFile(File(_tempSqlitePath(pack.id, pack.version)));

      _emit(
        PackDownloadTaskState(
          packId: pack.id,
          status: DownloadStatus.failed,
          receivedBytes: 0,
          totalBytes: expectedTotal,
          errorMessage: e.toString(),
        ),
      );
      rethrow;
    } finally {
      _cancelTokens.remove(pack.id);
    }
  }

  /// Pauses an active download, keeping the `.part` file for HTTP Range resume.
  void pause(String packId) {
    final token = _cancelTokens[packId];
    if (token != null && !token.isCancelled) {
      _pausedIds.add(packId);
      token.cancel('paused');
    }
  }

  /// Cancels an active or paused download and deletes any `.part` file.
  void cancel(CatalogPack pack) {
    _canceledIds.add(pack.id);
    _pausedIds.remove(pack.id);
    final token = _cancelTokens[pack.id];
    if (token != null && !token.isCancelled) {
      token.cancel('canceled');
    } else {
      _safeDeleteFile(File(_partFilePath(pack)));
      _emit(
        PackDownloadTaskState(
          packId: pack.id,
          status: DownloadStatus.canceled,
        ),
      );
    }
  }

  /// Imports a user-provided `.sqlite` or `.sqlite.gz` file (BYOD) with full
  /// schema, metadata, and `text_sha256` validation and atomic install.
  Future<InstalledPack> importLocalPack(String sourceFilePath) async {
    final lower = sourceFilePath.toLowerCase();
    final isGzipped = lower.endsWith('.gz');
    if (!isGzipped && !lower.endsWith('.sqlite') && !lower.endsWith('.db')) {
      throw const PackValidationException(
        'Only .sqlite and .sqlite.gz pack files are supported.',
      );
    }

    final importTempPath = p.join(
      _tmpDir,
      'import-${DateTime.now().microsecondsSinceEpoch}.sqlite.tmp',
    );

    final validated = await PackInstallerWorker.verifyExtractAndValidate(
      sourceFilePath: sourceFilePath,
      tempSqlitePath: importTempPath,
      isGzipped: isGzipped,
    );

    return _commitAtomically(
      tempSqlitePath: importTempPath,
      validated: validated,
    );
  }

  /// Deletes an installed pack file from disk and removes it from `user.db`.
  void deleteInstalledPack(String packId) {
    final installed = _registry.findById(packId);
    _registry.closeReader(packId);
    if (installed != null) {
      final file = File(installed.filePath);
      _safeDeleteFile(file);
      try {
        final parent = file.parent;
        if (parent.existsSync() && parent.listSync().isEmpty) {
          parent.deleteSync();
        }
      } catch (_) {
        // Ignore directory cleanup error.
      }
    }
    _registry.removeRecord(packId);
    _states.remove(packId);
  }

  /// Computes total bytes occupied by all installed packs.
  int calculateTotalStorageBytes() {
    var total = 0;
    for (final pack in _registry.listAll()) {
      final file = File(pack.filePath);
      if (file.existsSync()) {
        total += file.lengthSync();
      } else {
        total += pack.sizeBytes;
      }
    }
    return total;
  }

  InstalledPack _commitAtomically({
    required String tempSqlitePath,
    required ValidatedPackPayload validated,
  }) {
    final targetPath = finalPackPath(validated.packId, validated.version);
    final targetFile = File(targetPath);
    targetFile.parent.createSync(recursive: true);

    final previous = _registry.findById(validated.packId);
    _registry.closeReader(validated.packId);

    // Atomic move into packs/<id>/<version>.sqlite.
    final tempFile = File(tempSqlitePath);
    if (targetFile.existsSync()) {
      targetFile.deleteSync();
    }
    tempFile.renameSync(targetPath);

    // Clean up older version file if the pack was upgraded in-place.
    if (previous != null && previous.filePath != targetPath) {
      _safeDeleteFile(File(previous.filePath));
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final installed = InstalledPack(
      packId: validated.packId,
      type: validated.type,
      lang: validated.lang,
      title: validated.title,
      author: validated.author.isEmpty ? null : validated.author,
      version: validated.version,
      schemaVersion: validated.schemaVersion,
      filePath: targetPath,
      sizeBytes: validated.sizeBytes,
      sha256: validated.sha256,
      textSha256: validated.textSha256,
      license: validated.license,
      source: validated.source,
      isEnabled: previous?.isEnabled ?? true,
      sortOrder: previous?.sortOrder ?? 0,
      installedAt: previous?.installedAt ?? now,
      updatedAt: now,
    );

    _registry.registerPack(installed);
    return installed;
  }

  InstalledPack? _handleCancelled(
    CatalogPack pack,
    File partFile,
    int received,
    int total,
  ) {
    if (_pausedIds.remove(pack.id)) {
      _emit(
        PackDownloadTaskState(
          packId: pack.id,
          status: DownloadStatus.paused,
          receivedBytes: received,
          totalBytes: total,
        ),
      );
      return null;
    }

    _canceledIds.remove(pack.id);
    _safeDeleteFile(partFile);
    _emit(
      PackDownloadTaskState(
        packId: pack.id,
        status: DownloadStatus.canceled,
      ),
    );
    return null;
  }

  /// Removes leftover `.part` and `.installing.sqlite` temp files that are not
  /// actively downloading and are older than [maxAge].
  ({int removedFiles, int freedBytes}) cleanupStalePartialDownloads({
    Duration maxAge = const Duration(hours: 24),
    DateTime? now,
  }) {
    final tmpDir = Directory(_tmpDir);
    if (!tmpDir.existsSync()) {
      return (removedFiles: 0, freedBytes: 0);
    }
    final cutoff = (now ?? DateTime.now()).subtract(maxAge);
    var removedFiles = 0;
    var freedBytes = 0;

    for (final entity in tmpDir.listSync()) {
      if (entity is! File) continue;
      final name = p.basename(entity.path);
      final isTempArtifact =
          name.endsWith('.part') || name.endsWith('.installing.sqlite');
      if (!isTempArtifact) continue;

      final isActive = _cancelTokens.keys.any(
        (String activeId) => name.startsWith('$activeId-'),
      );
      if (isActive) continue;

      final stat = entity.statSync();
      if (stat.modified.isAfter(cutoff)) continue;

      final size = stat.size;
      _safeDeleteFile(entity);
      removedFiles++;
      freedBytes += size;
    }

    return (removedFiles: removedFiles, freedBytes: freedBytes);
  }

  void _safeDeleteFile(File file) {
    try {
      if (file.existsSync()) {
        file.deleteSync();
      }
    } catch (_) {
      // Best-effort cleanup.
    }
  }
}
