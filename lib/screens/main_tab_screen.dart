import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'downloads_screen.dart';
import 'playlists_screen.dart';
import '../services/downloads_service.dart';

class MainTabScreen extends StatefulWidget {
  const MainTabScreen({super.key});

  @override
  State<MainTabScreen> createState() => _MainTabScreenState();
}

class _MainTabScreenState extends State<MainTabScreen> {
  int _selectedIndex = 0;

  final List<Widget> _pages = const [
    HomeScreen(),
    DownloadsScreen(),
    PlaylistsScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
          BottomNavigationBarItem(
            icon: Icon(Icons.arrow_downward),
            label: "Загрузки",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.music_note),
            label: "Плейлисты",
          ),
        ],
      ),
    );
  }
}
