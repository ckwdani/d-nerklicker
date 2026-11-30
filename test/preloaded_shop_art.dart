import 'package:doenerklicker/game/shop_art.dart';

ShopArt? _art;

/// Widget tests reuse decoded art without real I/O in Flutter's fake clock.
Future<ShopArt> preloadedShopArt() async => _art ??= await ShopArt.load();

void disposePreloadedShopArt() {
  _art?.dispose();
  _art = null;
}
