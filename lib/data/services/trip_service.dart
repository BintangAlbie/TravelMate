import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/config/firebase_bootstrap.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/firestore_paths.dart';
import '../../core/errors/app_exception.dart';
import '../models/trip_destination_model.dart';
import '../models/trip_model.dart';

class TripService {
  FirebaseFirestore get _db {
    if (!FirebaseBootstrap.isInitialized) {
      throw const AppException('Firebase belum terhubung.');
    }
    return FirebaseFirestore.instance;
  }

  CollectionReference<Map<String, dynamic>> get _trips =>
      _db.collection(FirestorePaths.trips);

  Stream<List<TripModel>> watchUserTrips(String userId) {
    if (!FirebaseBootstrap.isInitialized) {
      return Stream<List<TripModel>>.value(const []);
    }
    return _trips
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(TripModel.fromDoc).toList();
      list.sort((a, b) => b.startDate.compareTo(a.startDate));
      return list;
    });
  }

  Stream<List<TripModel>> watchAllTripsForAdmin() {
    if (!FirebaseBootstrap.isInitialized) {
      return Stream<List<TripModel>>.value(const []);
    }
    return _trips
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(TripModel.fromDoc).toList());
  }

  Future<String> createTrip({
    required String userId,
    required String tripName,
    required DateTime startDate,
    required DateTime endDate,
    required int participantCount,
    required double budget,
    required TripStatus status,
    required String notes,
  }) async {
    try {
      final doc = _trips.doc();
      final now = DateTime.now();
      final trip = TripModel(
        id: doc.id,
        userId: userId,
        tripName: tripName.trim(),
        startDate: startDate,
        endDate: endDate,
        participantCount: participantCount,
        budget: budget,
        status: status,
        notes: notes.trim(),
        createdAt: now,
        updatedAt: now,
      );
      await doc.set(trip.toMap());
      return doc.id;
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  Future<void> updateTrip({
    required String tripId,
    required String tripName,
    required DateTime startDate,
    required DateTime endDate,
    required int participantCount,
    required double budget,
    required TripStatus status,
    required String notes,
  }) async {
    try {
      await _trips.doc(tripId).update({
        'tripName': tripName.trim(),
        'startDate': Timestamp.fromDate(startDate),
        'endDate': Timestamp.fromDate(endDate),
        'participantCount': participantCount,
        'budget': budget,
        'status': status.value,
        'notes': notes.trim(),
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  /// Menghapus trip beserta subkoleksi itinerary, budgets, dan expenses secara batch.
  Future<void> deleteTripCascade({
    required String tripId,
    required String userId,
  }) async {
    try {
      final batch = _db.batch();
      final itinerarySnap = await _trips
          .doc(tripId)
          .collection(FirestorePaths.tripDestinationsSubcollection)
          .get();
      for (final doc in itinerarySnap.docs) {
        batch.delete(doc.reference);
      }

      final budgetsSnap = await _db
          .collection(FirestorePaths.budgets)
          .where('tripId', isEqualTo: tripId)
          .where('userId', isEqualTo: userId)
          .get();
      for (final doc in budgetsSnap.docs) {
        batch.delete(doc.reference);
      }

      final expensesSnap = await _db
          .collection(FirestorePaths.expenses)
          .where('tripId', isEqualTo: tripId)
          .where('userId', isEqualTo: userId)
          .get();
      for (final doc in expensesSnap.docs) {
        batch.delete(doc.reference);
      }

      batch.delete(_trips.doc(tripId));
      await batch.commit();
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  Stream<List<TripDestinationModel>> watchItinerary(String tripId) {
    if (!FirebaseBootstrap.isInitialized) {
      return Stream<List<TripDestinationModel>>.value(const []);
    }
    return _trips
        .doc(tripId)
        .collection(FirestorePaths.tripDestinationsSubcollection)
        .orderBy('visitOrder')
        .snapshots()
        .map((snap) => snap.docs.map(TripDestinationModel.fromDoc).toList());
  }

  Future<void> addItineraryItem({
    required String tripId,
    required String destinationId,
    required DateTime visitDate,
    required String startTime,
    required String endTime,
    required int visitOrder,
    required int durationMinutes,
    required String notes,
  }) async {
    try {
      final col = _trips
          .doc(tripId)
          .collection(FirestorePaths.tripDestinationsSubcollection);
      final doc = col.doc();
      final item = TripDestinationModel(
        id: doc.id,
        destinationId: destinationId,
        visitDate: visitDate,
        startTime: startTime,
        endTime: endTime,
        visitOrder: visitOrder,
        durationMinutes: durationMinutes,
        notes: notes.trim(),
        createdAt: DateTime.now(),
      );
      await doc.set(item.toMap());
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  Future<void> deleteItineraryItem({
    required String tripId,
    required String itemId,
  }) async {
    try {
      await _trips
          .doc(tripId)
          .collection(FirestorePaths.tripDestinationsSubcollection)
          .doc(itemId)
          .delete();
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  /// Memperbarui urutan `visitOrder` secara atomik menggunakan WriteBatch.
  Future<void> reorderItinerary({
    required String tripId,
    required List<TripDestinationModel> orderedItems,
  }) async {
    try {
      final batch = _db.batch();
      final col = _trips
          .doc(tripId)
          .collection(FirestorePaths.tripDestinationsSubcollection);
      for (var i = 0; i < orderedItems.length; i++) {
        batch.update(col.doc(orderedItems[i].id), {'visitOrder': i + 1});
      }
      await batch.commit();
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }
}
