import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/sc3_calculator.dart';
import '../../../data/models/category_model.dart';
import '../../../data/models/destination_model.dart';
import '../../../data/services/category_service.dart';
import '../../../data/services/destination_service.dart';
import '../../../data/services/user_service.dart';

class DestinationProvider extends ChangeNotifier {
  DestinationProvider({
    DestinationService? destinationService,
    CategoryService? categoryService,
    UserService? userService,
  })  : _destinationService = destinationService ?? DestinationService(),
        _categoryService = categoryService ?? CategoryService(),
        _userService = userService ?? UserService();

  final DestinationService _destinationService;
  final CategoryService _categoryService;
  final UserService _userService;

  StreamSubscription<List<CategoryModel>>? _catSub;
  StreamSubscription<List<DestinationModel>>? _destSub;
  StreamSubscription<Set<String>>? _favSub;

  List<CategoryModel> _categories = const [];
  List<DestinationModel> _destinations = const [];
  Set<String> _favoriteIds = const {};

  String _searchQuery = '';
  String? _selectedCategoryId;
  String _locationFilter = '';
  double? _maxPriceFilter;
  DestinationSortMode _sortMode = DestinationSortMode.highestRating;
  double? _userLat;
  double? _userLon;
  bool _loading = false;
  String? _activeUid;
  bool _watchingAdmin = false;

  List<CategoryModel> get categories => _categories;
  List<DestinationModel> get allDestinations => _destinations;
  Set<String> get favoriteIds => _favoriteIds;
  String get searchQuery => _searchQuery;
  String? get selectedCategoryId => _selectedCategoryId;
  String get locationFilter => _locationFilter;
  double? get maxPriceFilter => _maxPriceFilter;
  DestinationSortMode get sortMode => _sortMode;
  double? get userLat => _userLat;
  double? get userLon => _userLon;
  bool get loading => _loading;

  /// Mengaktifkan stream Firestore sesuai role (published untuk User, semua untuk Admin).
  void bindSession({required String? uid, required bool isAdmin}) {
    if (_activeUid == uid && _watchingAdmin == isAdmin && _destSub != null) {
      return;
    }
    _activeUid = uid;
    _watchingAdmin = isAdmin;

    _catSub?.cancel();
    _destSub?.cancel();
    _favSub?.cancel();

    if (uid == null) {
      _categories = const [];
      _destinations = const [];
      _favoriteIds = const {};
      notifyListeners();
      return;
    }

    _loading = true;
    notifyListeners();

    _catSub = _categoryService.watchCategories().listen((items) {
      _categories = items;
      notifyListeners();
    });

    final destStream = isAdmin
        ? _destinationService.watchAllDestinationsForAdmin()
        : _destinationService.watchPublishedDestinations();

    _destSub = destStream.listen((items) {
      _destinations = items;
      _loading = false;
      notifyListeners();
    }, onError: (_) {
      _loading = false;
      notifyListeners();
    });

    _favSub = _userService.watchFavoriteIds(uid).listen((ids) {
      _favoriteIds = ids;
      notifyListeners();
    });
  }

  /// Destinasi terfilter & terurut menggunakan SC3 #11 (`Sc3Calculator.sortDestinations`).
  List<DestinationModel> get filteredDestinations {
    final q = _searchQuery.trim().toLowerCase();
    final loc = _locationFilter.trim().toLowerCase();

    final filtered = _destinations.where((item) {
      if (_selectedCategoryId != null &&
          _selectedCategoryId!.isNotEmpty &&
          item.categoryId != _selectedCategoryId) {
        return false;
      }
      if (q.isNotEmpty &&
          !item.name.toLowerCase().contains(q) &&
          !item.description.toLowerCase().contains(q) &&
          !item.address.toLowerCase().contains(q)) {
        return false;
      }
      if (loc.isNotEmpty && !item.address.toLowerCase().contains(loc)) {
        return false;
      }
      if (_maxPriceFilter != null && item.ticketPrice > _maxPriceFilter!) {
        return false;
      }
      return true;
    }).toList();

    return Sc3Calculator.sortDestinations(
      filtered,
      mode: _sortMode,
      userLat: _userLat,
      userLon: _userLon,
    );
  }

