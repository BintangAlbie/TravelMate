import 'dart:math' as math;

import '../../data/models/destination_model.dart';
import '../constants/app_constants.dart';

/// Status hasil evaluasi logika kondisi anggaran (SC3 #12).
enum BudgetHealthStatus {
  safe('Aman'),
  nearLimit('Hampir Habis'),
  overBudget('Melebihi Anggaran');

  const BudgetHealthStatus(this.label);
  final String label;
}

/// Mode pengurutan destinasi (SC3 #11).
enum DestinationSortMode {
  cheapestPrice('Harga Termurah'),
  highestRating('Rating Tertinggi'),
  nearestDistance('Jarak Terdekat'),
  lowestEstimatedCost('Estimasi Biaya Terendah');

  const DestinationSortMode(this.label);
  final String label;
}

/// Preset kendaraan untuk simulasi kebutuhan BBM dan waktu tempuh (SC3 lanjutan).
enum VehiclePreset {
  motor(
    label: 'Motor',
    kmPerLiter: 40.0,
    averageSpeedKmh: 45.0,
  ),
  mobil(
    label: 'Mobil',
    kmPerLiter: 12.0,
    averageSpeedKmh: 60.0,
  ),
  minibus(
    label: 'Minibus / Elf',
    kmPerLiter: 8.0,
    averageSpeedKmh: 55.0,
  );

  const VehiclePreset({
    required this.label,
    required this.kmPerLiter,
    required this.averageSpeedKmh,
  });

  final String label;
  final double kmPerLiter;
  final double averageSpeedKmh;
}

/// Hasil evaluasi rekomendasi multi-kriteria (Simple Additive Weighting).
class DestinationWorthItResult {
  const DestinationWorthItResult({
    required this.destination,
    required this.score,
    required this.distanceKm,
  });

  final DestinationModel destination;
  /// Skor 0–100 (makin tinggi makin direkomendasikan).
  final double score;
  final double distanceKm;
}

/// Mesin perhitungan Matematika & Logika SC3 untuk TravelMate.
///
/// Seluruh fungsi bersifat murni (pure functions) sehingga terintegrasi langsung
/// dengan fitur aplikasi dan dapat diverifikasi otomatis melalui unit test.
abstract final class Sc3Calculator {
  static const double _earthRadiusKm = 6371.0;

  /// SC3 #1 — Total Biaya Perjalanan.
  /// Rumus: Transportasi + Penginapan + Tiket + Makanan + Belanja + Tambahan.
  static double calculateTotalTripCost({
    required double transportasi,
    required double penginapan,
    required double tiketWisata,
    required double makanan,
    required double belanja,
    required double biayaTambahan,
  }) {
    final components = [
      transportasi,
      penginapan,
      tiketWisata,
      makanan,
      belanja,
      biayaTambahan,
    ];
    for (final value in components) {
      if (value < 0) {
        throw ArgumentError('Komponen biaya tidak boleh bernilai negatif.');
      }
    }
    return transportasi +
        penginapan +
        tiketWisata +
        makanan +
        belanja +
        biayaTambahan;
  }

  /// SC3 #2 — Biaya Per Orang.
  /// Rumus: Total Biaya / Jumlah Peserta (dengan validasi jumlah peserta > 0).
  static double calculateCostPerPerson({
    required double totalCost,
    required int participantCount,
  }) {
    if (participantCount <= 0) {
      throw ArgumentError('Jumlah peserta harus lebih besar dari 0.');
    }
    if (totalCost < 0) {
      throw ArgumentError('Total biaya tidak boleh negatif.');
    }
    return totalCost / participantCount;
  }

  /// SC3 #3 — Biaya Transportasi.
  /// Rumus: (Jarak × Tarif per Kilometer) + Biaya Tambahan.
  static double calculateTransportCost({
    required double distanceKm,
    required double ratePerKm,
    double extraCost = 0,
  }) {
    if (distanceKm < 0 || ratePerKm < 0 || extraCost < 0) {
      throw ArgumentError('Jarak, tarif, dan biaya tambahan tidak boleh negatif.');
    }
    return (distanceKm * ratePerKm) + extraCost;
  }

  /// SC3 #4 — Biaya Penginapan.
  /// Rumus: Harga per Malam × Jumlah Malam × Jumlah Kamar.
  static double calculateAccommodationCost({
    required double pricePerNight,
    required int nights,
    required int rooms,
  }) {
    if (pricePerNight < 0 || nights < 0 || rooms < 0) {
      throw ArgumentError('Harga, jumlah malam, dan jumlah kamar tidak boleh negatif.');
    }
    return pricePerNight * nights * rooms;
  }

