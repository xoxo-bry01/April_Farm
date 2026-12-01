import 'package:flutter/material.dart';
import '../../app_colours.dart';
import '../../providers/booking_provider.dart';
import 'package:provider/provider.dart';
import 'booking_success_screen.dart';

class BookingConfirmationScreen extends StatefulWidget {
  final String serviceTitle;

  /// Time slot picked earlier in the flow, e.g. '09:30 AM - 10:30 AM'.
  final String timeSlot;

  /// Saved as tblBooking.NumberOfPeople.
  final int numberOfPeople;

  const BookingConfirmationScreen({
    super.key,
    required this.serviceTitle,
    this.timeSlot = '09:30 AM - 10:30 AM',
    this.numberOfPeople = 1,
  });

  @override
  State<BookingConfirmationScreen> createState() =>
      _BookingConfirmationScreenState();
}

class _BookingConfirmationScreenState
    extends State<BookingConfirmationScreen> {
  bool _isConfirming = false;

  /// Saves the booking to tblBooking. Only navigates to the success
  /// screen when the insert actually succeeds; on failure a SnackBar is
  /// shown and the user stays here to try again.
  Future<void> _confirmBooking() async {
    if (_isConfirming) return;
    setState(() => _isConfirming = true);

    try {
      await context.read<BookingProvider>().addCustomerBooking(
            numberOfPeople: widget.numberOfPeople,
          );

      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const BookingSuccessScreen(),
        ),
        (route) => route.isFirst,
      );
    } catch (e) {
      debugPrint('Failed to save booking to tblBooking: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not save your booking. Please check your connection and try again.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isConfirming = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Confirm Booking',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.serviceTitle,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Divider(color: AppColors.textSecondary, height: 24),
                  _buildSummaryRow('Date', 'Tomorrow, 15 Sep'),
                  const SizedBox(height: 10),
                  _buildSummaryRow('Time Slot', widget.timeSlot),
                  const SizedBox(height: 10),
                  _buildSummaryRow(
                    'Guests',
                    '${widget.numberOfPeople}',
                  ),
                  const SizedBox(height: 10),
                  _buildSummaryRow('Location', 'Main Outdoor Arena'),
                  const SizedBox(height: 10),
                  _buildSummaryRow(
                    'Total Price',
                    '£25.00',
                    isHighlighted: true,
                  ),
                ],
              ),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryOrange,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _isConfirming ? null : _confirmBooking,
                child: _isConfirming
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Confirm & Pay',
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
    );
  }

  Widget _buildSummaryRow(
    String label,
    String value, {
    bool isHighlighted = false,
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
            color: isHighlighted
                ? AppColors.primaryOrange
                : AppColors.textPrimary,
            fontSize: 14,
            fontWeight: isHighlighted ? FontWeight.bold : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
