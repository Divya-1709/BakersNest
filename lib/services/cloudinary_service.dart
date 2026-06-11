import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class CloudinaryService {
  static const String _cloudName = "df6hhghiq";
  static const String _uploadPreset = "bakersnest_upload";
  
  static String _getUploadUrl(String resourceType) => 
      "https://api.cloudinary.com/v1_1/$_cloudName/$resourceType/upload";

  static final ImagePicker _picker = ImagePicker();

  // ── Generic upload ────────────────────────────────────────────────────────
  static Future<String?> uploadFile(File file, {String resourceType = "image"}) async {
    try {
      final url = _getUploadUrl(resourceType);
      var request = http.MultipartRequest('POST', Uri.parse(url));
      request.fields['upload_preset'] = _uploadPreset;
      request.files.add(await http.MultipartFile.fromPath('file', file.path));

      var response = await request.send();
      if (response.statusCode == 200) {
        var responseData = await response.stream.toBytes();
        var responseString = utf8.decode(responseData);
        var jsonRes = jsonDecode(responseString);
        return jsonRes['secure_url'];
      }
      return null;
    } catch (e) {
      print("Cloudinary Upload Error: $e");
      return null;
    }
  }

  // ── Pick and Upload Image ─────────────────────────────────────────────────
  static Future<String?> pickAndUpload() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (image == null) return null;
    return uploadFile(File(image.path));
  }

  // ── Pick and Upload Video ─────────────────────────────────────────────────
  static Future<String?> pickAndUploadVideo() async {
    final XFile? video = await _picker.pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(minutes: 2),
    );
    if (video == null) return null;
    return uploadFile(File(video.path), resourceType: "video");
  }

  // ── Camera Pick and Upload ────────────────────────────────────────────────
  static Future<String?> pickFromCameraAndUpload() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 80,
    );
    if (image == null) return null;
    return uploadFile(File(image.path));
  }
}