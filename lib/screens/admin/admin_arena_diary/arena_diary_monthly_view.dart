import 'package:material_ui/material_ui.dart';
import '../../../app_colours.dart';

class ArenaDiaryMonthlyView extends StatelessWidget {
  const ArenaDiaryMonthlyView({super.key});

  static const Map<int, String> _bookings = {
    3: '2 bookings',
    5: 'Full',
    12: '3 bookings',
    19: '1 booking',
    26: 'Full',
  };

  static const List<String> _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> _weekdays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monthName = _monthNames[now.month - 1];
    final firstDay = DateTime(now.year, now.month, 1);
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    // Monday = 1, so 0 blank cells when the month starts on a Monday.
    final firstWeekdayOffset = firstDay.weekday - 1;
    final totalCells = firstWeekdayOffset + daysInMonth;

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
            final booking = _bookings[day];
            final hasBooking = booking != null;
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
                        booking,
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
        ..._bookings.entries.map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _buildDaySummary('Day ${entry.key}', entry.value),
          ),
        ),
      ],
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
