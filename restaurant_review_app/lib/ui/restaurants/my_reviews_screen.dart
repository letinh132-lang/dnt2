import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MyReviewsScreen extends StatefulWidget {
  const MyReviewsScreen({super.key});

  @override
  State<MyReviewsScreen> createState() => _MyReviewsScreenState();
}

class _MyReviewsScreenState extends State<MyReviewsScreen> {
  List<Map<String, dynamic>> _allReviews = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadReviews();
  }

  Future<void> _loadReviews() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _loading = true);

    try {
      final restaurants =
          await FirebaseFirestore.instance.collection('restaurants').get();

      final List<Map<String, dynamic>> allReviews = [];

      for (final restaurantDoc in restaurants.docs) {
        final reviewsSnap = await FirebaseFirestore.instance
            .collection('restaurants')
            .doc(restaurantDoc.id)
            .collection('reviews')
            .where('userId', isEqualTo: user.uid)
            .get();

        for (final reviewDoc in reviewsSnap.docs) {
          allReviews.add({
            'restaurantId': restaurantDoc.id,
            'restaurantName': restaurantDoc['name'] ?? 'Nhà hàng',
            'restaurantPhoto': restaurantDoc['photoUrl'],
            'reviewId': reviewDoc.id,
            'review': reviewDoc.data(),
          });
        }
      }

      // Hàm parse thời gian an toàn
      DateTime? _parse(dynamic v) {
        if (v == null) return null;
        if (v is Timestamp) return v.toDate();
        if (v is DateTime) return v;
        if (v is String) {
          try {
            return DateTime.parse(v);
          } catch (_) {
            return null;
          }
        }
        return null;
      }

      // Sắp xếp theo thời gian
      allReviews.sort((a, b) {
        final dateA = _parse(a['review']['createdAt']);
        final dateB = _parse(b['review']['createdAt']);
        if (dateA == null || dateB == null) return 0;
        return dateB.compareTo(dateA);
      });

      setState(() {
        _allReviews = allReviews;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Đánh giá của tôi')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.login, size: 80, color: Colors.grey[300]),
              const SizedBox(height: 16),
              const Text('Vui lòng đăng nhập để xem đánh giá của bạn'),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Đánh giá của tôi'),
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.orange.shade400, Colors.deepOrange.shade600],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _allReviews.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.rate_review_outlined,
                          size: 100, color: Colors.grey[300]),
                      const SizedBox(height: 24),
                      Text(
                        'Bạn chưa có đánh giá nào',
                        style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Hãy bắt đầu đánh giá nhà hàng!',
                        style: TextStyle(color: Colors.grey[500]),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadReviews,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _allReviews.length,
                    itemBuilder: (context, index) {
                      final reviewData = _allReviews[index];
                      final review =
                          reviewData['review'] as Map<String, dynamic>;

                      final restaurantId = reviewData['restaurantId'] as String;
                      final restaurantName =
                          reviewData['restaurantName'] as String;

                      final restaurantPhotoRaw = reviewData['restaurantPhoto'];
                      final String? restaurantPhoto =
                          (restaurantPhotoRaw is String &&
                                  restaurantPhotoRaw.trim().isNotEmpty)
                              ? restaurantPhotoRaw
                              : null;

                      final reviewId = reviewData['reviewId'];

                      // --- Fix createdAt nhận mọi kiểu ---
                      final createdAtFormatted =
                          _formatDateSafe(review['createdAt']);

                      final rating = (review['rating'] is num)
                          ? (review['rating'] as num).toInt()
                          : 0;

                      final String? imageUrl = (review['imageUrl'] is String &&
                              (review['imageUrl'] as String).trim().isNotEmpty)
                          ? review['imageUrl']
                          : null;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Restaurant header
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [Colors.orange.shade50, Colors.white],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(16),
                                  topRight: Radius.circular(16),
                                ),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 24,
                                    backgroundImage: restaurantPhoto != null
                                        ? NetworkImage(restaurantPhoto)
                                        : null,
                                    child: restaurantPhoto == null
                                        ? const Icon(Icons.restaurant)
                                        : null,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          restaurantName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                        Text(
                                          createdAtFormatted,
                                          style: TextStyle(
                                            color: Colors.grey[600],
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Row(
                                    children: List.generate(
                                      5,
                                      (i) => Icon(
                                        i < rating
                                            ? Icons.star
                                            : Icons.star_border,
                                        color: Colors.amber,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Content
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    review['content'] ?? '',
                                    style: const TextStyle(fontSize: 15),
                                  ),
                                  if (imageUrl != null) ...[
                                    const SizedBox(height: 12),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.network(
                                        imageUrl,
                                        width: double.infinity,
                                        height: 180,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => Container(
                                          height: 180,
                                          color: Colors.grey[200],
                                          child: const Icon(Icons.broken_image),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }

  /// FIX — format mọi kiểu Timestamp / String / DateTime
  String _formatDateSafe(dynamic value) {
    try {
      DateTime? date;
      if (value is Timestamp) date = value.toDate();
      if (value is DateTime) date = value;
      if (value is String) {
        try {
          date = DateTime.parse(value);
        } catch (_) {}
      }

      date ??= DateTime.now();

      final now = DateTime.now();
      final diff = now.difference(date);

      if (diff.inMinutes < 1) return "Vừa xong";
      if (diff.inHours < 1) return "${diff.inMinutes} phút trước";
      if (diff.inDays < 1) return "${diff.inHours} giờ trước";
      if (diff.inDays < 7) return "${diff.inDays} ngày trước";

      return "${date.day}/${date.month}/${date.year}";
    } catch (_) {
      return "Vừa xong";
    }
  }
}
