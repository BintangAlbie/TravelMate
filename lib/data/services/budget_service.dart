import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/config/firebase_bootstrap.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/firestore_paths.dart';
import '../../core/errors/app_exception.dart';
import '../models/budget_model.dart';

class BudgetService {
  FirebaseFirestore get _db {
    if (!FirebaseBootstrap.isInitialized) {
      throw const AppException('Firebase belum terhubung.');
    }
    return FirebaseFirestore.instance;
  }

  CollectionReference<Map<String, dynamic>> get _budgets =>
      _db.collection(FirestorePaths.budgets);

  Stream<List<BudgetModel>> watchBudgets({
    required String tripId,
    required String userId,
  }) {
    if (!FirebaseBootstrap.isInitialized) {
      return Stream<List<BudgetModel>>.value(const []);
    }
    return _budgets
        .where('tripId', isEqualTo: tripId)
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
      final items = snap.docs.map(BudgetModel.fromDoc).toList();
      items.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return items;
    });
  }

  Future<void> createBudget({
    required String tripId,
    required String userId,
    required BudgetCategory category,
    required double estimatedAmount,
    required String description,
  }) async {
    try {
      final doc = _budgets.doc();
      final now = DateTime.now();
      final model = BudgetModel(
        id: doc.id,
        tripId: tripId,
        userId: userId,
        category: category,
        estimatedAmount: estimatedAmount,
        actualAmount: 0,
        description: description.trim(),
        createdAt: now,
        updatedAt: now,
      );
      await doc.set(model.toMap());
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  Future<void> updateBudget({
    required String budgetId,
    required BudgetCategory category,
    required double estimatedAmount,
    required String description,
  }) async {
    try {
      await _budgets.doc(budgetId).update({
        'category': category.value,
        'estimatedAmount': estimatedAmount,
        'description': description.trim(),
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  Future<void> deleteBudget(String budgetId) async {
    try {
      await _budgets.doc(budgetId).delete();
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }
}
