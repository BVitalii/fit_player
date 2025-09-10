import 'package:flutter/material.dart';
import '../services/downloads_service.dart';
import 'pdf_viewer_screen.dart';
import 'video_player_screen.dart';
import 'audio_player_screen.dart';

class ProgramFilesScreen extends StatefulWidget {
  final String programTitle;
  final List<LocalFileInfo> files;

  const ProgramFilesScreen({
    super.key,
    required this.programTitle,
    required this.files,
  });

  @override
  State<ProgramFilesScreen> createState() => _ProgramFilesScreenState();
}

class _ProgramFilesScreenState extends State<ProgramFilesScreen> {
  late final DownloadsService _svc;
  late List<LocalFileInfo> _files;

  @override
  void initState() {
    super.initState();
    _svc = DownloadsService.instance;
    _files = widget.files;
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
      setState(() {
        _files = _files.where((file) => file.path != f.path).toList();
      });
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Удалено: ${f.name}')));
    }
  }

  IconData _getFileIcon(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.pdf')) return Icons.picture_as_pdf;
    if (lower.endsWith('.mp4') ||
        lower.endsWith('.mov') ||
        lower.endsWith('.mkv'))
      return Icons.video_file;
    if (lower.endsWith('.mp3') ||
        lower.endsWith('.m4a') ||
        lower.endsWith('.aac') ||
        lower.endsWith('.wav') ||
        lower.endsWith('.ogg'))
      return Icons.audio_file;
    return Icons.insert_drive_file;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.programTitle)),
      body:
          _files.isEmpty
              ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.download, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text('Пока нет загруженных файлов'),
                  ],
                ),
              )
              : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: _files.length,
                itemBuilder: (context, index) {
                  final file = _files[index];
                  return Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      leading: Icon(
                        _getFileIcon(file.name),
                        color: Colors.blue,
                      ),
                      title: Text(
                        file.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                      subtitle: Text(
                        '${file.sizeHuman} • ${file.modifiedHuman}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      onTap: () => _open(file),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                        ),
                        onPressed: () => _delete(file),
                      ),
                    ),
                  );
                },
              ),
    );
  }
}
