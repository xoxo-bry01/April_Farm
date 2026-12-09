import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../app_colours.dart';
import '../../../models/booking.dart';
import '../../../services/activity_log.dart';

class CancelBookingAdminScreen extends StatefulWidget {
  final String? bookingId;

  const CancelBookingAdminScreen({super.key, this.bookingId});

  @override
  State<CancelBookingAdminScreen> createState() =>
      _CancelBookingAdminScreenState();
}

class _CancelBookingAdminScreenState extends State<CancelBookingAdminScreen> {
  final TextEditingController _reasonController = TextEditingController();
  bool _isCancelling = false;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  /// Loads the booking's display details (what it is, when, and who
  /// for) so the activity log can say what was actually cancelled.
  /// Falls back to a plain description when the details can't load —
  /// cancelling must never fail just because the details did.
  Future<String> _buildCancelDescription(String bookingId, String reason) async {
    try {
      final row = await Supabase.instance.client
          .from('tblBooking')
          .select('BookingID, UserID, SessionID, EventID, NumberOfPeople, Status, ConfirmedDate, ExternalName')
          .eq('BookingID', bookingId)
          .maybeSingle();
      if (row == null) return _plainDescription(reason);

      final booking = await Booking.resolveDisplayInfo(
          Booking.fromJson(Map<String, dynamic>.from(row as Map)));

      String rider = booking.externalName ?? 'Customer';
      final userId = booking.userId;
      if (userId != null) {
        final userRow = await Supabase.instance.client
            .from('tblUser')
            .select('FirstName, Surname')
            .eq('UserID', userId)
            .maybeSingle();
        if (userRow != null) {
          final name =
              '${userRow['FirstName'] ?? ''} ${userRow['Surname'] ?? ''}'.trim();
          if (name.isNotEmpty) rider = name;
        }
      }

      final name = booking.sessionOrEventName ?? 'April Farm Booking';
      final date = booking.sessionOrEventDate;
      final dateText =
          date == null ? '' : ', ${date.day}/${date.month}/${date.year}';
      final time = booking.sessionOrEventTime;
      final timeText = (time == null || time.isEmpty) ? '' : ', $time';
      final reasonText = reason.isEmpty ? '' : ' — Reason: $reason';
      return 'Cancelled booking: $name$dateText$timeText, for $rider$reasonText';
    } catch (e) {
      debugPrint('Could not load booking details for log: $e');
      return _plainDescription(reason);
    }
  }

  String _plainDescription(String reason) {
    return reason.isEmpty
        ? 'Cancelled a booking'
        : 'Cancelled a booking — Reason: $reason';
  }

  /// Safety net: never cancel (or log) a booking that is already
  /// cancelled. If the check itself fails, we carry on as normal
  /// rather than blocking a real cancellation.
  Future<bool> _isAlreadyCancelled(String bookingId) async {
    try {
      final row = await Supabase.instance.client
          .from('tblBooking')
          .select('Status')
          .eq('BookingID', bookingId)
          .maybeSingle();
      return (row?['Status']?.toString() ?? '') == 'Cancelled';
    } catch (e) {
      debugPrint('Could not check booking status: $e');
      return false;
    }
  }

  Future<void> _confirmCancellation() async {
    final bookingId = widget.bookingId ?? '';
    if (bookingId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not find this booking. Please try again.'),
        ),
      );
      return;
    }

    setState(() => _isCancelling = true);
    try {
      if (await _isAlreadyCancelled(bookingId)) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('This booking is already cancelled.')),
        );
        Navigator.pop(context, false);
        return;
      }
      final reason = _reasonController.text.trim();
      // Details first, so the log can say what was cancelled.
      final description = await _buildCancelDescription(bookingId, reason);
      // This is the bit that was missing: actually update tblBooking.
      await Supabase.instance.client
          .from('tblBooking')
          .update({'Status': 'Cancelled'}).eq('BookingID', bookingId);
      await logActivity('booking_cancelled', description,
          referenceId: bookingId);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking cancelled.')),
      );
      // true tells the detail screen (and the list behind it)
      // that the booking changed, so they reload.
      Navigator.pop(context, true);
    } catch (e) {
      debugPrint('Failed to cancel booking: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not cancel this booking. Please try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isCancelling = false);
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
          'Cancel Booking',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Cancellation Reason',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _reasonController,
                maxLines: 4,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Enter reason to notify rider...',
                  hintStyle: const TextStyle(color: AppColors.textSecondary),
                  filled: true,
                  fillColor: AppColors.cardSurface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const Spacer(),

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
                  onPressed: _isCancelling ? null : _confirmCancellation,
                  child: _isCancelling
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Confirm Cancellation',
                          style: TextStyle(
                            color: Colors.white,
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
}