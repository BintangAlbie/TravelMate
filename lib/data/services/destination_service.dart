import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../core/config/firebase_bootstrap.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/firestore_paths.dart';
import '../../core/errors/app_exception.dart';
import '../models/destination_model.dart';

class DestinationService {
  FirebaseFirestore get _db {
    if (!FirebaseBootstrap.isInitialized) {
      throw const AppException('Firebase belum terhubung.');
    }
    return FirebaseFirestore.instance;
  }

  CollectionReference<Map<String, dynamic>> get _destinations =>
      _db.collection(FirestorePaths.destinations);

  Stream<List<DestinationModel>> watchPublishedDestinations() {
    if (!FirebaseBootstrap.isInitialized) {
      return Stream<List<DestinationModel>>.value(const []);
    }
    return _destinations
        .where('status', isEqualTo: DestinationStatus.published.value)
        .snapshots()
        .map((snap) => snap.docs.map(DestinationModel.fromDoc).toList());
  }

  Stream<List<DestinationModel>> watchAllDestinationsForAdmin() {
    if (!FirebaseBootstrap.isInitialized) {
      return Stream<List<DestinationModel>>.value(const []);
    }
    return _destinations
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(DestinationModel.fromDoc).toList());
  }

  Stream<List<DestinationModel>> watchMitraDestinations(String ownerId) {
    if (!FirebaseBootstrap.isInitialized) {
      return Stream<List<DestinationModel>>.value(const []);
    }
    return _destinations
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(DestinationModel.fromDoc).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<String> createDestination({
    required String categoryId,
    required String name,
    required String description,
    required String address,
    required double latitude,
    required double longitude,
    required double ticketPrice,
    required String openingHours,
    required List<String> imageUrls,
    required List<String> facilities,
    required DestinationStatus status,
    String? ownerId,
    int dailyQuota = 100,
  }) async {
    try {
      final doc = _destinations.doc();
      final now = DateTime.now();
      final model = DestinationModel(
        id: doc.id,
        categoryId: categoryId,
        ownerId: ownerId,
        name: name.trim(),
        description: description.trim(),
        address: address.trim(),
        latitude: latitude,
        longitude: longitude,
        ticketPrice: ticketPrice,
        openingHours: openingHours.trim(),
        dailyQuota: dailyQuota,
        imageUrls: imageUrls,
        facilities: facilities,
        rating: 0,
        reviewCount: 0,
        status: status,
        createdAt: now,
        updatedAt: now,
      );
      await doc.set(model.toMap());
      return doc.id;
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  Future<void> updateDestination({
    required String id,
    required String categoryId,
    required String name,
    required String description,
    required String address,
    required double latitude,
    required double longitude,
    required double ticketPrice,
    required String openingHours,
    required List<String> imageUrls,
    required List<String> facilities,
    required DestinationStatus status,
    int dailyQuota = 100,
  }) async {
    try {
      await _destinations.doc(id).update({
        'categoryId': categoryId,
        'name': name.trim(),
        'description': description.trim(),
        'address': address.trim(),
        'latitude': latitude,
        'longitude': longitude,
        'ticketPrice': ticketPrice,
        'openingHours': openingHours.trim(),
        'dailyQuota': dailyQuota,
        'imageUrls': imageUrls,
        'facilities': facilities,
        'status': status.value,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  Future<void> updateStatus({
    required String id,
    required DestinationStatus status,
  }) async {
    try {
      await _destinations.doc(id).update({
        'status': status.value,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  Future<void> deleteDestination(String id) async {
    try {
      await _destinations.doc(id).delete();
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  Future<String> uploadDestinationImage({
    required String destinationId,
    required File file,
  }) async {
    if (!FirebaseBootstrap.isInitialized) {
      throw const AppException('Firebase belum terhubung.');
    }
    try {
      final fileName = 'img_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = FirebaseStorage.instance.ref(
        StoragePaths.destinationImage(destinationId, fileName),
      );
      await ref.putFile(file, SettableMetadata(contentType: 'image/jpeg'));
      return await ref.getDownloadURL();
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }
}
