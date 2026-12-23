import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app_colours.dart';
import '../../models/booking.dart';
import 'booking_detail_screen.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  List<Booking> _allBookings = [];
  late DateTime _displayedMonth;
  int? _selectedDay;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    final now = DateTime.now();
    _displayedMonth = DateTime(now.year, now.month, 1);
    _selectedDay = now.day;
    _fetchBookings();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchBookings() async {
    setState(() => _isLoading = true);

    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        final response = await Supabase.instance.client
            .from('tblBooking')
            .select()
            .eq('UserID', user.id)
            .order('ConfirmedDate', ascending: false);

        final bookings = List<Map<String, dynamic>>.from(response)
            .map(Booking.fromJson)
            .toList();

        final resolved = <Booking>[];
        for (final booking in bookings) {
          resolved.add(await Booking.resolveDisplayInfo(booking));
        }

        if (mounted) {
          setState(() => _allBookings = resolved);
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to load bookings. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// Upcoming / Past is based on the linked session or event date when the
  /// booking has one. Bookings with no linked session/event have no
  /// scheduled date in tblBooking, so a live (not cancelled) booking is
  /// shown under Upcoming until it is linked to a dated session/event.
  List<Booking> _filterBookings(bool isUpcoming) {
    final today = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );
    return _allBookings.where((booking) {
      final isCancelled = booking.status.toLowerCase() == 'cancelled';
      final sessionDate = booking.sessionOrEventDate;
      if (isUpcoming) {
        if (isCancelled) return false;
        if (sessionDate == null) return true;
        final day = DateTime(
          sessionDate.year,
          sessionDate.month,
          sessionDate.day,
        );
        return !day.isBefore(today);
      } else {
        if (isCancelled) return true;
        if (sessionDate == null) return false;
        final day = DateTime(
          sessionDate.year,
          sessionDate.month,
          sessionDate.day,
        );
        return day.isBefore(today);
      }
    }).toList();
  }

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String _formatDate(DateTime date) {
    return '${date.day} ${_months[date.month - 1]} ${date.year}';
  }

  /// Date line for a booking: the linked session/event date and time when
  /// there is one, otherwise when the booking was made.
  String _dateLine(Booking booking) {
    if (booking.sessionOrEventDate != null) {
      final date = _formatDate(booking.sessionOrEventDate!);
      final time = booking.sessionOrEventTime;
      return time != null ? '$date at $time' : date;
    }
    return 'Booked on ${_formatDate(booking.confirmedDate)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'My Bookings',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: AppColors.primaryOrange,
              ),
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                final isMobile = constraints.maxWidth < 600;
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: RefreshIndicator(
                      onRefresh: _fetchBookings,
                      color: AppColors.primaryOrange,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          isMobile ? 14 : 20,
                          14,
                          isMobile ? 14 : 20,
                          28,
                        ),
                        children: [
                          _buildCalendarStrip(),
                          _buildSelectedDay(),
                          const SizedBox(height: 16),
                          _buildTabToggle(),
                          const SizedBox(height: 12),
                          ..._buildBookingCards(
                            _filterBookings(_tabController.index == 0),
                            isUpcoming: _tabController.index == 0,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildTabToggle() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (final entry in const [(0, 'Upcoming'), (1, 'Past')])
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _tabController.index = entry.$1),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: _tabController.index == entry.$1
                        ? AppColors.orangeSoft
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    entry.$2,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _tabController.index == entry.$1
                          ? const Color(0xFF2B1A0E)
                          : AppColors.textSecondary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSelectedDay() {
    if (_selectedDay == null) return const SizedBox.shrink();
    final selected = DateTime(_displayedMonth.year, _displayedMonth.month, _selectedDay!);
    final dayBookings = _allBookings.where((booking) {
      final d = booking.sessionOrEventDate;
      return d != null && d.year == selected.year && d.month == selected.month && d.day == selected.day;
    }).toList();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.cardSurface, borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white.withValues(alpha: 0.06))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${selected.day} ${_months[selected.month - 1]} ${selected.year}',
            style: const TextStyle(color: AppColors.cream, fontWeight: FontWeight.w700, fontSize: 15)),
        const SizedBox(height: 8),
        if (dayBookings.isEmpty)
          const Text('Nothing booked on this day.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13))
        else
          for (final booking in dayBookings)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('• ${booking.displayTitle} · ${booking.status}',
                  style: const TextStyle(color: AppColors.cream, fontSize: 13)),
            ),
      ]),
    );
  }

  /// This month at a glance. Days with a booking get an orange dot.
  Widget _buildCalendarStrip() {
    final now = _displayedMonth;
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final bookedDays = <int>{};
    final pastDays = <int>{};
    final today = DateTime.now();
    for (final booking in _allBookings) {
      final date = booking.sessionOrEventDate;
      if (date != null && date.year == now.year && date.month == now.month) {
        final isPast = DateTime(date.year, date.month, date.day)
            .isBefore(DateTime(today.year, today.month, today.day));
        if (isPast || booking.status.toLowerCase() == 'cancelled') {
          pastDays.add(date.day);
        } else {
          bookedDays.add(date.day);
        }
      }
    }
    return Container(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text(
              '${['January','February','March','April','May','June','July','August','September','October','November','December'][now.month - 1]} ${now.year}',
              style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 15),
            )),
            IconButton(icon: const Icon(Icons.keyboard_double_arrow_left, color: AppColors.orangeSoft), tooltip: 'Previous year', onPressed: () => setState(() { _displayedMonth = DateTime(now.year - 1, now.month, 1); _selectedDay = null; })),
            IconButton(icon: const Icon(Icons.chevron_left, color: AppColors.orangeSoft), onPressed: () => setState(() { _displayedMonth = DateTime(now.year, now.month - 1, 1); _selectedDay = null; })),
            IconButton(icon: const Icon(Icons.chevron_right, color: AppColors.orangeSoft), onPressed: () => setState(() { _displayedMonth = DateTime(now.year, now.month + 1, 1); _selectedDay = null; })),
            IconButton(icon: const Icon(Icons.keyboard_double_arrow_right, color: AppColors.orangeSoft), tooltip: 'Next year', onPressed: () => setState(() { _displayedMonth = DateTime(now.year + 1, now.month, 1); _selectedDay = null; })),
          ]),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (int day = 1; day <= daysInMonth; day++)
                GestureDetector(
                  onTap: () => setState(() => _selectedDay = day),
                  child: Container(
                  width: ((MediaQuery.of(context).size.width > 600 ? 600 : MediaQuery.of(context).size.width) - 28 - 28 - 36) / 7,
                  height: 38,
                  decoration: BoxDecoration(
                    color: day == _selectedDay
                        ? AppColors.orangeSoft
                        : Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$day',
                        style: TextStyle(
                          color: day == _selectedDay
                              ? const Color(0xFF2B1A0E)
                              : AppColors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: bookedDays.contains(day)
                              ? (day == _selectedDay
                                  ? const Color(0xFF2B1A0E)
                                  : AppColors.orangeSoft)
                              : pastDays.contains(day)
                                  ? AppColors.textSecondary
                                  : Colors.transparent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                )),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _buildBookingCards(List<Booking> bookings,
      {required bool isUpcoming}) {
    if (bookings.isEmpty) {
      return [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
          decoration: BoxDecoration(
            color: AppColors.cardSurface,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              Icon(
                isUpcoming
                    ? Icons.calendar_today_outlined
                    : Icons.history_outlined,
                size: 48,
                color: AppColors.textSecondary,
              ),
              const SizedBox(height: 14),
              Text(
                isUpcoming ? 'No upcoming bookings' : 'No past bookings',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isUpcoming
                    ? 'Your scheduled livery and arena bookings will appear here.'
                    : 'Completed or past reservations will be listed here.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ];
    }
    return [
      for (final booking in bookings)
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppColors.cardSurface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => BookingDetailScreen(booking: booking),
                ),
              ).then((_) => _fetchBookings());
            },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          booking.displayTitle,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            height: 1.25,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      _buildStatusChip(booking.status),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.calendar_month_outlined,
                          size: 16, color: AppColors.textSecondary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _dateLine(booking),
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.groups_outlined,
                          size: 16, color: AppColors.textSecondary),
                      const SizedBox(width: 6),
                      Text(
                        'Guests: ${booking.numberOfPeople}',
                        style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 13),
                      ),
                      const Spacer(),
                      const Icon(Icons.chevron_right,
                          color: AppColors.textSecondary),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
    ];
  }

  Widget _buildStatusChip(String status) {
    Color chipColor;
    Color textColor;

    switch (status.toLowerCase()) {
      case 'confirmed':
        chipColor = Colors.green.withValues(alpha: 0.15);
        textColor = Colors.green;
        break;
      case 'pending':
        chipColor = Colors.orange.withValues(alpha: 0.15);
        textColor = Colors.orange;
        break;
      case 'cancelled':
        chipColor = Colors.red.withValues(alpha: 0.15);
        textColor = Colors.red;
        break;
      default:
        chipColor = AppColors.primaryOrange.withValues(alpha: 0.15);
        textColor = AppColors.primaryOrange;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: chipColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
