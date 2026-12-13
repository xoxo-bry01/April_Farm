import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../app_colours.dart';
import '../../../models/booking.dart';

/// Real customer profile with their booking history.
class CustomerDetailScreen extends StatefulWidget {
  final String userId;
  final String name;
  final String email;
  final String username;

  const CustomerDetailScreen({
    super.key,
    required this.userId,
    required this.name,
    required this.email,
    required this.username,
  });

  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  List<_BookingLine> _bookings = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBookings();
  }

  Future<void> _loadBookings() async {
    try {
      final rows = await Supabase.instance.client
          .from('tblBooking')
          .select(
              'BookingID, UserID, SessionID, EventID, NumberOfPeople, Status, ConfirmedDate, ExternalName')
          .eq('UserID', widget.userId);
      final bookings = (rows as List)
          .map((row) => Booking.fromJson(Map<String, dynamic>.from(row as Map)))
          .toList();
      final lines = <_BookingLine>[];
      for (final booking in bookings) {
        final resolved = await Booking.resolveDisplayInfo(booking);
        lines.add(_BookingLine(
          title: resolved.sessionOrEventName ?? 'April Farm Booking',
          when: [
            if (resolved.sessionOrEventDate != null)
              '${resolved.sessionOrEventDate!.day}/${resolved.sessionOrEventDate!.month}/${resolved.sessionOrEventDate!.year}',
            if (resolved.sessionOrEventTime != null)
              resolved.sessionOrEventTime!,
          ].join(' '),
          status: booking.status ?? 'Confirmed',
        ));
      }
      if (!mounted) return;
      setState(() {
        _bookings = lines;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Could not load customer bookings: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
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
          'Customer Profile',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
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
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: AppColors.primaryOrange.withValues(
                      alpha: 0.2,
                    ),
                    child: Text(
                      widget.name.isEmpty
                          ? '?'
                          : widget.name[0].toUpperCase(),
                      style: const TextStyle(
                        color: AppColors.primaryOrange,
                        fontWeight: FontWeight.bold,
                        fontSize: 24,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.name,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.email,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                  const Divider(color: AppColors.textSecondary, height: 32),
                  _buildDetailRow(
                      'Email', widget.email.isEmpty ? 'Not set' : widget.email),
                  const SizedBox(height: 12),
                  _buildDetailRow(
                    'Username',
                    widget.username.isEmpty
                        ? 'Not set'
                        : '@${widget.username}',
                  ),
                  const SizedBox(height: 12),
                  _buildDetailRow('Account Status', 'Active'),
                  const SizedBox(height: 12),
                  _buildDetailRow('Total Bookings', '${_bookings.length}'),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Booking History',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (_isLoading)
              const Center(
                child: CircularProgressIndicator(
                  color: AppColors.primaryOrange,
                ),
              )
            else if (_bookings.isEmpty)
              const Text(
                'No bookings yet.',
                style: TextStyle(color: AppColors.textSecondary),
              )
            else
              ..._bookings.map(
                (line) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.cardSurface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                line.title,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              if (line.when.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  line.when,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Text(
                          line.status,
                          style: TextStyle(
                            color: line.status == 'Cancelled'
                                ? AppColors.textSecondary
                                : AppColors.primaryOrange,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }
}

class _BookingLine {
  final String title;
  final String when;
  final String status;

  const _BookingLine({
    required this.title,
    required this.when,
    required this.status,
  });
}