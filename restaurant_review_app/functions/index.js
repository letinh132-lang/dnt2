const functions = require('firebase-functions');
const admin = require('firebase-admin');

// Khởi tạo Firebase Admin SDK
admin.initializeApp();

/**
 * Cloud Function tự động tính toán điểm trung bình (avgRating)
 * cho mỗi nhà hàng khi có đánh giá mới / sửa / xóa.
 *
 * Trigger: restaurants/{restaurantId}/reviews/{reviewId}
 */
exports.recalculateRestaurantRating = functions.firestore
  .document('restaurants/{restaurantId}/reviews/{reviewId}')
  .onWrite(async (change, context) => {
    const restaurantId = context.params.restaurantId;
    const db = admin.firestore();

    const reviewsSnap = await db
      .collection('restaurants')
      .doc(restaurantId)
      .collection('reviews')
      .get();

    if (reviewsSnap.empty) {
      // Nếu không còn review nào thì đặt avgRating = 0
      await db.collection('restaurants').doc(restaurantId).update({
        avgRating: 0,
      });
      return null;
    }

    const ratings = reviewsSnap.docs.map(doc => {
      const data = doc.data();
      return typeof data.rating === 'number' ? data.rating : 0;
    });

    const sum = ratings.reduce((a, b) => a + b, 0);
    const avg = ratings.length ? sum / ratings.length : 0;

    // Làm tròn 1 chữ số thập phân
    const rounded = Math.round(avg * 10) / 10;

    await db.collection('restaurants').doc(restaurantId).update({
      avgRating: rounded,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    console.log(`Updated avgRating for restaurant ${restaurantId} = ${rounded}`);
    return null;
  });

/**
 * Cloud Function gửi FCM tới topic `new_reviews`
 * khi có review mới được thêm cho một nhà hàng.
 */
exports.sendNewReviewNotification = functions.firestore
  .document('restaurants/{restaurantId}/reviews/{reviewId}')
  .onCreate(async (snap, context) => {
    const restaurantId = context.params.restaurantId;
    const data = snap.data();

    const rating = data.rating || 0;
    const content = data.content || '';

    const db = admin.firestore();
    const restaurantDoc = await db.collection('restaurants').doc(restaurantId).get();
    const restaurantName = restaurantDoc.exists
      ? restaurantDoc.data().name || 'Nhà hàng'
      : 'Nhà hàng';

    const message = {
      notification: {
        title: `⭐ Đánh giá mới (${rating}/5)`,
        body: `${restaurantName}: ${content.substring(0, 60)}${content.length > 60 ? '…' : ''}`,
      },
      data: {
        restaurantId,
        rating: String(rating),
      },
      topic: 'new_reviews',
    };

    try {
      const res = await admin.messaging().send(message);
      console.log('FCM sent:', res);
    } catch (err) {
      console.error('FCM error:', err);
    }

    return null;
  });
