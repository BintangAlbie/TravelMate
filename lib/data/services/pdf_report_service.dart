import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/utils/formatters.dart';
import '../../core/utils/sc3_calculator.dart';
import '../models/budget_model.dart';
import '../models/expense_model.dart';
import '../models/trip_model.dart';

class PdfReportService {
  Future<void> exportTripReport({
    required TripModel trip,
    required List<BudgetModel> budgets,
    required List<ExpenseModel> expenses,
  }) async {
    final doc = pw.Document();

    final totalEstimated = budgets.fold<double>(
      0,
      (sum, item) => sum + item.estimatedAmount,
    );
    final totalActual = expenses.fold<double>(
      0,
      (sum, item) => sum + item.amount,
    );
    final remaining = Sc3Calculator.calculateRemainingBudget(
      totalBudget: trip.budget,
      actualExpense: totalActual,
    );
    final usagePct = Sc3Calculator.calculateBudgetUsagePercentage(
      actualExpense: totalActual,
      totalBudget: trip.budget,
    );
    final costPerPerson = Sc3Calculator.calculateCostPerPerson(
      totalCost: totalActual > 0 ? totalActual : totalEstimated,
      participantCount: trip.participantCount,
    );
    final healthStatus = Sc3Calculator.evaluateBudgetStatus(
      actualExpense: totalActual,
      totalBudget: trip.budget,
    );
    final durationDays = Sc3Calculator.calculateTripDurationDays(
      startDate: trip.startDate,
      endDate: trip.endDate,
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'LAPORAN PERJALANAN TRAVELMATE',
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(trip.tripName, style: const pw.TextStyle(fontSize: 13)),
                  ],
                ),
                pw.Text(
                  'Status: ${trip.status.label}',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            'Tanggal: ${AppFormatters.dateRange(trip.startDate, trip.endDate)} ($durationDays hari)  |  Peserta: ${trip.participantCount} orang',
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Ringkasan Finansial Perjalanan',
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: const ['Metrik', 'Nilai'],
            data: [
              ['Total Anggaran Trip', AppFormatters.currency(trip.budget)],
              ['Total Estimasi Budget', AppFormatters.currency(totalEstimated)],
              ['Total Pengeluaran Aktual', AppFormatters.currency(totalActual)],
              ['Sisa Anggaran', AppFormatters.currency(remaining)],
              ['Persentase Penggunaan', AppFormatters.percentage(usagePct)],
              ['Status Kondisi Anggaran', healthStatus.label],
              ['Biaya Rata-rata per Orang', AppFormatters.currency(costPerPerson)],
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            'Rincian Pengeluaran Aktual (${expenses.length} transaksi)',
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          if (expenses.isEmpty)
            pw.Text('Belum ada catatan pengeluaran untuk perjalanan ini.')
          else
            pw.TableHelper.fromTextArray(
              headers: const ['Tanggal', 'Kategori', 'Deskripsi', 'Nominal'],
              data: expenses
                  .map(
                    (e) => [
                      AppFormatters.date(e.expenseDate),
                      e.category.label,
                      e.description,
                      AppFormatters.currency(e.amount),
                    ],
                  )
                  .toList(),
            ),
        ],
      ),
    );

    await Printing.layoutPdf(
      onLayout: (_) async => doc.save(),
      name: 'Laporan_${trip.tripName.replaceAll(' ', '_')}.pdf',
    );
  }
}
