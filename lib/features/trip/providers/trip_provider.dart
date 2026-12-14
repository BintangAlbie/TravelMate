import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/sc3_calculator.dart';
import '../../../data/models/budget_model.dart';
import '../../../data/models/destination_model.dart';
import '../../../data/models/expense_model.dart';
import '../../../data/models/trip_destination_model.dart';
import '../../../data/models/trip_model.dart';
import '../../../data/services/budget_service.dart';
import '../../../data/services/expense_service.dart';
import '../../../data/services/trip_service.dart';

class TripProvider extends ChangeNotifier {
  TripProvider({
    TripService? tripService,
    BudgetService? budgetService,
    ExpenseService? expenseService,
  })  : _tripService = tripService ?? TripService(),
        _budgetService = budgetService ?? BudgetService(),
        _expenseService = expenseService ?? ExpenseService();

  final TripService _tripService;
  final BudgetService _budgetService;
  final ExpenseService _expenseService;

  StreamSubscription<List<TripModel>>? _tripsSub;
  StreamSubscription<List<TripDestinationModel>>? _itinerarySub;
  StreamSubscription<List<BudgetModel>>? _budgetsSub;
  StreamSubscription<List<ExpenseModel>>? _expensesSub;

  String? _activeUid;
  String? _selectedTripId;
  bool _loadingTrips = false;

  List<TripModel> _trips = const [];
  List<TripDestinationModel> _itinerary = const [];
  List<BudgetModel> _budgets = const [];
  List<ExpenseModel> _expenses = const [];

  List<TripModel> get trips => _trips;
  List<TripDestinationModel> get itinerary => _itinerary;
  List<BudgetModel> get budgets => _budgets;
  List<ExpenseModel> get expenses => _expenses;
  bool get loadingTrips => _loadingTrips;
  String? get selectedTripId => _selectedTripId;

  TripModel? get selectedTrip {
    if (_trips.isEmpty) return null;
    if (_selectedTripId != null) {
      for (final t in _trips) {
        if (t.id == _selectedTripId) return t;
      }
    }
    return _trips.first;
  }

  /// Trip aktif yang ditampilkan di Dashboard (prioritas `ongoing` lalu `planned`).
  TripModel? get activeTrip {
    for (final status in [TripStatus.ongoing, TripStatus.planned]) {
      for (final t in _trips) {
        if (t.status == status) return t;
      }
    }
    return _trips.isNotEmpty ? _trips.first : null;
  }

  void bindUser(String? uid) {
    if (_activeUid == uid && _tripsSub != null) return;
    _activeUid = uid;
    _tripsSub?.cancel();
    _clearTripDetailStreams();

    if (uid == null) {
      _trips = const [];
      _selectedTripId = null;
      notifyListeners();
      return;
    }

    _loadingTrips = true;
    notifyListeners();

    _tripsSub = _tripService.watchUserTrips(uid).listen((items) {
      _trips = items;
      _loadingTrips = false;

      if (_trips.isNotEmpty) {
        final stillExists = _trips.any((t) => t.id == _selectedTripId);
        if (!stillExists) {
          selectTrip(_trips.first.id);
        }
      } else {
        _selectedTripId = null;
        _clearTripDetailStreams();
      }
      notifyListeners();
    }, onError: (_) {
      _loadingTrips = false;
      notifyListeners();
    });
  }

  void selectTrip(String tripId) {
    final uid = _activeUid;
    if (uid == null) return;
    if (_selectedTripId == tripId && _budgetsSub != null) return;

    _selectedTripId = tripId;
    _clearTripDetailStreams();

    _itinerarySub = _tripService.watchItinerary(tripId).listen((items) {
      _itinerary = items;
      notifyListeners();
    });

    _budgetsSub =
        _budgetService.watchBudgets(tripId: tripId, userId: uid).listen((items) {
      _budgets = items;
      notifyListeners();
    });

    _expensesSub = _expenseService
        .watchExpenses(tripId: tripId, userId: uid)
        .listen((items) {
      _expenses = items;
      notifyListeners();
    });

    notifyListeners();
  }

  void _clearTripDetailStreams() {
    _itinerarySub?.cancel();
    _budgetsSub?.cancel();
    _expensesSub?.cancel();
    _itinerarySub = null;
    _budgetsSub = null;
    _expensesSub = null;
    _itinerary = const [];
    _budgets = const [];
    _expenses = const [];
  }

