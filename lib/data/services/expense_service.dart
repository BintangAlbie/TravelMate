import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/config/firebase_bootstrap.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/firestore_paths.dart';
import '../../core/errors/app_exception.dart';
import '../../core/utils/formatters.dart';
import '../models/expense_model.dart';

class ExpenseService {
  FirebaseFirestore get _db {
    if (!FirebaseBootstrap.isInitialized) {
      throw const AppException('Firebase belum terhubung.');
    }
    return FirebaseFirestore.instance;
  }

  CollectionReference<Map<String, dynamic>> get _expenses =>
      _db.collection(FirestorePaths.expenses);

  CollectionReference<Map<String, dynamic>> get _budgets =>
      _db.collection(FirestorePaths.budgets);

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection(FirestorePaths.users);

  Stream<List<ExpenseModel>> watchExpenses({
    required String tripId,
    required String userId,
  }) {
    if (!FirebaseBootstrap.isInitialized) {
      return Stream<List<ExpenseModel>>.value(const []);
    }
    return _expenses
        .where('tripId', isEqualTo: tripId)
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
      final items = snap.docs.map(ExpenseModel.fromDoc).toList();
      items.sort((a, b) => b.expenseDate.compareTo(a.expenseDate));
      return items;
    });
  }

  /// Menambahkan pengeluaran, memperbarui `actualAmount` pada budget terkait,
  /// dan memotong saldo TravelMate secara atomik jika [payFromBalance] aktif.
  Future<void> createExpense({
    required String tripId,
    required String userId,
    required BudgetCategory category,
    required String description,
    required double amount,
    required DateTime expenseDate,
    String? budgetId,
    bool payFromBalance = false,
  }) async {
    try {
      final doc = _expenses.doc();
      final now = DateTime.now();
      final expense = ExpenseModel(
        id: doc.id,
        tripId: tripId,
        userId: userId,
        budgetId: budgetId,
        description: description.trim(),
        amount: amount,
        expenseDate: expenseDate,
        category: category,
        createdAt: now,
        updatedAt: now,
      );

      await _db.runTransaction((tx) async {
        // Baca dokumen terlebih dahulu sesuai aturan Firestore Transaction.
        DocumentSnapshot<Map<String, dynamic>>? userSnap;
        DocumentReference<Map<String, dynamic>>? userRef;
        if (payFromBalance) {
          userRef = _users.doc(userId);
          userSnap = await tx.get(userRef);
          final currentBalance =
              ((userSnap.data()?['balance'] as num?) ?? 0).toDouble();
          if (currentBalance < amount) {
            throw AppException(
              'Saldo TravelMate tidak mencukupi (Sisa: ${AppFormatters.currency(currentBalance)}). Silakan top-up saldo terlebih dahulu.',
            );
          }
        }

        DocumentSnapshot<Map<String, dynamic>>? budgetSnap;
        DocumentReference<Map<String, dynamic>>? budgetRef;
        if (budgetId != null && budgetId.isNotEmpty) {
          budgetRef = _budgets.doc(budgetId);
          budgetSnap = await tx.get(budgetRef);
        }

        if (payFromBalance && userRef != null && userSnap != null) {
          final currentBalance =
              ((userSnap.data()?['balance'] as num?) ?? 0).toDouble();
          tx.update(userRef, {
            'balance': currentBalance - amount,
            'updatedAt': Timestamp.fromDate(now),
          });
        }

        if (budgetRef != null && budgetSnap != null && budgetSnap.exists) {
          final currentActual =
              ((budgetSnap.data()?['actualAmount'] as num?) ?? 0).toDouble();
          tx.update(budgetRef, {
            'actualAmount': currentActual + amount,
            'updatedAt': Timestamp.fromDate(now),
          });
        }

        tx.set(doc, expense.toMap());
      });
    } on AppException {
      rethrow;
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  Future<void> updateExpense({
    required ExpenseModel previous,
    required BudgetCategory category,
    required String description,
    required double amount,
    required DateTime expenseDate,
  }) async {
    try {
      final now = DateTime.now();
      final delta = amount - previous.amount;

      await _db.runTransaction((tx) async {
        if (previous.budgetId != null &&
            previous.budgetId!.isNotEmpty &&
            delta != 0) {
          final budgetRef = _budgets.doc(previous.budgetId);
          final budgetSnap = await tx.get(budgetRef);
          if (budgetSnap.exists) {
            final currentActual =
                ((budgetSnap.data()?['actualAmount'] as num?) ?? 0).toDouble();
            final nextActual =
                (currentActual + delta) < 0 ? 0.0 : (currentActual + delta);
            tx.update(budgetRef, {
              'actualAmount': nextActual,
              'updatedAt': Timestamp.fromDate(now),
            });
          }
        }
        tx.update(_expenses.doc(previous.id), {
          'category': category.value,
          'description': description.trim(),
          'amount': amount,
          'expenseDate': Timestamp.fromDate(expenseDate),
          'updatedAt': Timestamp.fromDate(now),
        });
      });
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  Future<void> deleteExpense(ExpenseModel expense) async {
    try {
      final now = DateTime.now();
      await _db.runTransaction((tx) async {
        if (expense.budgetId != null && expense.budgetId!.isNotEmpty) {
          final budgetRef = _budgets.doc(expense.budgetId);
          final budgetSnap = await tx.get(budgetRef);
          if (budgetSnap.exists) {
            final currentActual =
                ((budgetSnap.data()?['actualAmount'] as num?) ?? 0).toDouble();
            final nextActual = (currentActual - expense.amount) < 0
                ? 0.0
                : (currentActual - expense.amount);
            tx.update(budgetRef, {
              'actualAmount': nextActual,
              'updatedAt': Timestamp.fromDate(now),
            });
          }
        }
        tx.delete(_expenses.doc(expense.id));
      });
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }
}
