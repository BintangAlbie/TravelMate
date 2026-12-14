import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/booking_model.dart';
import '../../../data/services/booking_service.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';

/// Halaman daftar tiket / pendaftaran wisata online milik Wisatawan.
class MyBookingsScreen extends StatelessWidget {
  const MyBookingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.ofContext(context);
    final user = context.watch<AuthProvider>().currentUser;
    final bookingService = BookingService();

    return GlassScaffold(
      background: ColoredBox(color: palette.canvas),
      extendBody: false,
      appBar: GlassAppBar(
        title: const Text('Tiket Online Saya'),
        leading: GlassIconButton(
          icon: Icon(CupertinoIcons.back, color: palette.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: user == null
          ? const SizedBox.shrink()
          : StreamBuilder<List<BookingModel>>(
              stream: bookingService.watchUserBookings(user.uid),
              builder: (context, snapshot) {
                final items = snapshot.data ?? const [];
                if (items.isEmpty) {
                  return const EmptyStateView(
                    icon: CupertinoIcons.ticket,
                    title: 'Belum Ada Tiket Online',
                    message:
                        'Buka detail destinasi wisata di tab Jelajah lalu pilih Daftar / Pesan Tiket Online.',
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(AppSpace.md),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final b = items[index];
                    final checkedIn = b.status == BookingStatus.checkedIn;
                    return Container(
                      padding: const EdgeInsets.all(AppSpace.md),
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(AppRadius.card),
                        border: Border.all(color: palette.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                b.bookingCode,
                                style: TextStyle(
                                  color: palette.accent,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const Spacer(),
                              StatusBadge(
                                label: b.status.label,
                                icon: checkedIn
                                    ? CupertinoIcons.checkmark_seal_fill
                                    : CupertinoIcons.ticket_fill,
                                backgroundColor: checkedIn
                                    ? palette.success
                                    : palette.surfaceMuted,
                                foregroundColor: checkedIn
                                    ? palette.onSuccess
                                    : palette.textPrimary,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            b.destinationName,
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tanggal: ${AppFormatters.date(b.visitDate)} • ${b.visitorCount} pengunjung',
                            style: TextStyle(
                              color: palette.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Total Dibayar: ${AppFormatters.currency(b.totalPrice)}',
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
