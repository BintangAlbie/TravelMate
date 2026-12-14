import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/config/firebase_bootstrap.dart';
import '../../core/constants/firestore_paths.dart';
import '../../core/errors/app_exception.dart';
import '../models/category_model.dart';

class CategoryService {
  FirebaseFirestore get _db {
    if (!FirebaseBootstrap.isInitialized) {
      throw const AppException('Firebase belum terhubung.');
    }
    return FirebaseFirestore.instance;
  }

  CollectionReference<Map<String, dynamic>> get _categories =>
      _db.collection(FirestorePaths.categories);

  Stream<List<CategoryModel>> watchCategories() {
    if (!FirebaseBootstrap.isInitialized) {
      return Stream<List<CategoryModel>>.value(const []);
    }
    return _categories
        .orderBy('name')
        .snapshots()
        .map((snap) => snap.docs.map(CategoryModel.fromDoc).toList());
  }

  Future<void> createCategory({
    required String name,
    required String description,
    String? imageUrl,
  }) async {
    try {
      final doc = _categories.doc();
      final now = DateTime.now();
      final item = CategoryModel(
        id: doc.id,
        name: name.trim(),
        description: description.trim(),
        imageUrl: imageUrl?.trim().isEmpty == true ? null : imageUrl?.trim(),
        createdAt: now,
        updatedAt: now,
      );
      await doc.set(item.toMap());
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  Future<void> updateCategory({
    required String id,
    required String name,
    required String description,
    String? imageUrl,
  }) async {
    try {
      await _categories.doc(id).update({
        'name': name.trim(),
        'description': description.trim(),
        'imageUrl': imageUrl?.trim().isEmpty == true ? null : imageUrl?.trim(),
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  Future<void> deleteCategory(String id) async {
    try {
      await _categories.doc(id).delete();
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }
}
