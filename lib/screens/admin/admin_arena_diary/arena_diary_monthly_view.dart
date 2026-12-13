import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../app_colours.dart';
import '../../../models/booking.dart';
import '../admin_calendar/add_available_slot_screen.dart';
import '../admin_bookings/add_booking_screen.dart';
import '../admin_home/add_event_screen.dart';

/// Monthly arena diary: a real calendar grid with real bookings
/// from tblBooking (via the linked tblEvent / tblSession date).
/// Cancelled bookings do not count.
///
/// Month navigation: chevrons move a month at a time and a "Today"
/// button jumps back to the current month.
///
/// Tappable days: tapping a day opens a pop-up with that day's
/// bookings and blocked times, or "Nothing on this day" when it
/// is empty. The pop-up buttons add a booking, add an event, or
/// block time. Blocked times come from tblBlockedHours.
class ArenaDiaryMonthlyView extends StatefulWidget {
  const ArenaDiaryMonthlyView({super.key});

  @override
  State<ArenaDiaryMonthlyView> createState() => _ArenaDiaryMonthlyViewState();
}

class _ArenaDiaryMonthlyViewState extends State<ArenaDiaryMonthlyView> {
  late Future<_MonthData> _future;
  late DateTime _displayedMonth;
  int? _selectedDay;

  static const List<String> _monthNames = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  static const List<String> _weekdays = [
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
  ];

  bool get _isCurrentMonth {
    final now = DateTime.now();
    return _displayedMonth.year == now.year &&
        _displayedMonth.month == now.month;
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _displayedMonth = DateTime(now.year, now.month, 1);
    _selectedDay = now.day;
    _future = _loadMonth(_displayedMonth);
  }

  void _goToMonth(int offset) {
    final next = DateTime(
      _displayedMonth.year,
      _displayedMonth.month + offset,
      1,
    );
    setState(() {
      _displayedMonth = next;
      final now = DateTime.now();
      _selectedDay = (next.year == now.year && next.month == now.month)
          ? now.day
          : null;
      _future = _loadMonth(next);
    });
  }

  void _goToToday() {
    final now = DateTime.now();
    final current = DateTime(now.year, now.month, 1);
    setState(() {
      _displayedMonth = current;
      _selectedDay = now.day;
      _future = _loadMonth(current);
    });
  }

