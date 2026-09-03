import 'package:permission_handler/permission_handler.dart';
import 'package:photo_manager/photo_manager.dart';

class Permissions {
  static Future<bool> ensurePhotos() async {
    final ps = await PhotoManager.requestPermissionExtend();
    return ps.isAuth || ps == PermissionState.limited;
  }

  static Future<bool> ensureCamera() async {
    final s = await Permission.camera.request();
    return s.isGranted;
  }
}