  // ---- Ringkasan Finansial SC3 untuk Selected Trip ----

  double estimatedByCategory(BudgetCategory category) => _budgets
      .where((b) => b.category == category)
      .fold<double>(0, (sum, b) => sum + b.estimatedAmount);

  double actualByCategory(BudgetCategory category) => _expenses
      .where((e) => e.category == category)
      .fold<double>(0, (sum, e) => sum + e.amount);

  /// SC3 #1 — Total estimasi biaya dari 6 kategori.
  double get totalEstimatedCost => Sc3Calculator.calculateTotalTripCost(
        transportasi: estimatedByCategory(BudgetCategory.transportasi),
        penginapan: estimatedByCategory(BudgetCategory.penginapan),
        tiketWisata: estimatedByCategory(BudgetCategory.tiketWisata),
        makanan: estimatedByCategory(BudgetCategory.makanan),
        belanja: estimatedByCategory(BudgetCategory.belanja),
        biayaTambahan: estimatedByCategory(BudgetCategory.biayaTambahan),
      );

  /// SC3 #1 — Total biaya aktual dari 6 kategori pengeluaran.
  double get totalActualExpense => Sc3Calculator.calculateTotalTripCost(
        transportasi: actualByCategory(BudgetCategory.transportasi),
        penginapan: actualByCategory(BudgetCategory.penginapan),
        tiketWisata: actualByCategory(BudgetCategory.tiketWisata),
        makanan: actualByCategory(BudgetCategory.makanan),
        belanja: actualByCategory(BudgetCategory.belanja),
        biayaTambahan: actualByCategory(BudgetCategory.biayaTambahan),
      );

  /// SC3 #6 — Sisa Anggaran.
  double get remainingBudget {
    final trip = selectedTrip;
    if (trip == null) return 0;
    return Sc3Calculator.calculateRemainingBudget(
      totalBudget: trip.budget,
      actualExpense: totalActualExpense,
    );
  }

  /// SC3 #7 — Persentase Penggunaan Anggaran.
  double get budgetUsagePercentage {
    final trip = selectedTrip;
    if (trip == null) return 0;
    return Sc3Calculator.calculateBudgetUsagePercentage(
      actualExpense: totalActualExpense,
      totalBudget: trip.budget,
    );
  }

  /// SC3 #2 — Biaya Per Orang.
  double get costPerPerson {
    final trip = selectedTrip;
    if (trip == null || trip.participantCount <= 0) return 0;
    final basis = totalActualExpense > 0
        ? totalActualExpense
        : (totalEstimatedCost > 0 ? totalEstimatedCost : trip.budget);
    return Sc3Calculator.calculateCostPerPerson(
      totalCost: basis,
      participantCount: trip.participantCount,
    );
  }

  /// SC3 #12 — Status Kondisi Anggaran.
  BudgetHealthStatus get budgetHealthStatus {
    final trip = selectedTrip;
    if (trip == null) return BudgetHealthStatus.safe;
    return Sc3Calculator.evaluateBudgetStatus(
      actualExpense: totalActualExpense,
      totalBudget: trip.budget,
    );
  }

  /// Tambahan SC3 — Rata-rata pengeluaran per transaksi.
  double get averageExpensePerTransaction =>
      Sc3Calculator.calculateAverageExpense(
        totalExpense: totalActualExpense,
        count: _expenses.length,
      );

  /// Tambahan SC3 — Persentase penghematan (estimasi vs aktual).
  double get savingsPercentage => Sc3Calculator.calculateSavingsPercentage(
        estimatedTotal: totalEstimatedCost,
        actualTotal: totalActualExpense,
      );

  // ---- CRUD Trips ----