  /// SC3 #5 — Biaya Tiket.
  /// Rumus: Harga Tiket × Jumlah Pengunjung.
  static double calculateTicketCost({
    required double ticketPrice,
    required int visitorCount,
  }) {
    if (ticketPrice < 0 || visitorCount < 0) {
      throw ArgumentError('Harga tiket dan jumlah pengunjung tidak boleh negatif.');
    }
    return ticketPrice * visitorCount;
  }

  /// SC3 #6 — Sisa Anggaran.
  /// Rumus: Total Anggaran − Pengeluaran Aktual.
  static double calculateRemainingBudget({
    required double totalBudget,
    required double actualExpense,
  }) {
    if (totalBudget < 0 || actualExpense < 0) {
      throw ArgumentError('Anggaran dan pengeluaran tidak boleh negatif.');
    }
    return totalBudget - actualExpense;
  }

  /// SC3 #7 — Persentase Penggunaan Anggaran.
  /// Rumus: (Pengeluaran Aktual / Total Anggaran) × 100%.
  /// Menangani kondisi anggaran nol agar tidak terjadi pembagian dengan nol.
  static double calculateBudgetUsagePercentage({
    required double actualExpense,
    required double totalBudget,
  }) {
    if (actualExpense < 0 || totalBudget < 0) {
      throw ArgumentError('Pengeluaran dan anggaran tidak boleh negatif.');
    }
    if (totalBudget == 0) {
      return actualExpense == 0 ? 0.0 : 100.0;
    }
    return (actualExpense / totalBudget) * 100.0;
  }

  /// SC3 #8 — Jarak Garis Lurus Haversine (kilometer).
  /// Catatan: hasil merupakan jarak garis lurus di permukaan bumi (bukan jarak jalan).
  static double calculateHaversineDistanceKm({
    required double startLat,
    required double startLon,
    required double endLat,
    required double endLon,
  }) {
    if (startLat < -90 || startLat > 90 || endLat < -90 || endLat > 90) {
      throw ArgumentError('Latitude harus berada di rentang -90 hingga 90.');
    }
    if (startLon < -180 || startLon > 180 || endLon < -180 || endLon > 180) {
      throw ArgumentError('Longitude harus berada di rentang -180 hingga 180.');
    }

    final dLat = _degToRad(endLat - startLat);
    final dLon = _degToRad(endLon - startLon);
    final lat1 = _degToRad(startLat);
    final lat2 = _degToRad(endLat);

    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(lat1) * math.cos(lat2) * math.pow(math.sin(dLon / 2), 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));

