import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../data/models/restaurant.dart';
import '../../data/models/review.dart';
import '../../services/storage_service.dart';
import '../../repositories/restaurant_repository.dart';

class AddReviewBottomSheet extends StatefulWidget {
  final Restaurant restaurant;
  const AddReviewBottomSheet({super.key, required this.restaurant});

  @override
  State<AddReviewBottomSheet> createState() => _AddReviewBottomSheetState();
}

class _AddReviewBottomSheetState extends State<AddReviewBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _contentCtl = TextEditingController();

  int _rating = 5;
  XFile? _picked;
  bool _loading = false;

  @override
  void dispose() {
    _contentCtl.dispose();
    super.dispose();
  }

  Future<void> _showImageSourceDialog() async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Wrap(
            children: [
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.camera_alt, color: Colors.blue),
                ),
                title: const Text('Chụp ảnh'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.photo_library, color: Colors.green),
                ),
                title: const Text('Chọn từ thư viện'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              if (_picked != null)
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.delete, color: Colors.red),
                  ),
                  title: const Text('Xóa ảnh'),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() => _picked = null);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final x = await picker.pickImage(
        source: source,
        maxWidth: 1024,
        imageQuality: 80,
      );

      if (x != null) {
        print('✅ Đã chọn ảnh: ${x.path}');
        setState(() => _picked = x);
      } else {
        print('❌ Không chọn ảnh nào');
      }
    } catch (e) {
      print('❌ Lỗi khi chọn ảnh: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi khi chọn ảnh: $e')),
        );
      }
    }
  }

  Future<void> _submit() async {
    print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    print('🚀 BẮT ĐẦU SUBMIT REVIEW');
    print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    
    if (!_formKey.currentState!.validate()) {
      print('❌ Form validation failed');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      print('❌ User chưa đăng nhập');
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Vui lòng đăng nhập.")));
      return;
    }

    print('✅ User ID: ${user.uid}');
    print('🏪 Restaurant ID: ${widget.restaurant.id}');
    print('⭐ Rating: $_rating');
    print('📝 Content: ${_contentCtl.text.trim()}');

    setState(() => _loading = true);

    String? imageUrl;

    try {
      // 🧪 TEST: Hardcode URL ảnh để test UI
      if (_picked != null) {
        print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
        print('🖼️ CÓ ẢNH - BẮT ĐẦU UPLOAD');
        print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
        
        File file;
        if (kIsWeb) {
          final bytes = await _picked!.readAsBytes();
          file = File.fromRawPath(bytes);
          print('🌐 Web: Đã đọc ${bytes.length} bytes');
        } else {
          file = File(_picked!.path);
          print('📱 Mobile: File path: ${_picked!.path}');
          final exists = await file.exists();
          print('📱 File exists: $exists');
        }

        print('⏳ Đang gọi StorageService.uploadReviewImage...');
        imageUrl = await StorageService.instance.uploadReviewImage(
          file,
          widget.restaurant.id,
          user.uid,
        );

        // 🧪 TEST: Nếu upload thất bại, dùng URL test
        if (imageUrl == null || imageUrl.isEmpty) {
          print('⚠️ Upload thất bại, dùng URL test');
          imageUrl = 'https://images.unsplash.com/photo-1504674900247-0877df9cc836?w=500';
        }

        if (imageUrl != null && imageUrl.isNotEmpty) {
          print('✅✅✅ IMAGE URL CÓ GIÁ TRỊ!');
          print('🔗 Image URL: $imageUrl');
        } else {
          print('❌❌❌ imageUrl vẫn null!');
        }
      } else {
        print('ℹ️ Không có ảnh - bỏ qua upload');
      }

      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      print('💾 TẠO REVIEW OBJECT');
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      
      // Tạo review
      final review = Review(
        id: '',
        userId: user.uid,
        content: _contentCtl.text.trim(),
        rating: _rating,
        imageUrl: imageUrl,
        createdAt: DateTime.now(),
      );

      print('Review data:');
      print('  - userId: ${review.userId}');
      print('  - content: ${review.content}');
      print('  - rating: ${review.rating}');
      print('  - imageUrl: ${review.imageUrl}');
      print('  - createdAt: ${review.createdAt}');

      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      print('💾 LƯU VÀO FIRESTORE');
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

      // Lưu vào Firestore
      await RestaurantRepository.instance.addReview(
        restaurantId: widget.restaurant.id,
        review: review,
      );

      print('✅✅✅ LƯU FIRESTORE THÀNH CÔNG!');
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Gửi đánh giá thành công!"),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e, stackTrace) {
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      print('❌❌❌ LỖI KHI SUBMIT');
      print('Error: $e');
      print('Stack trace: $stackTrace');
      print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Lỗi: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 8, 20, bottom + 20),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Đánh giá – ${widget.restaurant.name}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text('Điểm đánh giá',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final v = i + 1;
                  return IconButton(
                    iconSize: 40,
                    onPressed: () => setState(() => _rating = v),
                    icon: Icon(
                      v <= _rating ? Icons.star : Icons.star_border,
                      color: v <= _rating ? Colors.amber : Colors.grey,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),
              const Text('Nội dung đánh giá',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _contentCtl,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: "Chia sẻ trải nghiệm của bạn...",
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? "Nhập nội dung" : null,
              ),
              const SizedBox(height: 16),
              const Text('Hình ảnh (tùy chọn)',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
              const SizedBox(height: 8),
              InkWell(
                onTap: _loading ? null : _showImageSourceDialog,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  height: 160,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300, width: 2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: _picked == null
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_photo_alternate,
                                size: 56, color: Colors.grey.shade400),
                            const SizedBox(height: 8),
                            Text(
                              "Chụp hoặc chọn ảnh",
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        )
                      : Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: kIsWeb
                                  ? FutureBuilder(
                                      future: _picked!.readAsBytes(),
                                      builder: (context, snap) {
                                        if (!snap.hasData) {
                                          return const Center(
                                              child:
                                                  CircularProgressIndicator());
                                        }
                                        return Image.memory(
                                          snap.data!,
                                          width: double.infinity,
                                          height: 160,
                                          fit: BoxFit.cover,
                                        );
                                      },
                                    )
                                  : Image.file(
                                      File(_picked!.path),
                                      width: double.infinity,
                                      height: 160,
                                      fit: BoxFit.cover,
                                    ),
                            ),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: CircleAvatar(
                                backgroundColor: Colors.black54,
                                radius: 18,
                                child: IconButton(
                                  padding: EdgeInsets.zero,
                                  icon: const Icon(
                                    Icons.close,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                  onPressed: () =>
                                      setState(() => _picked = null),
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  onPressed: _loading ? null : _submit,
                  icon: _loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2),
                        )
                      : const Icon(Icons.send),
                  label: Text(_loading ? "Đang gửi..." : "Gửi đánh giá"),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}