import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'database_services.dart';

class ProfileService extends ChangeNotifier {
  static final ProfileService instance = ProfileService._();

  ProfileService._();

  Uint8List? _profileImage;

  Uint8List? get profileImage => _profileImage;

  Future<void> initialize() async {
    _profileImage = await DatabaseService.instance.getProfileImage();
    notifyListeners();
  }

  Future<void> setProfileImage(Uint8List imageBytes) async {
    await DatabaseService.instance.saveProfileImage(imageBytes);

    _profileImage = imageBytes;
    notifyListeners();
  }

  Future<void> removeProfileImage() async {
    await DatabaseService.instance.clearProfileImage();

    _profileImage = null;
    notifyListeners();
  }
}