  Future<String> createTrip({
    required String tripName,
    required DateTime startDate,
    required DateTime endDate,
    required int participantCount,
    required double budget,
    required TripStatus status,
    required String notes,
  }) async {
    final uid = _activeUid!;
    final id = await _tripService.createTrip(
      userId: uid,
      tripName: tripName,
      startDate: startDate,
      endDate: endDate,
      participantCount: participantCount,
      budget: budget,
      status: status,
      notes: notes,
    );
    selectTrip(id);
    return id;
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
  }) =>
      _tripService.updateTrip(
        tripId: tripId,
        tripName: tripName,
        startDate: startDate,
        endDate: endDate,
        participantCount: participantCount,
        budget: budget,
        status: status,
        notes: notes,
      );

  Future<void> deleteTrip(String tripId) async {
    final uid = _activeUid;
    if (uid == null) return;
    await _tripService.deleteTripCascade(tripId: tripId, userId: uid);
  }

  // ---- CRUD Itinerary + SC3 Optimasi Urutan ----

  Future<void> addItineraryItem({
    required String tripId,
    required String destinationId,
    required DateTime visitDate,
    required String startTime,
    required String endTime,
    required int durationMinutes,
    required String notes,
  }) {
    return _tripService.addItineraryItem(
      tripId: tripId,
      destinationId: destinationId,
      visitDate: visitDate,
      startTime: startTime,
      endTime: endTime,
      visitOrder: _itinerary.length + 1,
      durationMinutes: durationMinutes,
      notes: notes,
    );
  }

  Future<void> deleteItineraryItem(String tripId, String itemId) =>
      _tripService.deleteItineraryItem(tripId: tripId, itemId: itemId);

  Future<void> reorderItinerary(
    String tripId,
    int oldIndex,
    int newIndex,
  ) async {
    final updated = List<TripDestinationModel>.from(_itinerary);
    var targetIndex = newIndex;
    if (targetIndex > oldIndex) targetIndex -= 1;
    final moved = updated.removeAt(oldIndex);
    updated.insert(targetIndex, moved);
    await _tripService.reorderItinerary(tripId: tripId, orderedItems: updated);
  }

  Future<void> optimizeItineraryNearestNeighbor({
    required String tripId,
    required double startLat,
    required double startLon,
    required Map<String, DestinationModel> destinationById,
  }) async {
    final valid = _itinerary
        .where((item) => destinationById.containsKey(item.destinationId))
        .toList();
    if (valid.length <= 1) return;

    final optimized = Sc3Calculator.optimizeVisitOrder<TripDestinationModel>(
      startLat: startLat,
      startLon: startLon,
      items: valid,
      getLat: (item) => destinationById[item.destinationId]!.latitude,
      getLon: (item) => destinationById[item.destinationId]!.longitude,
    );
    await _tripService.reorderItinerary(
      tripId: tripId,
      orderedItems: optimized,
    );
  }

  // ---- CRUD Budgets & Expenses ----

  Future<void> createBudget({
    required String tripId,
    required BudgetCategory category,
    required double estimatedAmount,
    required String description,
  }) =>
      _budgetService.createBudget(
        tripId: tripId,
        userId: _activeUid!,
        category: category,
        estimatedAmount: estimatedAmount,
        description: description,
      );

  Future<void> updateBudget({
    required String budgetId,
    required BudgetCategory category,
    required double estimatedAmount,
    required String description,
  }) =>
      _budgetService.updateBudget(
        budgetId: budgetId,
        category: category,
        estimatedAmount: estimatedAmount,
        description: description,
      );

  Future<void> deleteBudget(String budgetId) =>
      _budgetService.deleteBudget(budgetId);

  Future<void> createExpense({
    required String tripId,
    required BudgetCategory category,
    required String description,
    required double amount,
    required DateTime expenseDate,
    String? budgetId,
    bool payFromBalance = false,
  }) =>
      _expenseService.createExpense(
        tripId: tripId,
        userId: _activeUid!,
        category: category,
        description: description,
        amount: amount,
        expenseDate: expenseDate,
        budgetId: budgetId,
        payFromBalance: payFromBalance,
      );

  Future<void> updateExpense({
    required ExpenseModel previous,
    required BudgetCategory category,
    required String description,
    required double amount,
    required DateTime expenseDate,
  }) =>
      _expenseService.updateExpense(
        previous: previous,
        category: category,
        description: description,
        amount: amount,
        expenseDate: expenseDate,
      );

  Future<void> deleteExpense(ExpenseModel expense) =>
      _expenseService.deleteExpense(expense);

  @override
  void dispose() {
    _tripsSub?.cancel();
    _clearTripDetailStreams();
    super.dispose();
  }
}
