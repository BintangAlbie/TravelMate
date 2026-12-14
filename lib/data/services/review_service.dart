import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/config/firebase_bootstrap.dart';
import '../../core/constants/firestore_paths.dart';
import '../../core/errors/app_exception.dart';
import '../models/review_model.dart';

class ReviewService {
  FirebaseFirestore get _db {
    if (!FirebaseBootstrap.isInitialized) {
      throw const AppException('Firebase belum terhubung.');
    }
    return FirebaseFirestore.instance;
  }

  CollectionReference<Map<String, dynamic>> get _reviews =>
      _db.collection(FirestorePaths.reviews);

  Stream<List<ReviewModel>> watchReviewsForDestination(String destinationId) {
    if (!FirebaseBootstrap.isInitialized) {
      return Stream<List<ReviewModel>>.value(const []);
    }
    return _reviews
        .where('destinationId', isEqualTo: destinationId)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(ReviewModel.fromDoc).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<List<ReviewModel>> watchAllReviewsForAdmin() {
    if (!FirebaseBootstrap.isInitialized) {
      return Stream<List<ReviewModel>>.value(const []);
    }
    return _reviews
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(ReviewModel.fromDoc).toList());
  }

  Future<void> addReview({
    required String userId,
    required String userName,
    required String destinationId,
    required double rating,
    required String comment,
  }) async {
    try {
      final doc = _reviews.doc();
      final now = DateTime.now();
      final review = ReviewModel(
        id: doc.id,
        userId: userId,
        userName: userName.trim(),
        destinationId: destinationId,
        rating: rating,
        comment: comment.trim(),
        createdAt: now,
        updatedAt: now,
      );
      await doc.set(review.toMap());
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  Future<void> deleteReview(String reviewId) async {
    try {
      await _reviews.doc(reviewId).delete();
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }
}
