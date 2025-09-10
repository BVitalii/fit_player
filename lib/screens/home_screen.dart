import 'package:flutter/material.dart';
import '../models/disk_resource.dart';
import '../services/yandex_disk_api.dart';
import 'package:http/http.dart' as http;
import '../services/downloads_service.dart';
import 'pdf_viewer_screen.dart';
import 'video_player_screen.dart';
import 'audio_player_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<DiskResource> _files = [];
  String? _errorMessage;
  String _currentPath = 'disk:/LM/';
  List<String> _pathStack = [];

  static const _debugToken =
      'y0__xD38uWWARienjgg3unRuRN1P24dtXS1yJ-GXDCTtx97tGBCaQ';

  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (_debugToken.isNotEmpty) {
      YandexDiskAPI.shared.configure(_debugToken);
      _loadFiles();
    } else {
      _errorMessage = 'Токен не указан';
    }
  }

  Future<void> _loadFiles() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
      _files = [];
    });

    try {
      final list = await YandexDiskAPI.shared.fetchFiles(path: _currentPath);

      // Фильтруем файлы, показываем только папку LM и ее содержимое
      final filteredList =
          list.where((file) {
            // Показываем все файлы внутри LM
            if (_currentPath.startsWith('disk:/LM/')) {
              return true;
            }
            // В корне показываем только папку LM
            return file.name == 'LM' && file.type == 'dir';
          }).toList();

      setState(() {
        _files = filteredList;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Ошибка: $e';
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  void _openFolder(DiskResource folder) {
    // Разрешаем переход только внутри папки LM
    if (folder.path.startsWith('disk:/LM/') || folder.name == 'LM') {
      setState(() {
        _pathStack.add(_currentPath);
        _currentPath = folder.path;
      });
      _loadFiles();
    }
  }

  void _goBack() {
    setState(() {
      if (_pathStack.isNotEmpty) {
        _currentPath = _pathStack.removeLast();
        // Не позволяем выйти за пределы папки LM
        if (!_currentPath.startsWith('disk:/LM/') &&
            _currentPath != 'disk:/LM/') {
          _currentPath = 'disk:/LM/';
        }
      } else {
        _currentPath = 'disk:/LM/';
      }
    });
    _loadFiles();
  }

  String _getFolderName() {
    if (_currentPath == 'disk:/LM/') {
      return 'LM';
    }

    // Извлекаем последнюю часть пути - название текущей папки
    final pathParts = _currentPath.split('/');

    // Убираем пустые элементы и 'disk:', 'LM'
    final cleanParts =
        pathParts
            .where((part) => part.isNotEmpty && part != 'disk:' && part != 'LM')
            .toList();

    if (cleanParts.isEmpty) {
      return 'LM';
    }

    // Берем последнюю часть пути - название текущей папки
    return cleanParts.last;
  }

  String _mb(int bytes) => (bytes / 1048576).toStringAsFixed(0);

  bool _isAudioFile(String fileName) {
    final lower = fileName.toLowerCase();
    return lower.endsWith('.mp3') ||
        lower.endsWith('.m4a') ||
        lower.endsWith('.aac') ||
        lower.endsWith('.wav') ||
        lower.endsWith('.ogg');
  }

  bool _isVideoFile(String fileName) {
    final lower = fileName.toLowerCase();
    return lower.endsWith('.mp4') ||
        lower.endsWith('.mov') ||
        lower.endsWith('.mkv');
  }

  bool _isPdfFile(String fileName) {
    return fileName.toLowerCase().endsWith('.pdf');
  }

  Future<void> _downloadAndOpen(DiskResource file) async {
    try {
      final url = await YandexDiskAPI.shared.getDownloadUrl(path: file.path);
      final resp = await http.get(url);
      if (resp.statusCode < 200 || resp.statusCode > 299) {
        throw Exception('Download failed: ${resp.statusCode}');
      }

      String? programTitle;
      String? episodeNumber;
      final name = file.name;
      final epRegex = RegExp(r'(?:Выпуск\s+|#)(\d+)');
      final epMatch = epRegex.firstMatch(name);
      if (epMatch != null) {
        episodeNumber = epMatch.group(1);
      }
      final progRegex = RegExp(r'^([^\-]+)\s*-');
      final progMatch = progRegex.firstMatch(name);
      if (progMatch != null) {
        programTitle = progMatch.group(1)?.trim();
      }

      final local = await DownloadsService.instance.saveBytesWithMeta(
        file.name,
        resp.bodyBytes,
        programTitle: programTitle,
        episodeNumber: episodeNumber,
      );
      if (!mounted) return;

      final lower = file.name.toLowerCase();
      if (lower.endsWith('.pdf')) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PdfViewerScreen(path: local.path, title: file.name),
          ),
        );
        return;
      }
      if (_isVideoFile(file.name)) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder:
                (_) => VideoPlayerScreen(path: local.path, title: file.name),
          ),
        );
        return;
      }
      if (_isAudioFile(file.name)) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder:
                (_) => AudioPlayerScreen(
                  path: local.path,
                  title: file.name,
                  isNetwork: false,
                  audioFiles: [],
                  localPaths: [],
                  currentIndex: 0,
                  currentPath: '',
                ),
          ),
        );
        return;
      }

      await DownloadsService.instance.open(
        LocalFileInfo(
          name: file.name,
          path: local.path,
          size: local.lengthSync(),
          modified: DateTime.now(),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Ошибка скачивания: $e')));
    }
  }

  Future<void> _downloadAndOpenAudioWithPlaylist(DiskResource file) async {
    try {
      setState(() {
        _loading = true;
      });

      // Получаем все аудиофайлы в текущей папке
      final audioFiles = _files.where((f) => _isAudioFile(f.name)).toList();
      final currentIndex = audioFiles.indexWhere((f) => f.path == file.path);

      if (currentIndex == -1) {
        throw Exception('Файл не найден в списке');
      }

      // Скачиваем все треки плейлиста
      final List<String> localPaths = [];

      for (final track in audioFiles) {
        final url = await YandexDiskAPI.shared.getDownloadUrl(path: track.path);
        final resp = await http.get(url);

        if (resp.statusCode == 200) {
          final localFile = await DownloadsService.instance.saveBytesWithMeta(
            track.name,
            resp.bodyBytes,
            programTitle: null,
            episodeNumber: null,
          );
          localPaths.add(localFile.path);
        } else {
          throw Exception('Ошибка загрузки файла: ${track.name}');
        }
      }

      if (!mounted) return;

      // Открываем плеер с локальным плейлистом
      Navigator.of(context).push(
        MaterialPageRoute(
          builder:
              (_) => AudioPlayerScreen(
                path: localPaths[currentIndex],
                title: file.name,
                isNetwork: false,
                audioFiles: audioFiles,
                localPaths: localPaths,
                currentIndex: currentIndex,
                currentPath: _currentPath,
              ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Ошибка создания плейлиста: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  void _onItemTap(DiskResource file) {
    if (file.type == 'dir') {
      _openFolder(file);
    } else if (_isAudioFile(file.name)) {
      // Для аудиофайлов создаем плейлист
      _downloadAndOpenAudioWithPlaylist(file);
    } else {
      _downloadAndOpen(file);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadFiles,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 40, 20, 0),
                  child: Text(
                    _getFolderName(), // Используем только название папки
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                // Показываем кнопку "Назад" только если мы не в корне LM
                if (_pathStack.isNotEmpty || _currentPath != 'disk:/LM/')
                  Padding(
                    padding: const EdgeInsets.only(left: 20, top: 10),
                    child: TextButton.icon(
                      onPressed: _goBack,
                      icon: const Icon(Icons.chevron_left),
                      label: const Text('Назад'),
                    ),
                  ),

                if (_loading)
                  const Padding(
                    padding: EdgeInsets.only(top: 20),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  )
                else if (_files.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(
                      child: Text(
                        'Папка пуста',
                        style: TextStyle(fontSize: 16, color: Colors.grey),
                      ),
                    ),
                  )
                else
                  Column(
                    children:
                        _files.map((file) {
                          final isDir = file.type == 'dir';
                          final isAudio = _isAudioFile(file.name);
                          final isVideo = _isVideoFile(file.name);

                          return InkWell(
                            onTap: () => _onItemTap(file),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 3,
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
                                      isDir
                                          ? Icons.folder
                                          : isAudio
                                          ? Icons.audiotrack
                                          : isVideo
                                          ? Icons.video_file
                                          : _isPdfFile(file.name)
                                          ? Icons.picture_as_pdf
                                          : Icons.description,
                                      color:
                                          isDir
                                              ? Colors.amber.shade700
                                              : isAudio
                                              ? Colors.orange
                                              : isVideo
                                              ? Colors.purple
                                              : _isPdfFile(file.name)
                                              ? Colors.red
                                              : Colors.blueGrey,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        file.name,
                                        style: const TextStyle(
                                          color: Colors.black,
                                        ),
                                      ),
                                    ),
                                    if (isAudio || isVideo)
                                      const Icon(
                                        Icons.play_arrow,
                                        color: Colors.green,
                                      ),
                                    if (!isDir && !isAudio && !isVideo)
                                      IconButton(
                                        icon: const Icon(
                                          Icons.download_for_offline,
                                        ),
                                        onPressed: () => _downloadAndOpen(file),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                  ),

                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