  /// SC3 #10 — Rekomendasi Destinasi Termurah (MIN).
  DestinationModel? get cheapestRecommendation =>
      Sc3Calculator.findCheapestDestination(_destinations);

  List<DestinationModel> get popularDestinations {
    final sorted = Sc3Calculator.sortDestinations(
      _destinations,
      mode: DestinationSortMode.highestRating,
    );
    return sorted.take(5).toList();
  }

  List<DestinationModel> get favoriteDestinations =>
      _destinations.where((d) => _favoriteIds.contains(d.id)).toList();

  DestinationModel? findById(String id) {
    for (final d in _destinations) {
      if (d.id == id) return d;
    }
    return null;
  }

  String categoryNameOf(String categoryId) {
    for (final c in _categories) {
      if (c.id == categoryId) return c.name;
    }
    return 'Umum';
  }

  bool isFavorite(String destinationId) => _favoriteIds.contains(destinationId);

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setCategoryFilter(String? categoryId) {
    _selectedCategoryId = categoryId;
    notifyListeners();
  }

  void setLocationFilter(String location) {
    _locationFilter = location;
    notifyListeners();
  }

  void setMaxPriceFilter(double? maxPrice) {
    _maxPriceFilter = maxPrice;
    notifyListeners();
  }

  void resetFilters() {
    _searchQuery = '';
    _selectedCategoryId = null;
    _locationFilter = '';
    _maxPriceFilter = null;
    notifyListeners();
  }

  void setSortMode(DestinationSortMode mode) {
    _sortMode = mode;
    notifyListeners();
  }

  void setUserCoordinates(double lat, double lon) {
    _userLat = lat;
    _userLon = lon;
    notifyListeners();
  }

  Future<void> toggleFavorite(String destinationId) async {
    final uid = _activeUid;
    if (uid == null) return;
    await _userService.toggleFavorite(
      uid: uid,
      destinationId: destinationId,
      currentlyFavorite: isFavorite(destinationId),
    );
  }

  // ---- Admin CRUD Destinasi & Kategori ----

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
  }) {
    return _destinationService.createDestination(
      categoryId: categoryId,
      name: name,
      description: description,
      address: address,
      latitude: latitude,
      longitude: longitude,
      ticketPrice: ticketPrice,
      openingHours: openingHours,
      imageUrls: imageUrls,
      facilities: facilities,
      status: status,
    );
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
  }) {
    return _destinationService.updateDestination(
      id: id,
      categoryId: categoryId,
      name: name,
      description: description,
      address: address,
      latitude: latitude,
      longitude: longitude,
      ticketPrice: ticketPrice,
      openingHours: openingHours,
      imageUrls: imageUrls,
      facilities: facilities,
      status: status,
    );
  }

  Future<void> updateDestinationStatus(String id, DestinationStatus status) =>
      _destinationService.updateStatus(id: id, status: status);

  Future<void> deleteDestination(String id) =>
      _destinationService.deleteDestination(id);

  Future<String> uploadDestinationPhoto(String destinationId, File file) =>
      _destinationService.uploadDestinationImage(
        destinationId: destinationId,
        file: file,
      );

  Future<void> createCategory({
    required String name,
    required String description,
    String? imageUrl,
  }) =>
      _categoryService.createCategory(
        name: name,
        description: description,
        imageUrl: imageUrl,
      );

  Future<void> updateCategory({
    required String id,
    required String name,
    required String description,
    String? imageUrl,
  }) =>
      _categoryService.updateCategory(
        id: id,
        name: name,
        description: description,
        imageUrl: imageUrl,
      );

  Future<void> deleteCategory(String id) => _categoryService.deleteCategory(id);

  @override
  void dispose() {
    _catSub?.cancel();
    _destSub?.cancel();
    _favSub?.cancel();
    super.dispose();
  }
}
