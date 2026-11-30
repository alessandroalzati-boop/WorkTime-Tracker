import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'database_services.dart';

class BackgroundService extends ChangeNotifier {
  static final BackgroundService instance = BackgroundService._();

  BackgroundService._();

  Uint8List? _imageBytes;

  Uint8List? get imageBytes => _imageBytes;

  // Recupera lo sfondo salvato.
  Future<void> initialize() async {
    _imageBytes = await DatabaseService.instance.getBackgroundImage();

    notifyListeners();
  }

  // Salva un nuovo sfondo.
  Future<void> setBackground(Uint8List imageBytes) async {
    await DatabaseService.instance.saveBackgroundImage(imageBytes);

    _imageBytes = imageBytes;

    notifyListeners();
  }

  // Ripristina lo sfondo originale.
  Future<void> removeBackground() async {
    await DatabaseService.instance.clearBackgroundImage();

    _imageBytes = null;

    notifyListeners();
  }
}
