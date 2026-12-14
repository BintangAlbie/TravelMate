import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_constants.dart';

class ExpenseModel {
  const ExpenseModel({
    required this.id,
    required this.tripId,
    required this.userId,
    required this.description,
    required this.amount,
    required this.expenseDate,
    required this.category,
    required this.createdAt,
    required this.updatedAt,
    this.budgetId,
  });

  final String id;
  final String tripId;
  final String userId;
  final String? budgetId;
  final String description;
  final double amount;
  final DateTime expenseDate;
  final BudgetCategory category;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory ExpenseModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return ExpenseModel(
      id: (data['id'] as String?) ?? doc.id,
      tripId: (data['tripId'] as String?) ?? '',
      userId: (data['userId'] as String?) ?? '',
      budgetId: data['budgetId'] as String?,
      description: (data['description'] as String?) ?? '',
      amount: ((data['amount'] as num?) ?? 0).toDouble(),
      expenseDate: _parseTimestamp(data['expenseDate']),
      category: BudgetCategory.fromValue(data['category'] as String?),
      createdAt: _parseTimestamp(data['createdAt']),
      updatedAt: _parseTimestamp(data['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tripId': tripId,
      'userId': userId,
      'budgetId': budgetId,
      'description': description,
      'amount': amount,
      'expenseDate': Timestamp.fromDate(expenseDate),
      'category': category.value,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  static DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    return DateTime.now();
  }
}
