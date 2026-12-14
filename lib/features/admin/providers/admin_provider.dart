import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/payment_methods.dart';
import '../../../data/models/booking_model.dart';
import '../../../data/models/review_model.dart';
import '../../../data/models/topup_request_model.dart';
import '../../../data/models/trip_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/models/withdraw_request_model.dart';
import '../../../data/services/booking_service.dart';
import '../../../data/services/review_service.dart';
import '../../../data/services/topup_service.dart';
import '../../../data/services/trip_service.dart';
import '../../../data/services/user_service.dart';
import '../../../data/services/withdraw_service.dart';

class AdminProvider extends ChangeNotifier {
  AdminProvider({
    UserService? userService,
    TripService? tripService,
    ReviewService? reviewService,
    TopUpService? topUpService,
    WithdrawService? withdrawService,
    BookingService? bookingService,
  })  : _userService = userService ?? UserService(),
        _tripService = tripService ?? TripService(),
        _reviewService = reviewService ?? ReviewService(),
        _topUpService = topUpService ?? TopUpService(),
        _withdrawService = withdrawService ?? WithdrawService(),
        _bookingService = bookingService ?? BookingService();

  final UserService _userService;
  final TripService _tripService;
  final ReviewService _reviewService;
  final TopUpService _topUpService;
  final WithdrawService _withdrawService;
  final BookingService _bookingService;

  StreamSubscription<List<UserModel>>? _usersSub;
  StreamSubscription<List<TripModel>>? _tripsSub;
  StreamSubscription<List<ReviewModel>>? _reviewsSub;
  StreamSubscription<List<TopUpRequestModel>>? _topUpsSub;
  StreamSubscription<List<WithdrawRequestModel>>? _withdrawsSub;
  StreamSubscription<List<BookingModel>>? _bookingsSub;

  bool _bound = false;
  List<UserModel> _users = const [];
  List<TripModel> _trips = const [];
  List<ReviewModel> _reviews = const [];
  List<TopUpRequestModel> _topUpRequests = const [];
  List<WithdrawRequestModel> _withdrawRequests = const [];
  List<BookingModel> _bookings = const [];

  List<UserModel> get users => _users;
  List<TripModel> get trips => _trips;
  List<ReviewModel> get reviews => _reviews;
  List<TopUpRequestModel> get topUpRequests => _topUpRequests;
  List<WithdrawRequestModel> get withdrawRequests => _withdrawRequests;
  List<BookingModel> get bookings => _bookings;

  List<UserModel> get mitraUsers => _users.where((u) => u.isMitra).toList()
    ..sort((a, b) {
      final aPending = a.parsedMitraStatus == MitraVerificationStatus.pending;
      final bPending = b.parsedMitraStatus == MitraVerificationStatus.pending;
      if (aPending && !bPending) return -1;
      if (!aPending && bPending) return 1;
      return b.createdAt.compareTo(a.createdAt);
    });

  int get pendingTopUpCount =>
      _topUpRequests.where((r) => r.status == TopUpStatus.pending).length;

  int get pendingMitraCount => mitraUsers
      .where((u) => u.parsedMitraStatus == MitraVerificationStatus.pending)
      .length;

  int get pendingWithdrawCount => _withdrawRequests
      .where((w) => w.status == WithdrawStatus.pending)
      .length;

  void bindAdmin(bool active) {
    if (_bound == active) return;
    _bound = active;
    _usersSub?.cancel();
    _tripsSub?.cancel();
    _reviewsSub?.cancel();
    _topUpsSub?.cancel();
    _withdrawsSub?.cancel();
    _bookingsSub?.cancel();

    if (!active) {
      _users = const [];
      _trips = const [];
      _reviews = const [];
      _topUpRequests = const [];
      _withdrawRequests = const [];
      _bookings = const [];
      notifyListeners();
      return;
    }

    _usersSub = _userService.watchAllUsers().listen((data) {
      _users = data;
      notifyListeners();
    });
    _tripsSub = _tripService.watchAllTripsForAdmin().listen((data) {
      _trips = data;
      notifyListeners();
    });
    _reviewsSub = _reviewService.watchAllReviewsForAdmin().listen((data) {
      _reviews = data;
      notifyListeners();
    });
    _topUpsSub = _topUpService.watchAllRequestsForAdmin().listen((data) {
      _topUpRequests = data;
      notifyListeners();
    });
    _withdrawsSub = _withdrawService.watchAllWithdrawsForAdmin().listen((data) {
      _withdrawRequests = data;
      notifyListeners();
    });
    _bookingsSub = _bookingService.watchAllBookingsForAdmin().listen((data) {
      _bookings = data;
      notifyListeners();
    });
  }

  Future<void> deleteReview(String reviewId) =>
      _reviewService.deleteReview(reviewId);

  Future<void> approveTopUp({
    required String requestId,
    required String adminUid,
    String? adminNote,
  }) =>
      _topUpService.approveTopUpRequest(
        requestId: requestId,
        adminUid: adminUid,
        adminNote: adminNote,
      );

  Future<void> rejectTopUp({
    required String requestId,
    required String adminUid,
    required String adminNote,
  }) =>
      _topUpService.rejectTopUpRequest(
        requestId: requestId,
        adminUid: adminUid,
        adminNote: adminNote,
      );

  Future<void> verifyMitra({
    required String mitraUid,
    required bool approved,
    String? adminNote,
  }) =>
      _userService.verifyMitraAccount(
        mitraUid: mitraUid,
        approved: approved,
        adminNote: adminNote,
      );

  Future<void> approveWithdraw({
    required String withdrawId,
    required String adminUid,
    String? adminNote,
    Uint8List? transferProofBytes,
  }) =>
      _withdrawService.approveWithdraw(
        withdrawId: withdrawId,
        adminUid: adminUid,
        adminNote: adminNote,
        transferProofBytes: transferProofBytes,
      );

  Future<void> rejectWithdraw({
    required String withdrawId,
    required String adminUid,
    required String adminNote,
  }) =>
      _withdrawService.rejectWithdraw(
        withdrawId: withdrawId,
        adminUid: adminUid,
        adminNote: adminNote,
      );

  @override
  void dispose() {
    _usersSub?.cancel();
    _tripsSub?.cancel();
    _reviewsSub?.cancel();
    _topUpsSub?.cancel();
    _withdrawsSub?.cancel();
    _bookingsSub?.cancel();
    super.dispose();
  }
}
