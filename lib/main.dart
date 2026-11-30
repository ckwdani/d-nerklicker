import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'game/game_screen.dart';
import 'game/save_store.dart';
import 'game/shop_art.dart';
import 'strings/shop.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  final store = await SaveStore.open();
  runApp(DoenerklickerApp(store: store));
}

class DoenerklickerApp extends StatelessWidget {
  const DoenerklickerApp({super.key, this.store, this.preloadedArt});

  final SaveStore? store;
  final ShopArt? preloadedArt;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: ShopText.appTitle,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xFFF0A23A),
        splashFactory: InkRipple.splashFactory,
      ),
      home: GameScreen(store: store, preloadedArt: preloadedArt),
    );
  }
}
