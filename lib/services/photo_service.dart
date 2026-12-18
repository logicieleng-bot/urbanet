import 'package:image_picker/image_picker.dart';

class PhotoService {
  Future<String?> prendre({bool camera = true}) async {
    final fichier = await ImagePicker().pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1280,
      imageQuality: 80,
    );
    return fichier?.path;
  }
}
