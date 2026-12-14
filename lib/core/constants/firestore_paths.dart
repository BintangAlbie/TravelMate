/// Nama koleksi dan subkoleksi Cloud Firestore untuk TravelMate.
abstract final class FirestorePaths {
  static const String users = 'users';
  static const String favoritesSubcollection = 'favorites';
  static const String categories = 'categories';
  static const String destinations = 'destinations';
  static const String trips = 'trips';
  static const String tripDestinationsSubcollection = 'destinations';
  static const String budgets = 'budgets';
  static const String expenses = 'expenses';
  static const String reviews = 'reviews';
  static const String topUpRequests = 'topup_requests';
  static const String bookings = 'bookings';
  static const String withdrawRequests = 'withdraw_requests';

  static String userDoc(String uid) => '$users/$uid';
  static String userFavorites(String uid) =>
      '$users/$uid/$favoritesSubcollection';
  static String tripDestinations(String tripId) =>
      '$trips/$tripId/$tripDestinationsSubcollection';
}

/// Prefix path Firebase Storage untuk TravelMate.
abstract final class StoragePaths {
  static String userAvatar(String uid, String fileName) =>
      'avatars/$uid/$fileName';
  static String destinationImage(String destinationId, String fileName) =>
      'destinations/$destinationId/$fileName';
  static String categoryImage(String categoryId, String fileName) =>
      'categories/$categoryId/$fileName';
}
