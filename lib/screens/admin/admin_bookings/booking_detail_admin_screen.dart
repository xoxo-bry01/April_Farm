import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../app_colours.dart';
import 'cancel_booking_admin_screen.dart';
import 'edit_booking_admin_screen.dart';

class BookingDetailAdminScreen extends StatelessWidget {
  final Map<String, String>? bookingData;

  const BookingDetailAdminScreen({super.key, this.bookingData});

  @override
  Widget build(BuildContext context) {
    final String rider = bookingData?['rider'] ?? 'Customer';
    // The display code (BK-XXXX) is only for the title. The real
    // BookingID uuid is in bookingData['bookingId'] and is what
    // the cancel screen uses to update tblBooking.
    final String displayId = bookingData?['id'] ?? 'Booking';
    final String realBookingId = bookingData?['bookingId'] ?? '';
    final String arena = bookingData?['arena'] ?? 'April Farm Booking';
    final String date = bookingData?['date'] ?? 'Date to be confirmed';
    final String time = bookingData?['time'] ?? 'Time to be confirmed';
    final String status = bookingData?['status'] ?? 'Confirmed';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          displayId,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit, color: AppColors.primaryOrange),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      EditBookingAdminScreen(bookingData: bookingData),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    _buildDetailRow('Rider Name', rider),
                    const Divider(color: Colors.white10, height: 24),
                    _buildDetailRow('Facility', arena),
                    const Divider(color: Colors.white10, height: 24),
                    _buildDetailRow('Date', date),
                    const Divider(color: Colors.white10, height: 24),
                    _buildDetailRow('Time Slot', time),
                    const Divider(color: Colors.white10, height: 24),
                    _buildDetailRow('Status', status, isHighlight: true),
                  ],
                ),
              ),
              const Spacer(),

              // An already-cancelled booking can't be cancelled again —
              // otherwise it logs a second "cancelled just now" entry.
              if (status == 'Cancelled')
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'This booking has been cancelled.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  ),
                )
              else
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () async {
                      final cancelled = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CancelBookingAdminScreen(
                              bookingId: realBookingId),
                        ),
                      );
                      // If it was really cancelled, go back to the
                      // bookings list so it reloads without this booking.
                      if (cancelled == true && context.mounted) {
                        Navigator.pop(context, true);
                      }
                    },
                    child: const Text(
                      'Cancel Booking',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    String label,
    String value, {
    bool isHighlight = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        ),
        Text(
          value,
          style: TextStyle(
            color: isHighlight
                ? AppColors.primaryOrange
                : AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}