// lib/screens/downloads_screen.dart
import 'package:flutter/material.dart';
import '../services/downloads_service.dart';
import 'pdf_viewer_screen.dart';
import 'video_player_screen.dart';
import 'audio_player_screen.dart';

class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key, this.downloads});

  final DownloadsService? downloads;

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  late final DownloadsService _svc;
  List<LocalFileInfo> _files = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _svc = widget.downloads ?? DownloadsService.instance;
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    final list = await _svc.list();
    if (!mounted) return;
    setState(() {
      _files = list;
      _loading = false;
    });
  }

  Future<void> _open(LocalFileInfo f) async {
    final lower = f.name.toLowerCase();

    if (lower.endsWith('.pdf')) {
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PdfViewerScreen(path: f.path, title: f.name),
        ),
      );
      return;
    }

    if (lower.endsWith('.mp4') ||
        lower.endsWith('.mov') ||
        lower.endsWith('.mkv')) {
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => VideoPlayerScreen(path: f.path, title: f.name),
        ),
      );
      return;
    }

    if (lower.endsWith('.mp3') ||
        lower.endsWith('.m4a') ||
        lower.endsWith('.aac') ||
        lower.endsWith('.wav') ||
        lower.endsWith('.ogg')) {
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => AudioPlayerScreen(path: f.path, title: f.name),
        ),
      );
      return;
    }

    await _svc.open(f);
  }

  Future<void> _delete(LocalFileInfo f) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Удалить файл?'),
            content: Text('Вы уверены, что хотите удалить "${f.name}"?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Отмена'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text(
                  'Удалить',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
    );

    if (confirmed == true) {
      await _svc.delete(f);
      if (!mounted) return;
      await _refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Удалено: ${f.name}')));
    }
  }

  // Группируем файлы по программам
  Map<String, List<LocalFileInfo>> _groupFilesByProgram() {
    final Map<String, List<LocalFileInfo>> programs = {};

    for (final file in _files) {
      final programName = file.programTitle ?? 'Другие файлы';

      if (!programs.containsKey(programName)) {
        programs[programName] = [];
      }
      programs[programName]!.add(file);
    }

    return programs;
  }

  String _getFileTypeIcon(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.pdf')) return 'PDF';
    if (lower.endsWith('.mp4') ||
        lower.endsWith('.mov') ||
        lower.endsWith('.mkv'))
      return 'VIDEO';
    if (lower.endsWith('.mp3') ||
        lower.endsWith('.m4a') ||
        lower.endsWith('.aac') ||
        lower.endsWith('.wav') ||
        lower.endsWith('.ogg'))
      return 'AUDIO';
    return 'FILE';
  }

  @override
  Widget build(BuildContext context) {
    final programs = _groupFilesByProgram();
    final programNames = programs.keys.toList()..sort();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Загрузки'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              if (mounted) {
                _refresh();
              }
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () {
          if (mounted) {
            return _refresh();
          }
          return Future.value();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 40, 20, 0),
                child: Text(
                  'Мои загрузки',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              if (_loading)
                const Padding(
                  padding: EdgeInsets.only(top: 20),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_files.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(Icons.download, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text('Пока нет загруженных файлов'),
                      ],
                    ),
                  ),
                )
              else
                Column(
                  children:
                      programNames.map((programName) {
                        final programFiles = programs[programName]!;
                        final isOther = programName == 'Другие файлы';

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Заголовок программы
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                              child: Text(
                                isOther ? programName : programName,
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color:
                                      isOther
                                          ? Colors.grey[600]
                                          : Colors.blue[700],
                                ),
                              ),
                            ),
                            // Файлы программы
                            ...programFiles.map(
                              (file) => Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 4,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        _getFileTypeIcon(file.name) == 'PDF'
                                            ? Icons.picture_as_pdf
                                            : _getFileTypeIcon(file.name) ==
                                                'VIDEO'
                                            ? Icons.video_file
                                            : _getFileTypeIcon(file.name) ==
                                                'AUDIO'
                                            ? Icons.audio_file
                                            : Icons.insert_drive_file,
                                        color:
                                            _getFileTypeIcon(file.name) == 'PDF'
                                                ? Colors.red
                                                : _getFileTypeIcon(file.name) ==
                                                    'VIDEO'
                                                ? Colors.purple
                                                : _getFileTypeIcon(file.name) ==
                                                    'AUDIO'
                                                ? Colors.orange
                                                : Colors.blueGrey,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              file.name,
                                              style: const TextStyle(
                                                color: Colors.black,
                                                fontWeight: FontWeight.w500,
                                              ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 4),
                                            if (file.episodeNumber != null)
                                              Text(
                                                'Выпуск ${file.episodeNumber}',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.green,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            Text(
                                              '${file.sizeHuman} • ${file.modifiedHuman}',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          IconButton(
                                            icon: const Icon(
                                              Icons.play_circle_fill,
                                              color: Colors.green,
                                            ),
                                            onPressed: () {
                                              if (mounted) {
                                                _open(file);
                                              }
                                            },
                                          ),
                                          IconButton(
                                            icon: const Icon(
                                              Icons.delete_outline,
                                              color: Colors.red,
                                            ),
                                            onPressed: () {
                                              if (mounted) {
                                                _delete(file);
                                              }
                                            },
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                ),

              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}
