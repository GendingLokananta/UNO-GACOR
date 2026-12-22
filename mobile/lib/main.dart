import 'package:flutter/material.dart';

import 'game_controller.dart';
import 'game_screen.dart';
import 'menu_screens.dart';
import 'music_manager.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = GameController();
  await controller.initialize();
  final music = MusicManager(controller);
  await music.initialize();
  runApp(UnoPartyApp(controller: controller, music: music));
}

class UnoPartyApp extends StatelessWidget {
  const UnoPartyApp({super.key, required this.controller, required this.music});
  final GameController controller;
  final MusicManager music;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UNO Gacor',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bgColor,
        colorScheme: ColorScheme.fromSeed(seedColor: yellow, brightness: Brightness.dark),
        fontFamily: bodyFont,
        useMaterial3: true,
      ),
      home: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final current = controller.state;
          if (current == null) return HomeScreen(controller: controller, music: music);
          final room = GameController.mapData(current['room']);
          if (room['status'] == 'lobby') return LobbyScreen(controller: controller, music: music);
          return GameScreen(controller: controller, music: music);
        },
      ),
    );
  }
}
