import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../app_colours.dart';
import '../../../models/booking.dart';

/// Weekly arena diary: real booking counts for each day of this week
/// (Monday to Sunday), from tblBooking via the linked tblEvent /
/// tblSession date. Cancelled bookings do not count.
class ArenaDiaryWeeklyView extends StatefulWidget {
  const ArenaDiaryWeeklyView({super.key});

  @override
  State<ArenaDiaryWeeklyView> createState() => _ArenaDiaryWeeklyViewState();
}

class _ArenaDiaryWeeklyViewState extends State<ArenaDiaryWeeklyView> {
  late Future<Map<DateTime, int>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadWeek();
  }

  Future<Map<DateTime, int>> _loadWeek() async {
    final rows = await Supabase.instance.client
        .from('tblBooking')
        .select('BookingID, UserID, SessionID, EventID, NumberOfPeople, Status, ConfirmedDate, ExternalName');

    final counts = <DateTime, int>{};
    for (final row in (rows as List)) {
      final booking =
          Booking.fromJson(Map<String, dynamic>.from(row as Map));
      if (booking.status == 'Cancelled') continue;
      final resolved = await Booking.resolveDisplayInfo(booking);
      final date = resolved.sessionOrEventDate;
      if (date == null) continue;
      final key = DateTime(date.year, date.month, date.day);
      counts[key] = (counts[key] ?? 0) + 1;
    }
    return counts;
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    const weekdays = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday',
      'Friday', 'Saturday', 'Sunday',
    ];

    return FutureBuilder<Map<DateTime, int>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primaryOrange),
          );
        }
        if (snapshot.hasError) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Could not load the diary. Please try again.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 15),
              ),
            ),
          );
        }
        final counts = snapshot.data ?? {};
        return ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            for (int i = 0; i < 7; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _buildDaySummary(
                  '${weekdays[i]} ${monday.add(Duration(days: i)).day}',
                  counts[monday.add(Duration(days: i))] ?? 0,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildDaySummary(String day, int count) {
    final info = count == 0
        ? 'No bookings'
        : count == 1
            ? '1 booking'
            : '$count bookings';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            day,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          Text(
            info,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
