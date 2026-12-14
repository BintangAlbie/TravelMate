import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/config/firebase_bootstrap.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/firestore_paths.dart';
import '../../core/errors/app_exception.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/sc3_calculator.dart';
import '../models/booking_model.dart';
import '../models/destination_model.dart';

class BookingService {
  FirebaseFirestore get _db {
    if (!FirebaseBootstrap.isInitialized) {
      throw const AppException('Firebase belum terhubung.');
    }
    return FirebaseFirestore.instance;
  }

  CollectionReference<Map<String, dynamic>> get _bookings =>
      _db.collection(FirestorePaths.bookings);

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection(FirestorePaths.users);

  Stream<List<BookingModel>> watchUserBookings(String userId) {
    if (!FirebaseBootstrap.isInitialized) {
      return Stream<List<BookingModel>>.value(const []);
    }
    return _bookings
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(BookingModel.fromDoc).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<List<BookingModel>> watchMitraBookings(String mitraId) {
    if (!FirebaseBootstrap.isInitialized) {
      return Stream<List<BookingModel>>.value(const []);
    }
    return _bookings
        .where('mitraId', isEqualTo: mitraId)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(BookingModel.fromDoc).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<List<BookingModel>> watchAllBookingsForAdmin() {
    if (!FirebaseBootstrap.isInitialized) {
      return Stream<List<BookingModel>>.value(const []);
    }
    return _bookings.snapshots().map((snap) {
      final list = snap.docs.map(BookingModel.fromDoc).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  String _generateBookingCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rand = math.Random();
    final suffix =
        List.generate(6, (_) => chars[rand.nextInt(chars.length)]).join();
    return 'TM-$suffix';
  }

  /// Daftar / pesan tiket online dengan validasi saldo wisatawan & transfer otomatis ke saldo Mitra.
  Future<BookingModel> createOnlineBooking({
    required String userId,
    required String userName,
    required String userEmail,
    required DestinationModel destination,
    required DateTime visitDate,
    required int visitorCount,
    required String notes,
  }) async {
    if (visitorCount <= 0) {
      throw const AppException('Jumlah pengunjung minimal 1 orang.');
    }

    final totalPrice = Sc3Calculator.calculateTicketCost(
      ticketPrice: destination.ticketPrice,
      visitorCount: visitorCount,
    );

    try {
      final doc = _bookings.doc();
      final now = DateTime.now();
      final booking = BookingModel(
        id: doc.id,
        bookingCode: _generateBookingCode(),
        userId: userId,
        userName: userName.trim(),
        userEmail: userEmail.trim(),
        destinationId: destination.id,
        destinationName: destination.name,
        mitraId: destination.ownerId,
        visitDate: visitDate,
        visitorCount: visitorCount,
        ticketPrice: destination.ticketPrice,
        totalPrice: totalPrice,
        status: BookingStatus.confirmed,
        notes: notes.trim(),
        createdAt: now,
        updatedAt: now,
      );

      await _db.runTransaction((tx) async {
        final userRef = _users.doc(userId);
        final userSnap = await tx.get(userRef);
        final userBalance =
            ((userSnap.data()?['balance'] as num?) ?? 0).toDouble();

        if (totalPrice > 0 && userBalance < totalPrice) {
          throw AppException(
            'Saldo tidak mencukupi (Sisa: ${AppFormatters.currency(userBalance)}, Total: ${AppFormatters.currency(totalPrice)}). Silakan Top-Up saldo dahulu.',
          );
        }

        // Jika destinasi dimiliki Mitra terverifikasi, kreditkan saldo pendapatan ke Mitra.
        DocumentReference<Map<String, dynamic>>? mitraRef;
        DocumentSnapshot<Map<String, dynamic>>? mitraSnap;
        final ownerId = destination.ownerId;
        if (totalPrice > 0 &&
            ownerId != null &&
            ownerId.isNotEmpty &&
            ownerId != userId) {
          mitraRef = _users.doc(ownerId);
          mitraSnap = await tx.get(mitraRef);
        }

        if (totalPrice > 0) {
          tx.update(userRef, {
            'balance': userBalance - totalPrice,
            'updatedAt': Timestamp.fromDate(now),
          });
        }

        if (mitraRef != null &&
            mitraSnap != null &&
            mitraSnap.exists &&
            mitraSnap.data()?['role'] == UserRole.mitra &&
            mitraSnap.data()?['mitraStatus'] ==
                MitraVerificationStatus.approved.value) {
          final mitraBalance =
              ((mitraSnap.data()?['balance'] as num?) ?? 0).toDouble();
          tx.update(mitraRef, {
            'balance': mitraBalance + totalPrice,
            'updatedAt': Timestamp.fromDate(now),
          });
        }

        tx.set(doc, booking.toMap());
      });

      return booking;
    } on AppException {
      rethrow;
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }

  Future<void> markCheckedIn(String bookingId) async {
    try {
      await _bookings.doc(bookingId).update({
        'status': BookingStatus.checkedIn.value,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
    } on FirebaseException catch (e) {
      throw AppException.fromFirebase(e);
    }
  }
}
