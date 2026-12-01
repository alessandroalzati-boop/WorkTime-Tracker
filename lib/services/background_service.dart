import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:palette_generator/palette_generator.dart';
import 'database_services.dart';

class BackgroundService extends ChangeNotifier {
  static final BackgroundService instance = BackgroundService._init();
  BackgroundService._init();

  Uint8List? _imageBytes;
  // Il colore dinamico che estraiamo (default verde)
  Color _dominantColor = const Color(0xFF397A65);

  Uint8List? get imageBytes => _imageBytes;
  Color get dominantColor => _dominantColor;

  Future<void> loadBackground() async {
    final image = await DatabaseService.instance.getBackgroundImage();
    if (image != null) {
      _imageBytes = image;
      await _extractColor(image);
    }
    notifyListeners();
  }

  Future<void> setBackground(Uint8List imageBytes) async {
    _imageBytes = imageBytes;
    await DatabaseService.instance.saveBackgroundImage(imageBytes);
    await _extractColor(imageBytes);
    notifyListeners();
  }

  Future<void> removeBackground() async {
    _imageBytes = null;
    _dominantColor = const Color(0xFF397A65); // Torna verde
    await DatabaseService.instance.clearBackgroundImage();
    notifyListeners();
  }

  Future<void> _extractColor(Uint8List imageBytes) async {
    try {
      final palette = await PaletteGenerator.fromImageProvider(
        MemoryImage(imageBytes),
        maximumColorCount: 20,
      );
      
      final color = palette.vibrantColor?.color ?? 
                    palette.dominantColor?.color;

      if (color != null) {
        // Scurisce il colore se è troppo chiaro, per non perdere il contrasto col bianco
        _dominantColor = color.computeLuminance() > 0.6 
            ? Color.lerp(color, Colors.black, 0.4)! 
            : color;
      }
    } catch (e) {
      debugPrint('Errore estrazione colore: $e');
    }
  }
}