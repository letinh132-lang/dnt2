import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';

class StorageService {
  StorageService._();
  static final instance = StorageService._();

  final supabase = Supabase.instance.client;

  Future<String?> uploadReviewImage(
      File file, String restaurantId, String uid) async {
    try {
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      print('🔄 BẮT ĐẦU UPLOAD ẢNH LÊN SUPABASE');
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

      // Kiểm tra file tồn tại (chỉ cho mobile)
      if (!kIsWeb) {
        final exists = await file.exists();
        print('📱 File exists: $exists');
        if (!exists) {
          print('❌ File không tồn tại!');
          throw Exception("File ảnh không tồn tại");
        }
      }

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = "${restaurantId}_${uid}_$timestamp.jpg";
      final path = "reviews/$restaurantId/$fileName";

      print('📁 Bucket: REVIEWS');
      print('📁 Path: $path');
      print('📁 File name: $fileName');

      // Upload lên bucket "REVIEWS"
      if (kIsWeb) {
        print('🌐 Platform: WEB');
        final bytes = await file.readAsBytes();
        print('📦 File size: ${bytes.length} bytes');

        final response = await supabase.storage.from("REVIEWS").uploadBinary(
              path,
              bytes,
              fileOptions: const FileOptions(
                cacheControl: '3600',
                upsert: false,
              ),
            );

        print('📤 Upload response: $response');
      } else {
        print('📱 Platform: MOBILE');
        final fileSize = await file.length();
        print('📦 File size: $fileSize bytes');

        final response = await supabase.storage.from("REVIEWS").upload(
              path,
              file,
              fileOptions: const FileOptions(
                cacheControl: '3600',
                upsert: false,
              ),
            );

        print('📤 Upload response: $response');
      }

      print('✅ Upload file thành công!');

      // Lấy URL public
      print('🔗 Đang lấy public URL...');
      final publicUrl = supabase.storage.from("REVIEWS").getPublicUrl(path);

      print('✅✅✅ HOÀN THÀNH!');
      print('🔗 Public URL: $publicUrl');
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

      return publicUrl;
    } on StorageException catch (e) {
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      print("❌❌❌ SUPABASE STORAGE ERROR");
      print("Message: ${e.message}");
      print("Status Code: ${e.statusCode}");
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      return null;
    } catch (e, stackTrace) {
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      print("❌❌❌ UPLOAD ERROR");
      print("Error: $e");
      print("Stack trace: $stackTrace");
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      return null;
    }
  }
}
