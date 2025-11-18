import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/supabase_config.dart';

import 'firebase_options.dart';
import 'ui/auth/sign_in_screen.dart';
import 'ui/restaurants/restaurant_list_screen.dart';
import 'services/fcm_service.dart';

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {}

/// Seed dữ liệu mẫu
Future<void> _seedRestaurantsIfEmpty() async {
  final db = FirebaseFirestore.instance;
  final snap = await db.collection('restaurants').limit(1).get();
  if (snap.docs.isNotEmpty) return;

  final sample = [
    {
      'name': 'Nhà hàng Sakura',
      'photoUrl': 'https://picsum.photos/seed/sakura/640/360',
      'avgRating': 0.0,
    },
    {
      'name': 'Bún Chả Hà Nội',
      'photoUrl': 'https://picsum.photos/seed/buncha/640/360',
      'avgRating': 0.0,
    },
    {
      'name': 'Pizza TinhJ',
      'photoUrl': 'https://picsum.photos/seed/pizza/640/360',
      'avgRating': 0.0,
    },
  ];

  final batch = db.batch();
  for (final r in sample) {
    final ref = db.collection('restaurants').doc();
    batch.set(ref, r);
  }
  await batch.commit();

  // tạo review mẫu
  final first = await db.collection('restaurants').limit(1).get();
  if (first.docs.isNotEmpty) {
    await db
        .collection('restaurants')
        .doc(first.docs.first.id)
        .collection('reviews')
        .add({
      'userId': 'seed-user',
      'content': 'Món ăn ngon, phục vụ nhiệt tình!',
      'rating': 5,
      'imageUrl': null,
      'createdAt': DateTime.now().toIso8601String(),
    });
  }

  final all = await db.collection('restaurants').get();
  for (final d in all.docs) {
    final reviews = await db
        .collection('restaurants')
        .doc(d.id)
        .collection('reviews')
        .get();

    if (reviews.docs.isNotEmpty) {
      final ratings =
          reviews.docs.map((e) => (e['rating'] as num).toDouble()).toList();
      final avg = ratings.reduce((a, b) => a + b) / ratings.length;
      await db
          .collection('restaurants')
          .doc(d.id)
          .update({'avgRating': double.parse(avg.toStringAsFixed(1))});
    }
  }

  print('✅ Seed restaurant sample done.');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 🔥 1) Init Supabase trước (để upload ảnh)
  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );

  // 🔥 2) Init Firebase
  try {
    final opts = DefaultFirebaseOptions.currentPlatform;
    final isPlaceholder = (opts.projectId.contains('REPLACE_ME')) ||
        (opts.apiKey.contains('REPLACE_ME')) ||
        ((opts.storageBucket ?? '').contains('REPLACE_ME'));

    if (isPlaceholder) {
      await Firebase.initializeApp();
    } else {
      await Firebase.initializeApp(options: opts);
    }
  } catch (_) {
    await Firebase.initializeApp();
  }

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  await FcmService.instance.init();

  // Seed dữ liệu mẫu
  await _seedRestaurantsIfEmpty();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Đánh giá Nhà hàng',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.orange),
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      home: const RestaurantListScreen(),
      routes: {
        SignInScreen.routeName: (_) => const SignInScreen(),
      },
    );
  }
}
