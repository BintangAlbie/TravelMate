import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_constants.dart';

class BudgetModel {
  const BudgetModel({
    required this.id,
    required this.tripId,
    required this.userId,
    required this.category,
    required this.estimatedAmount,
    required this.actualAmount,
    required this.description,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String tripId;
  final String userId;
  final BudgetCategory category;
  final double estimatedAmount;
  final double actualAmount;
  final String description;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory BudgetModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return BudgetModel(
      id: (data['id'] as String?) ?? doc.id,
      tripId: (data['tripId'] as String?) ?? '',
      userId: (data['userId'] as String?) ?? '',
      category: BudgetCategory.fromValue(data['category'] as String?),
      estimatedAmount: ((data['estimatedAmount'] as num?) ?? 0).toDouble(),
      actualAmount: ((data['actualAmount'] as num?) ?? 0).toDouble(),
      description: (data['description'] as String?) ?? '',
      createdAt: _parseTimestamp(data['createdAt']),
      updatedAt: _parseTimestamp(data['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tripId': tripId,
      'userId': userId,
      'category': category.value,
      'estimatedAmount': estimatedAmount,
      'actualAmount': actualAmount,
      'description': description,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  static DateTime _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    return DateTime.now();
  }
}