    return _earthRadiusKm * c;
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);

  /// SC3 #9 — Estimasi Waktu Matematis (jam).
  /// Rumus: Waktu = Jarak / Kecepatan.
  /// Digunakan untuk demonstrasi matematis; estimasi jalan nyata memakai OSRM.
  static double calculateMathematicalTravelTimeHours({
    required double distanceKm,
    required double speedKmh,
  }) {
    if (distanceKm < 0) {
      throw ArgumentError('Jarak tidak boleh negatif.');
    }
    if (speedKmh <= 0) {
      throw ArgumentError('Kecepatan harus lebih besar dari 0 km/jam.');
    }
    return distanceKm / speedKmh;
  }

  /// SC3 #10 — Rekomendasi Destinasi Termurah (pencarian MIN).
  /// Jika harga tiket sama, pilih rating tertinggi.
  static DestinationModel? findCheapestDestination(
    List<DestinationModel> destinations,
  ) {
    if (destinations.isEmpty) return null;

    var cheapest = destinations.first;
    for (var i = 1; i < destinations.length; i++) {
      final candidate = destinations[i];
      if (candidate.ticketPrice < cheapest.ticketPrice) {
        cheapest = candidate;
      } else if (candidate.ticketPrice == cheapest.ticketPrice &&
          candidate.rating > cheapest.rating) {
        cheapest = candidate;
      }
    }
    return cheapest;
  }

  /// SC3 #11 — Sorting dan Ranking Destinasi (4 kriteria).
  static List<DestinationModel> sortDestinations(
    List<DestinationModel> destinations, {
    required DestinationSortMode mode,
    double? userLat,
    double? userLon,
    int participantCount = 1,
    double transportRatePerKm = AppConstants.defaultTransportRatePerKm,
  }) {
    final sorted = List<DestinationModel>.from(destinations);

    double distanceFor(DestinationModel d) {
      if (userLat == null || userLon == null) return 0;
      return calculateHaversineDistanceKm(
        startLat: userLat,
        startLon: userLon,
        endLat: d.latitude,
        endLon: d.longitude,
      );
    }

    double estimatedCostFor(DestinationModel d) {
      final ticket = calculateTicketCost(
        ticketPrice: d.ticketPrice,
        visitorCount: participantCount > 0 ? participantCount : 1,
      );
      final transport = calculateTransportCost(
        distanceKm: distanceFor(d),
        ratePerKm: transportRatePerKm,
      );
      return ticket + transport;
    }

    switch (mode) {
      case DestinationSortMode.cheapestPrice:
        sorted.sort((a, b) => a.ticketPrice.compareTo(b.ticketPrice));
      case DestinationSortMode.highestRating:
        sorted.sort((a, b) => b.rating.compareTo(a.rating));
      case DestinationSortMode.nearestDistance:
        sorted.sort((a, b) => distanceFor(a).compareTo(distanceFor(b)));
      case DestinationSortMode.lowestEstimatedCost:
        sorted.sort(
          (a, b) => estimatedCostFor(a).compareTo(estimatedCostFor(b)),
        );
    }

    return sorted;
  }

  /// SC3 #12 — Logika Kondisi Anggaran (IF-ELSE dengan urutan kondisi tepat).
  /// 1. pengeluaran > anggaran → Melebihi Anggaran
  /// 2. pengeluaran >= 80% anggaran → Hampir Habis
  /// 3. selain itu → Aman
  static BudgetHealthStatus evaluateBudgetStatus({
    required double actualExpense,
    required double totalBudget,
  }) {
    if (actualExpense < 0 || totalBudget < 0) {
      throw ArgumentError('Pengeluaran dan anggaran tidak boleh negatif.');
    }
    if (totalBudget == 0) {
      return actualExpense > 0
          ? BudgetHealthStatus.overBudget
          : BudgetHealthStatus.safe;
    }
    if (actualExpense > totalBudget) {
      return BudgetHealthStatus.overBudget;
    } else if (actualExpense >=
        totalBudget * AppConstants.budgetWarningThreshold) {
      return BudgetHealthStatus.nearLimit;
    } else {
      return BudgetHealthStatus.safe;
    }
  }

  /// Fitur Tambahan SC3 — Rata-rata Pengeluaran.
  static double calculateAverageExpense({
    required double totalExpense,
    required int count,
  }) {
    if (count <= 0) return 0;
    return totalExpense / count;
  }

  /// Fitur Tambahan SC3 — Persentase Penghematan terhadap Estimasi.
  /// Nilai positif = hemat; nilai negatif = melebihi estimasi.
  static double calculateSavingsPercentage({
    required double estimatedTotal,
    required double actualTotal,
  }) {
    if (estimatedTotal <= 0) return 0;
    return ((estimatedTotal - actualTotal) / estimatedTotal) * 100.0;
  }

  /// Fitur Tambahan SC3 — Durasi Perjalanan dalam Hari (inklusif, minimal 1 hari).
  static int calculateTripDurationDays({
    required DateTime startDate,
    required DateTime endDate,
  }) {
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    final diff = end.difference(start).inDays + 1;
    return diff < 1 ? 1 : diff;
  }

  /// Fitur Tambahan SC3 — Optimasi Urutan Kunjungan (Nearest Neighbor Haversine).
  /// Mengurutkan destinasi berdasarkan titik terdekat dari titik sebelumnya.
  static List<T> optimizeVisitOrder<T>({
    required double startLat,
    required double startLon,
    required List<T> items,
    required double Function(T item) getLat,
    required double Function(T item) getLon,
  }) {
    if (items.length <= 1) return List<T>.from(items);

    final remaining = List<T>.from(items);
    final ordered = <T>[];
    var currentLat = startLat;
    var currentLon = startLon;

    while (remaining.isNotEmpty) {
      var nearestIndex = 0;
      var minDist = double.infinity;

      for (var i = 0; i < remaining.length; i++) {
        final item = remaining[i];
        final dist = calculateHaversineDistanceKm(
          startLat: currentLat,
          startLon: currentLon,
          endLat: getLat(item),
          endLon: getLon(item),
        );
        if (dist < minDist) {
          minDist = dist;
          nearestIndex = i;
        }
      }

      final chosen = remaining.removeAt(nearestIndex);
      ordered.add(chosen);
      currentLat = getLat(chosen);
      currentLon = getLon(chosen);
    }

    return ordered;
  }

  /// Fitur Tambahan SC3 — Jarak Total (Sekali Jalan vs Pulang-Pergi / PP).
  static double calculateEffectiveDistanceKm({
    required double oneWayDistanceKm,
    required bool isRoundTrip,
  }) {
    if (oneWayDistanceKm < 0) {
      throw ArgumentError('Jarak tidak boleh negatif.');
    }
    return isRoundTrip ? oneWayDistanceKm * 2.0 : oneWayDistanceKm;
  }

  /// Fitur Tambahan SC3 — Estimasi Kebutuhan BBM (Liter).
  /// Rumus: Liter = Jarak Total / Konsumsi (km/liter).
  static double calculateFuelLitersNeeded({
    required double totalDistanceKm,
    required double kmPerLiter,
  }) {
    if (totalDistanceKm < 0) {
      throw ArgumentError('Jarak total tidak boleh negatif.');
    }
    if (kmPerLiter <= 0) {
      throw ArgumentError('Konsumsi BBM (km/liter) harus lebih dari 0.');
    }
    return totalDistanceKm / kmPerLiter;
  }

  /// Fitur Tambahan SC3 — Estimasi Biaya BBM + Tol/Parkir.
  /// Rumus: (Liter BBM × Harga BBM/Liter) + Biaya Tol & Parkir.
  static double calculateFuelTransportCost({
    required double totalDistanceKm,
    required double kmPerLiter,
    required double fuelPricePerLiter,
    double tollAndParking = 0,
  }) {
    if (fuelPricePerLiter < 0 || tollAndParking < 0) {
      throw ArgumentError('Harga BBM dan tol/parkir tidak boleh negatif.');
    }
    final liters = calculateFuelLitersNeeded(
      totalDistanceKm: totalDistanceKm,
      kmPerLiter: kmPerLiter,
    );
    return (liters * fuelPricePerLiter) + tollAndParking;
  }

  /// Fitur Tambahan SC3 — Batas Pengeluaran Harian (Daily Budget Allowance).
  /// Rumus: Sisa Anggaran / Jumlah Hari.
  static double calculateDailyBudgetAllowance({
    required double remainingBudget,
    required int durationDays,
  }) {
    if (durationDays <= 0) {
      throw ArgumentError('Durasi hari harus lebih besar dari 0.');
    }
    if (remainingBudget <= 0) return 0;
    return remainingBudget / durationDays;
  }

  /// Fitur Tambahan SC3 — Estimasi Jam Tiba (ETA Matematis).
  /// Rumus: Jam Berangkat + (Jarak / Kecepatan).
  static DateTime calculateEstimatedArrivalTime({
    required DateTime departureTime,
    required double distanceKm,
    required double speedKmh,
  }) {
    final hours = calculateMathematicalTravelTimeHours(
      distanceKm: distanceKm,
      speedKmh: speedKmh,
    );
    final minutes = (hours * 60).round();
    return departureTime.add(Duration(minutes: minutes));
  }

  /// Fitur Tambahan SC3 — Rekomendasi Multi-Kriteria (SAW / Weighted Scoring).
  /// Bobot: 40% Harga Tiket (cost) + 35% Rating (benefit) + 25% Jarak (cost).
  static List<DestinationWorthItResult> rankDestinationsMultiCriteria({
    required List<DestinationModel> destinations,
    required double originLat,
    required double originLon,
    double priceWeight = 0.40,
    double ratingWeight = 0.35,
    double distanceWeight = 0.25,
  }) {
    if (destinations.isEmpty) return const [];

    final distances = <String, double>{};
    double maxPrice = 0;
    double maxRating = 0;
    double maxDist = 0;

    for (final d in destinations) {
      final dist = calculateHaversineDistanceKm(
        startLat: originLat,
        startLon: originLon,
        endLat: d.latitude,
        endLon: d.longitude,
      );
      distances[d.id] = dist;
      if (d.ticketPrice > maxPrice) maxPrice = d.ticketPrice;
      if (d.rating > maxRating) maxRating = d.rating;
      if (dist > maxDist) maxDist = dist;
    }

    final results = destinations.map((d) {
      final dist = distances[d.id] ?? 0;
      // Normalisasi 0..1 (cost: makin rendah makin mendekati 1; benefit: makin tinggi mendekati 1)
      final normPrice = maxPrice <= 0 ? 1.0 : (1.0 - (d.ticketPrice / maxPrice));
      final normRating = maxRating <= 0 ? 0.5 : (d.rating / maxRating);
      final normDist = maxDist <= 0 ? 1.0 : (1.0 - (dist / maxDist));

      final weighted = (normPrice * priceWeight) +
          (normRating * ratingWeight) +
          (normDist * distanceWeight);
      return DestinationWorthItResult(
        destination: d,
        score: (weighted * 100.0).clamp(0.0, 100.0),
        distanceKm: dist,
      );
    }).toList();

    results.sort((a, b) => b.score.compareTo(a.score));
    return results;
  }
}
