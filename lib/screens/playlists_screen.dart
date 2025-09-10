import 'package:flutter/material.dart';
import '../services/downloads_service.dart';

class PlaylistsScreen extends StatefulWidget {
  const PlaylistsScreen({super.key});

  @override
  State<PlaylistsScreen> createState() => _PlaylistsScreenState();
}

class _PlaylistsScreenState extends State<PlaylistsScreen> {
  final _svc = DownloadsService.instance;
  final _audioExts = const {
    '.mp3',
    '.m4a',
    '.aac',
    '.wav',
    '.flac',
    '.ogg',
    '.oga',
    '.opus',
  };

  List<LocalFileInfo> _tracks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  bool _isAudio(String name) {
    final lower = name.toLowerCase();
    return _audioExts.any((ext) => lower.endsWith(ext));
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    final all = await _svc.list();
    final audio =
        all.where((f) => _isAudio(f.name)).toList()
          ..sort((a, b) => a.name.compareTo(b.name));
    if (!mounted) return;
    setState(() {
      _tracks = audio;
      _loading = false;
    });
  }

  Future<void> _play(LocalFileInfo f) async {
    await _svc.open(f);
  }

  Future<void> _delete(LocalFileInfo f) async {
    await _svc.delete(f);
    await _refresh();
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Удалено: ${f.name}')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Плейлисты'),
        actions: [
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
            tooltip: 'Обновить',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child:
            _loading
                ? const Center(child: CircularProgressIndicator())
                : _tracks.isEmpty
                ? ListView(
                  children: [
                    SizedBox(height: 200),
                    Center(child: Text('Нет аудиофайлов в загрузках')),
                  ],
                )
                : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: _tracks.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final t = _tracks[i];
                    return Material(
                      color: Colors.grey.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                      child: ListTile(
                        leading: const Icon(Icons.music_note),
                        title: Text(
                          t.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text('${t.sizeHuman} • ${t.modifiedHuman}'),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        onTap: () => _play(t),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          tooltip: 'Удалить',
                          onPressed: () => _delete(t),
                        ),
                      ),
                    );
                  },
                ),
      ),
    );
  }
}
