import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../app_colours.dart';
import '../../../models/booking.dart';

/// Monthly arena diary: a real calendar grid for the current month,
/// with real booking counts per day from tblBooking (via the linked
/// tblEvent / tblSession date). Cancelled bookings do not count.
class ArenaDiaryMonthlyView extends StatefulWidget {
  const ArenaDiaryMonthlyView({super.key});

  @override
  State<ArenaDiaryMonthlyView> createState() => _ArenaDiaryMonthlyViewState();
}

class _ArenaDiaryMonthlyViewState extends State<ArenaDiaryMonthlyView> {
  late Future<Map<int, int>> _future;

  static const List<String> _monthNames = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  static const List<String> _weekdays = [
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
  ];

  @override
  void initState() {
    super.initState();
    _future = _loadMonth();
  }

  Future<Map<int, int>> _loadMonth() async {
    final now = DateTime.now();
    final rows = await Supabase.instance.client
        .from('tblBooking')
        .select('BookingID, UserID, SessionID, EventID, NumberOfPeople, Status, ConfirmedDate, ExternalName');

    final counts = <int, int>{};
    for (final row in (rows as List)) {
      final booking =
          Booking.fromJson(Map<String, dynamic>.from(row as Map));
      if (booking.status == 'Cancelled') continue;
      final resolved = await Booking.resolveDisplayInfo(booking);
      final date = resolved.sessionOrEventDate;
      if (date == null) continue;
      if (date.year != now.year || date.month != now.month) continue;
      counts[date.day] = (counts[date.day] ?? 0) + 1;
    }
    return counts;
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monthName = _monthNames[now.month - 1];
    final firstDay = DateTime(now.year, now.month, 1);
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    // Monday = 1, so 0 blank cells when the month starts on a Monday.
    final firstWeekdayOffset = firstDay.weekday - 1;
    final totalCells = firstWeekdayOffset + daysInMonth;

    return FutureBuilder<Map<int, int>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primaryOrange),
          );
        }
        final bookings = snapshot.data ?? {};
        final hasError = snapshot.hasError;

        String bookingLabel(int count) =>
            count == 1 ? '1 booking' : '$count bookings';

        return ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            Text(
              '$monthName ${now.year}',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (hasError)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Could not load bookings for this month.',
                  style: TextStyle(
                      color: AppColors.textSecondary, fontSize: 13),
                ),
              ),
            const SizedBox(height: 16),
            Row(
              children: _weekdays
                  .map(
                    (day) => Expanded(
                      child: Center(
                        child: Text(
                          day,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                crossAxisSpacing: 6,
                mainAxisSpacing: 6,
                childAspectRatio: 0.75,
              ),
              itemCount: totalCells,
              itemBuilder: (context, index) {
                if (index < firstWeekdayOffset) {
                  return const SizedBox.shrink();
                }
                final day = index - firstWeekdayOffset + 1;
                final count = bookings[day];
                final hasBooking = count != null && count > 0;
                return Container(
                  decoration: BoxDecoration(
                    color: hasBooking
                        ? AppColors.primaryOrange.withValues(alpha: 0.15)
                        : AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(10),
                    border: hasBooking
                        ? Border.all(
                            color: AppColors.primaryOrange.withValues(
                              alpha: 0.3,
                            ),
                          )
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$day',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      if (hasBooking)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            bookingLabel(count ?? 0),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.primaryOrange,
                              fontSize: 9,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
            const Text(
              'Bookings this month',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            if (bookings.isEmpty)
              const Text(
                'No bookings this month yet',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              )
            else
              ...bookings.entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _buildDaySummary(
                      'Day ${entry.key}', bookingLabel(entry.value)),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildDaySummary(String day, String info) {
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
