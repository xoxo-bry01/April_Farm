import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app_colours.dart';
import '../../providers/booking_provider.dart';
import 'booking_success_screen.dart';

const List<String> _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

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

class _BookingConfirmationScreenState extends State<BookingConfirmationScreen> {
  bool _isConfirming = false;
  bool _isLoadingSession = true;

  // The real session (a row in tblSession) this booking will be linked to.
  String? _sessionId;
  String? _dateText;
  double? _price;

  @override
  void initState() {
    super.initState();
    _loadSession();
  }

  /// "09:30 AM - 10:30 AM" -> "09:30:00" (the slot's start time).
  String? _slotStartTime(String slot) {
    final match = RegExp(r'^\s*(\d{1,2}):(\d{2})\s*(AM|PM)', caseSensitive: false)
        .firstMatch(slot);
    if (match == null) return null;
    var hour = int.parse(match.group(1)!);
    final minute = match.group(2)!;
    final isPm = match.group(3)!.toUpperCase() == 'PM';
    if (isPm && hour != 12) hour += 12;
    if (!isPm && hour == 12) hour = 0;
    return '${hour.toString().padLeft(2, '0')}:$minute:00';
  }

  /// Finds the next available session for this service and time slot.
  Future<void> _loadSession() async {
    try {
      final client = Supabase.instance.client;

      final type = await client
          .from('tblSessionType')
          .select('SessionTypeID')
          .eq('SessionType', widget.serviceTitle)
          .maybeSingle();

      if (type == null) {
        if (!mounted) return;
        setState(() => _isLoadingSession = false);
        return;
      }

      final now = DateTime.now();
      final today =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      var query = client
          .from('tblSession')
          .select('SessionID, Date, SessionPrice')
          .eq('SessionTypeID', type['SessionTypeID'])
          .gte('Date', today);

      final start = _slotStartTime(widget.timeSlot);
      if (start != null) {
        query = query.eq('StartTime', start);
      }

      final session =
          await query.order('Date', ascending: true).limit(1).maybeSingle();

      if (!mounted) return;
      if (session == null) {
        setState(() => _isLoadingSession = false);
        return;
      }

      final date = DateTime.tryParse(session['Date']?.toString() ?? '');
      setState(() {
        _sessionId = session['SessionID'].toString();
        _dateText = date == null
            ? null
            : '${_weekdays[date.weekday - 1]} ${date.day} ${_months[date.month - 1]} ${date.year}';
        _price = (session['SessionPrice'] as num?)?.toDouble();
        _isLoadingSession = false;
      });
    } catch (e) {
      debugPrint('Could not load a session for ${widget.serviceTitle}: $e');
      if (!mounted) return;
      setState(() => _isLoadingSession = false);
    }
  }

  /// Saves the booking to tblBooking. Only navigates to the success
  /// screen when the insert actually succeeds; on failure a SnackBar is
  /// shown and the user stays here to try again.
  Future<void> _confirmBooking() async {
    if (_isConfirming || _sessionId == null) return;
    setState(() => _isConfirming = true);
    try {
      await context.read<BookingProvider>().addCustomerBooking(
            numberOfPeople: widget.numberOfPeople,
            sessionId: _sessionId,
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
      // The technical detail only shows while developing (flutter run).
      final detail = kDebugMode ? ': $e' : '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save your booking$detail'),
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
    final canConfirm = !_isLoadingSession && _sessionId != null;

    String dateValue;
    if (_isLoadingSession) {
      dateValue = 'Checking availability...';
    } else if (_sessionId == null) {
      dateValue = 'Not available';
    } else {
      dateValue = _dateText ?? 'Date to be confirmed';
    }

    final priceValue = _price == null
        ? '-'
        : (_price == 0 ? 'Free' : '£${_price!.toStringAsFixed(2)}');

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
                  _buildSummaryRow('Date', dateValue),
                  const SizedBox(height: 10),
                  _buildSummaryRow('Time Slot', widget.timeSlot),
                  const SizedBox(height: 10),
                  _buildSummaryRow('Guests', '${widget.numberOfPeople}'),
                  const SizedBox(height: 10),
                  _buildSummaryRow(
                    'Total Price',
                    priceValue,
                    isHighlighted: true,
                  ),
                ],
              ),
            ),
            if (!_isLoadingSession && _sessionId == null) ...[
              const SizedBox(height: 16),
              const Text(
                'There is no availability for this time yet. Please go back and choose another time slot.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ],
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
                onPressed: (_isConfirming || !canConfirm) ? null : _confirmBooking,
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