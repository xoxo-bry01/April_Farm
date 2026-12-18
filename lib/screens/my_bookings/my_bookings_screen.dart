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
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primaryOrange,
          labelColor: AppColors.primaryOrange,
          unselectedLabelColor: AppColors.textSecondary,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold),
          tabs: const [
            Tab(text: 'Upcoming'),
            Tab(text: 'Past'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: AppColors.primaryOrange,
              ),
            )
          : Column(
              children: [
                _buildCalendarStrip(),
                Expanded(
                  child: TabBarView(
              controller: _tabController,
              children: [
                    _buildBookingList(_filterBookings(true),
                        isUpcoming: true),
                    _buildBookingList(_filterBookings(false),
                        isUpcoming: false),
                  ],
                  ),
                ),
              ],
            ),
    );
  }

  /// This month at a glance. Days with a booking get an orange dot.
  Widget _buildCalendarStrip() {
    final now = _displayedMonth;
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final bookedDays = <int>{};
    for (final booking in [..._filterBookings(true), ..._filterBookings(false)]) {
      final date = booking.sessionOrEventDate;
      if (date != null && date.year == now.year && date.month == now.month) {
        bookedDays.add(date.day);
      }
    }
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 14, 14, 4),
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
            IconButton(icon: const Icon(Icons.chevron_left, color: AppColors.orangeSoft), onPressed: () => setState(() { _displayedMonth = DateTime(now.year, now.month - 1, 1); _selectedDay = null; })),
            IconButton(icon: const Icon(Icons.chevron_right, color: AppColors.orangeSoft), onPressed: () => setState(() { _displayedMonth = DateTime(now.year, now.month + 1, 1); _selectedDay = null; })),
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
                  width: 34,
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

  Widget _buildBookingList(List<Booking> bookings,
      {required bool isUpcoming}) {
    if (bookings.isEmpty) {
      return RefreshIndicator(
        onRefresh: _fetchBookings,
        color: AppColors.primaryOrange,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Container(
            height: MediaQuery.of(context).size.height * 0.6,
            alignment: Alignment.center,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isUpcoming
                      ? Icons.calendar_today_outlined
                      : Icons.history_outlined,
                  size: 64,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(height: 16),
                Text(
                  isUpcoming ? 'No upcoming bookings' : 'No past bookings',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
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
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchBookings,
      color: AppColors.primaryOrange,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: bookings.length,
        itemBuilder: (context, index) {
          final booking = bookings[index];

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: AppColors.cardSurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      booking.displayTitle,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  _buildStatusChip(booking.status),
                ],
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_month_outlined,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _dateLine(booking),
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.groups_outlined,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Guests: ${booking.numberOfPeople}',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              trailing: const Icon(
                Icons.chevron_right,
                color: AppColors.textSecondary,
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BookingDetailScreen(booking: booking),
                  ),
                ).then((_) => _fetchBookings());
              },
            ),
          );
        },
      ),
    );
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
