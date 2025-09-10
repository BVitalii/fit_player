import 'dart:io';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Добавляем импорт

class LocalFileInfo {
  final String name;
  final String path;
  final int size;
  final DateTime modified;
  final String? programTitle;
  final String? episodeNumber;

  const LocalFileInfo({
    required this.name,
    required this.path,
    required this.size,
    required this.modified,
    this.programTitle,
    this.episodeNumber,
  });

  String get sizeHuman {
    if (size < 1024) return '$size B';
    final kb = size / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
    final mb = kb / 1024;
    if (mb < 1024) return '${mb.toStringAsFixed(1)} MB';
    final gb = mb / 1024;
    return '${gb.toStringAsFixed(1)} GB';
  }

  String get modifiedHuman => DateFormat('dd.MM.yyyy HH:mm').format(modified);
}

class DownloadsService {
  DownloadsService._();
  static final DownloadsService instance = DownloadsService._();

  Future<Directory> _downloadsDir() async {
    final appDir = await getApplicationDocumentsDirectory();
    final dir = Directory('${appDir.path}/downloads');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<String> pathForFile(String fileName) async {
    final dir = await _downloadsDir();
    return '${dir.path}/$fileName';
  }

  Future<File> saveBytes(String fileName, List<int> bytes) async {
    final path = await pathForFile(fileName);
    final f = File(path);
    return f.writeAsBytes(bytes, flush: true);
  }

  Future<File> saveBytesWithMeta(
    String fileName,
    List<int> bytes, {
    String? programTitle,
    String? episodeNumber,
  }) async {
    final file = await saveBytes(fileName, bytes);
    try {
      final meta = {
        if (programTitle != null) 'programTitle': programTitle,
        if (episodeNumber != null) 'episodeNumber': episodeNumber,
      };
      if (meta.isNotEmpty) {
        final metaFile = File('${file.path}.meta.json');
        await metaFile.writeAsString(
          '{' +
              (programTitle != null ? '"programTitle":"$programTitle"' : '') +
              ((programTitle != null && episodeNumber != null) ? ',' : '') +
              (episodeNumber != null
                  ? '"episodeNumber":"$episodeNumber"'
                  : '') +
              '}',
          flush: true,
        );
      }
    } catch (_) {}
    return file;
  }

  Future<List<LocalFileInfo>> list() async {
    final dir = await _downloadsDir();
    final entries = await dir.list().toList();

    final files = <LocalFileInfo>[];
    for (final e in entries) {
      if (e is File) {
        if (e.path.endsWith('.meta.json')) continue;
        final stat = await e.stat();
        String? program;
        String? episode;
        try {
          final metaFile = File('${e.path}.meta.json');
          if (await metaFile.exists()) {
            final content = await metaFile.readAsString();
            final programMatch = RegExp(
              '"programTitle"\s*:\s*"([^"]*)"',
            ).firstMatch(content);
            final episodeMatch = RegExp(
              '"episodeNumber"\s*:\s*"([^"]*)"',
            ).firstMatch(content);
            program = programMatch?.group(1);
            episode = episodeMatch?.group(1);
          }
        } catch (_) {}
        files.add(
          LocalFileInfo(
            name:
                e.uri.pathSegments.isNotEmpty
                    ? e.uri.pathSegments.last
                    : e.path.split('/').last,
            path: e.path,
            size: stat.size,
            modified: stat.modified,
            programTitle: program,
            episodeNumber: episode,
          ),
        );
      }
    }

    files.sort((a, b) => b.modified.compareTo(a.modified));
    return files;
  }

  Future<void> delete(LocalFileInfo f) async {
    final file = File(f.path);
    if (await file.exists()) {
      await file.delete();
    }
    // Также удаляем метафайл, если он существует
    final metaFile = File('${f.path}.meta.json');
    if (await metaFile.exists()) {
      await metaFile.delete();
    }
  }

  Future<void> deleteAll() async {
    final dir = await _downloadsDir();

    if (await dir.exists()) {
      // Удаляем все файлы в папке downloads
      final entries = await dir.list().toList();
      for (final entry in entries) {
        if (entry is File) {
          await entry.delete();
        }
      }
    }
  }

  Future<void> open(LocalFileInfo f) async {
    await OpenFilex.open(f.path);
  }
}