  Future<_MonthData> _loadMonth(DateTime month) async {
    final client = Supabase.instance.client;
    final rows = await client
        .from('tblBooking')
        .select('BookingID, UserID, SessionID, EventID, NumberOfPeople, Status, ConfirmedDate, ExternalName');

    final bookings = (rows as List)
        .map((row) => Booking.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList();

    final userIds = bookings
        .map((b) => b.userId)
        .whereType<String>()
        .toSet()
        .toList();
    final Map<String, String> namesById = {};
    if (userIds.isNotEmpty) {
      final userRows = await client
          .from('tblUser')
          .select('UserID, FirstName, Surname')
          .inFilter('UserID', userIds);
      for (final row in (userRows as List)) {
        final map = Map<String, dynamic>.from(row as Map);
        final name =
            '${map['FirstName'] ?? ''} ${map['Surname'] ?? ''}'.trim();
        if (name.isNotEmpty) namesById[map['UserID'].toString()] = name;
      }
    }

    final byDay = <int, List<_DayBooking>>{};
    for (final booking in bookings) {
      if (booking.status == 'Cancelled') continue;
      final resolved = await Booking.resolveDisplayInfo(booking);
      final date = resolved.sessionOrEventDate;
      if (date == null) continue;
      if (date.year != month.year || date.month != month.month) continue;
      final rider = (booking.userId != null && namesById.containsKey(booking.userId))
          ? namesById[booking.userId]!
          : (booking.externalName ?? 'Customer');
      (byDay[date.day] ??= []).add(_DayBooking(
        time: resolved.sessionOrEventTime ?? 'Time to be confirmed',
        title: resolved.sessionOrEventName ?? 'April Farm Booking',
        rider: rider,
      ));
    }

    final monthStart =
        '${month.year}-${month.month.toString().padLeft(2, '0')}-01';
    final nextMonth = DateTime(month.year, month.month + 1, 1);
    final monthEnd =
        '${nextMonth.year}-${nextMonth.month.toString().padLeft(2, '0')}-01';
    final blockedRows = await client
        .from('tblBlockedHours')
        .select('Date, StartTime, EndTime, Reason')
        .gte('Date', monthStart)
        .lt('Date', monthEnd);
    final blockedByDay = <int, List<_BlockedTime>>{};
    for (final row in (blockedRows as List)) {
      final map = Map<String, dynamic>.from(row as Map);
      final date = DateTime.tryParse(map['Date'].toString());
      if (date == null) continue;
      String shortTime(Object? value) {
        final text = value.toString();
        return text.length >= 5 ? text.substring(0, 5) : text;
      }
      (blockedByDay[date.day] ??= []).add(_BlockedTime(
        label:
            '${shortTime(map['StartTime'])} to ${shortTime(map['EndTime'])}',
        reason: (map['Reason'] ?? 'Blocked').toString(),
      ));
    }

    return _MonthData(bookings: byDay, blocked: blockedByDay);
  }

  void _showDayPopUp(
    int day,
    List<_DayBooking> dayBookings,
    List<_BlockedTime> dayBlocked,
  ) {
    final monthName = _monthNames[_displayedMonth.month - 1];
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.textSecondary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '$day $monthName ${_displayedMonth.year}',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                if (dayBookings.isEmpty && dayBlocked.isEmpty)
                  const Text(
                    'Nothing on this day',
                    style: TextStyle(
                        color: AppColors.textSecondary, fontSize: 14),
                  ),
                ...dayBookings.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _buildDayBooking(entry),
                  ),
                ),
                ...dayBlocked.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.block,
                              color: AppColors.textSecondary),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Blocked ${entry.label}',
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  entry.reason,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                _popUpButton(
                  sheetContext,
                  icon: Icons.add,
                  label: 'Add booking',
                  screen: const AddBookingScreen(),
                ),
                const SizedBox(height: 10),
                _popUpButton(
                  sheetContext,
                  icon: Icons.event,
                  label: 'Add event',
                  screen: const AddEventScreen(),
                ),
                const SizedBox(height: 10),
                _popUpButton(
                  sheetContext,
                  icon: Icons.block,
                  label: 'Block time',
                  screen: const BlockCustomHoursScreen(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _popUpButton(
    BuildContext sheetContext, {
    required IconData icon,
    required String label,
    required Widget screen,
  }) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () async {
          Navigator.pop(sheetContext);
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => screen),
          );
          if (mounted) {
            setState(() {
              _future = _loadMonth(_displayedMonth);
            });
          }
        },
        icon: Icon(icon),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryOrange,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final monthName = _monthNames[_displayedMonth.month - 1];
    final firstDay =
        DateTime(_displayedMonth.year, _displayedMonth.month, 1);
    final daysInMonth =
        DateTime(_displayedMonth.year, _displayedMonth.month + 1, 0).day;
    final firstWeekdayOffset = firstDay.weekday - 1;
    final totalCells = firstWeekdayOffset + daysInMonth;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 16, 8, 0),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Previous month',
                onPressed: () => _goToMonth(-1),
                icon: const Icon(
                  Icons.chevron_left,
                  color: AppColors.primaryOrange,
                ),
              ),
              Expanded(
                child: Text(
                  '$monthName ${_displayedMonth.year}',
                  textAlign: TextAlign.center,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                onPressed: () => _goToMonth(1),
                icon: const Icon(
                  Icons.chevron_right,
                  color: AppColors.primaryOrange,
                ),
              ),
              TextButton(
                onPressed: _isCurrentMonth ? null : _goToToday,
                child: const Text(
                  'Today',
                  style: TextStyle(color: AppColors.primaryOrange),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<_MonthData>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(
                      color: AppColors.primaryOrange),
                );
              }
              final bookings = snapshot.data?.bookings ?? {};
              final blocked = snapshot.data?.blocked ?? {};
              final hasError = snapshot.hasError;

              String bookingLabel(int count) =>
                  count == 1 ? '1 booking' : '$count bookings';

              return ListView(
                padding: const EdgeInsets.all(16.0),
                children: [
                  if (hasError)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text(
                        'Could not load bookings for this month.',
                        style: TextStyle(
                            color: AppColors.textSecondary, fontSize: 13),
                      ),
                    ),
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
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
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
                      final dayBookings = bookings[day];
                      final count = dayBookings?.length ?? 0;
                      final hasBooking = count > 0;
                      final hasBlocked = (blocked[day] ?? []).isNotEmpty;
                      final isSelected = _selectedDay == day;
                      return InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          setState(() {
                            _selectedDay = day;
                          });
                          _showDayPopUp(
                            day,
                            bookings[day] ?? [],
                            blocked[day] ?? [],
                          );
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primaryOrange
                                    .withValues(alpha: 0.3)
                                : hasBooking
                                    ? AppColors.primaryOrange
                                        .withValues(alpha: 0.15)
                                    : AppColors.cardSurface,
                            borderRadius: BorderRadius.circular(10),
                            border: isSelected
                                ? Border.all(
                                    color: AppColors.primaryOrange,
                                    width: 2,
                                  )
                                : hasBooking
                                    ? Border.all(
                                        color: AppColors.primaryOrange
                                            .withValues(alpha: 0.3),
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
                              if (hasBlocked && !hasBooking)
                                const Padding(
                                  padding: EdgeInsets.only(top: 4),
                                  child: Icon(
                                    Icons.block,
                                    size: 14,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              if (hasBooking)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Container(
                                    width: 20,
                                    height: 20,
                                    decoration: const BoxDecoration(
                                      color: AppColors.primaryOrange,
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      '$count',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  if (_selectedDay != null) ...[
                    Text(
                      'Bookings on $_selectedDay $monthName',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if ((bookings[_selectedDay] ?? []).isEmpty)
                      const Text(
                        'No bookings on this day',
                        style: TextStyle(
                            color: AppColors.textSecondary, fontSize: 13),
                      )
                    else
                      ...bookings[_selectedDay]!.map(
                        (entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _buildDayBooking(entry),
                        ),
                      ),
                  ] else ...[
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
                        style: TextStyle(
                            color: AppColors.textSecondary, fontSize: 13),
                      )
                    else
                      ...(bookings.keys.toList()..sort()).map(
                        (day) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _buildDaySummary(
                              'Day $day', bookingLabel(bookings[day]!.length)),
                        ),
                      ),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDayBooking(_DayBooking entry) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.primaryOrange.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.time,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: const TextStyle(
                    color: AppColors.primaryOrange,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  entry.title,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  entry.rider,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const Icon(
            Icons.check_circle_outline,
            color: AppColors.statusGreen,
          ),
        ],
      ),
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

class _MonthData {
  final Map<int, List<_DayBooking>> bookings;
  final Map<int, List<_BlockedTime>> blocked;

  const _MonthData({required this.bookings, required this.blocked});
}

class _BlockedTime {
  final String label;
  final String reason;

  const _BlockedTime({required this.label, required this.reason});
}

class _DayBooking {
  final String time;
  final String title;
  final String rider;

  const _DayBooking({
    required this.time,
    required this.title,
    required this.rider,
  });
}