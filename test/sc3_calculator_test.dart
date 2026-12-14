import 'package:flutter_test/flutter_test.dart';
import 'package:uas/core/constants/app_constants.dart';
import 'package:uas/core/utils/sc3_calculator.dart';
import 'package:uas/data/models/destination_model.dart';

DestinationModel _dest({
  required String id,
  required String name,
  required double ticketPrice,
  required double rating,
  required double lat,
  required double lon,
}) {
  final now = DateTime(2026, 12, 14);
  return DestinationModel(
    id: id,
    categoryId: 'cat_1',
    name: name,
    description: 'Deskripsi $name',
    address: 'Alamat $name',
    latitude: lat,
    longitude: lon,
    ticketPrice: ticketPrice,
    openingHours: '08:00 - 17:00',
    imageUrls: const [],
    facilities: const ['Parkir'],
    rating: rating,
    reviewCount: 10,
    status: DestinationStatus.published,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('SC3 Matematika dan Logika — 12 Fitur Wajib + Fitur Tambahan', () {
    test('SC3 #1 Total Biaya Perjalanan (6 kategori)', () {
      final total = Sc3Calculator.calculateTotalTripCost(
        transportasi: 470000,
        penginapan: 900000,
        tiketWisata: 200000,
        makanan: 600000,
        belanja: 250000,
        biayaTambahan: 80000,
      );
      expect(total, 2500000);
    });

    test('SC3 #2 Biaya Per Orang & validasi peserta > 0', () {
      final perPerson = Sc3Calculator.calculateCostPerPerson(
        totalCost: 2500000,
        participantCount: 4,
      );
      expect(perPerson, 625000);
      expect(
        () => Sc3Calculator.calculateCostPerPerson(
          totalCost: 1000000,
          participantCount: 0,
        ),
        throwsArgumentError,
      );
    });

    test('SC3 #3 Biaya Transportasi (Jarak × Tarif + Tambahan)', () {
      final cost = Sc3Calculator.calculateTransportCost(
        distanceKm: 120,
        ratePerKm: 3500,
        extraCost: 50000,
      );
      expect(cost, 470000);
    });

    test('SC3 #4 Biaya Penginapan (Harga × Malam × Kamar)', () {
      final cost = Sc3Calculator.calculateAccommodationCost(
        pricePerNight: 450000,
        nights: 2,
        rooms: 1,
      );
      expect(cost, 900000);
    });

    test('SC3 #5 Biaya Tiket (Harga Tiket × Pengunjung)', () {
      final cost = Sc3Calculator.calculateTicketCost(
        ticketPrice: 50000,
        visitorCount: 4,
      );
      expect(cost, 200000);
    });

    test('SC3 #6 Sisa Anggaran (Total Anggaran - Pengeluaran Aktual)', () {
      expect(
        Sc3Calculator.calculateRemainingBudget(
          totalBudget: 3000000,
          actualExpense: 2400000,
        ),
        600000,
      );
      expect(
        Sc3Calculator.calculateRemainingBudget(
          totalBudget: 2000000,
          actualExpense: 2350000,
        ),
        -350000,
      );
    });

    test('SC3 #7 Persentase Penggunaan Anggaran + kondisi anggaran nol', () {
      expect(
        Sc3Calculator.calculateBudgetUsagePercentage(
          actualExpense: 2400000,
          totalBudget: 3000000,
        ),
        closeTo(80.0, 0.001),
      );
      expect(
        Sc3Calculator.calculateBudgetUsagePercentage(
          actualExpense: 0,
          totalBudget: 0,
        ),
        0.0,
      );
      expect(
        Sc3Calculator.calculateBudgetUsagePercentage(
          actualExpense: 50000,
          totalBudget: 0,
        ),
        100.0,
      );
    });

    test('SC3 #8 Jarak Haversine (Monas Jakarta ke Gedung Sate Bandung)', () {
      final distKm = Sc3Calculator.calculateHaversineDistanceKm(
        startLat: -6.1754,
        startLon: 106.8272,
        endLat: -6.9025,
        endLon: 107.6188,
      );
      // Perhitungan manual: ~119.2 km garis lurus
      expect(distKm, closeTo(119.2, 1.0));
    });

    test('SC3 #9 Estimasi Waktu Matematis (Waktu = Jarak / Kecepatan)', () {
      final hours = Sc3Calculator.calculateMathematicalTravelTimeHours(
        distanceKm: 150,
        speedKmh: 60,
      );
      expect(hours, 2.5);
      expect(
        () => Sc3Calculator.calculateMathematicalTravelTimeHours(
          distanceKm: 100,
          speedKmh: 0,
        ),
        throwsArgumentError,
      );
    });

    test('SC3 #10 Rekomendasi Destinasi Termurah (MIN + tie-break rating)', () {
      final list = [
        _dest(
          id: '1',
          name: 'Kawah Putih',
          ticketPrice: 30000,
          rating: 4.8,
          lat: -7.1662,
          lon: 107.4021,
        ),
        _dest(
          id: '2',
          name: 'Alun-Alun Bandung',
          ticketPrice: 10000,
          rating: 4.5,
          lat: -6.9218,
          lon: 107.6071,
        ),
        _dest(
          id: '3',
          name: 'Taman Balai Kota',
          ticketPrice: 10000,
          rating: 4.9,
          lat: -6.9125,
          lon: 107.6097,
        ),
      ];
      final cheapest = Sc3Calculator.findCheapestDestination(list);
      expect(cheapest?.id, '3');
      expect(Sc3Calculator.findCheapestDestination(const []), isNull);
    });

    test('SC3 #11 Sorting dan Ranking (4 kriteria)', () {
      final list = [
        _dest(
          id: 'a',
          name: 'Jauh Murah',
          ticketPrice: 15000,
          rating: 4.2,
          lat: -7.7956,
          lon: 110.3695,
        ),
        _dest(
          id: 'b',
          name: 'Dekat Mahal Rating Tinggi',
          ticketPrice: 75000,
          rating: 4.9,
          lat: -6.2000,
          lon: 106.8500,
        ),
        _dest(
          id: 'c',
          name: 'Sedang',
          ticketPrice: 35000,
          rating: 4.6,
          lat: -6.5971,
          lon: 106.8060,
        ),
      ];

      final byPrice = Sc3Calculator.sortDestinations(
        list,
        mode: DestinationSortMode.cheapestPrice,
      );
      expect(byPrice.first.id, 'a');

      final byRating = Sc3Calculator.sortDestinations(
        list,
        mode: DestinationSortMode.highestRating,
      );
      expect(byRating.first.id, 'b');

      final byDistance = Sc3Calculator.sortDestinations(
        list,
        mode: DestinationSortMode.nearestDistance,
        userLat: -6.1754,
        userLon: 106.8272,
      );
      expect(byDistance.first.id, 'b');

      final byEstCost = Sc3Calculator.sortDestinations(
        list,
        mode: DestinationSortMode.lowestEstimatedCost,
        userLat: -6.1754,
        userLon: 106.8272,
        participantCount: 2,
      );
      expect(byEstCost.first.id, 'b');
    });

    test('SC3 #12 Logika Kondisi Anggaran (IF-ELSE urutan benar)', () {
      expect(
        Sc3Calculator.evaluateBudgetStatus(
          actualExpense: 2500000,
          totalBudget: 2000000,
        ),
        BudgetHealthStatus.overBudget,
      );
      expect(
        Sc3Calculator.evaluateBudgetStatus(
          actualExpense: 1600000,
          totalBudget: 2000000,
        ),
        BudgetHealthStatus.nearLimit,
      );
      expect(
        Sc3Calculator.evaluateBudgetStatus(
          actualExpense: 1599999,
          totalBudget: 2000000,
        ),
        BudgetHealthStatus.safe,
      );
    });

    test('Fitur Tambahan SC3 (Rata-rata, Penghematan, Durasi, Optimasi Urutan)',
        () {
      expect(
        Sc3Calculator.calculateAverageExpense(totalExpense: 900000, count: 3),
        300000,
      );
      expect(
        Sc3Calculator.calculateSavingsPercentage(
          estimatedTotal: 2000000,
          actualTotal: 1600000,
        ),
        20.0,
      );
      expect(
        Sc3Calculator.calculateTripDurationDays(
          startDate: DateTime(2026, 12, 20),
          endDate: DateTime(2026, 12, 22),
        ),
        3,
      );

      final items = [
        _dest(
          id: 'far',
          name: 'Surabaya',
          ticketPrice: 20000,
          rating: 4.5,
          lat: -7.2575,
          lon: 112.7521,
        ),
        _dest(
          id: 'near',
          name: 'Bogor',
          ticketPrice: 20000,
          rating: 4.5,
          lat: -6.5971,
          lon: 106.8060,
        ),
        _dest(
          id: 'mid',
          name: 'Bandung',
          ticketPrice: 20000,
          rating: 4.5,
          lat: -6.9175,
          lon: 107.6191,
        ),
      ];
      final ordered = Sc3Calculator.optimizeVisitOrder(
        startLat: -6.1754,
        startLon: 106.8272,
        items: items,
        getLat: (d) => d.latitude,
        getLon: (d) => d.longitude,
      );
      expect(ordered.map((e) => e.id).toList(), ['near', 'mid', 'far']);
    });

    test(
        'Fitur SC3 Lanjutan (PP/Sekali Jalan, BBM Kendaraan, Batas Harian, ETA, Ranking Multi-Kriteria SAW)',
        () {
      // 1. Jarak PP vs Sekali Jalan
      expect(
        Sc3Calculator.calculateEffectiveDistanceKm(
          oneWayDistanceKm: 120,
          isRoundTrip: true,
        ),
        240,
      );

      // 2. Kebutuhan & Biaya BBM Mobil (240 km / 12 km/L = 20 L × Rp 10.000 + Rp 50.000 tol = Rp 250.000)
      final liters = Sc3Calculator.calculateFuelLitersNeeded(
        totalDistanceKm: 240,
        kmPerLiter: VehiclePreset.mobil.kmPerLiter,
      );
      expect(liters, 20.0);

      final fuelCost = Sc3Calculator.calculateFuelTransportCost(
        totalDistanceKm: 240,
        kmPerLiter: VehiclePreset.mobil.kmPerLiter,
        fuelPricePerLiter: 10000,
        tollAndParking: 50000,
      );
      expect(fuelCost, 250000);

      // 3. Batas Belanja Harian (sisa Rp 600.000 / 3 hari = Rp 200.000/hari)
      expect(
        Sc3Calculator.calculateDailyBudgetAllowance(
          remainingBudget: 600000,
          durationDays: 3,
        ),
        200000,
      );

      // 4. Estimasi Jam Tiba (berangkat 07:00, jarak 120 km, kecepatan 60 km/j -> 09:00)
      final eta = Sc3Calculator.calculateEstimatedArrivalTime(
        departureTime: DateTime(2026, 12, 15, 7, 0),
        distanceKm: 120,
        speedKmh: 60,
      );
      expect(eta.hour, 9);
      expect(eta.minute, 0);

      // 5. Ranking Multi-Kriteria SAW (Harga 40%, Rating 35%, Jarak 25%)
      final ranked = Sc3Calculator.rankDestinationsMultiCriteria(
        destinations: [
          _dest(
            id: 'mahal_jauh',
            name: 'Mahal & Jauh',
            ticketPrice: 150000,
            rating: 4.0,
            lat: -7.7956,
            lon: 110.3695,
          ),
          _dest(
            id: 'worth_it',
            name: 'Murah, Dekat, Rating Tinggi',
            ticketPrice: 15000,
            rating: 4.9,
            lat: -6.5971,
            lon: 106.8060,
          ),
        ],
        originLat: -6.1754,
        originLon: 106.8272,
      );
      expect(ranked.first.destination.id, 'worth_it');
      expect(ranked.first.score, greaterThan(ranked.last.score));
    });
  });
}
