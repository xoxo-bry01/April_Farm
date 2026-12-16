import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../app_colours.dart';
import '../../../app_logo.dart';
import '../../../models/booking.dart';
import '../../../services/activity_log.dart';
import '../admin_settings/admin_settings_screen.dart';
import '../admin_arena_diary/arena_diary_screen.dart';
import '../admin_bookings/add_booking_screen.dart';
import '../admin_calendar/manage_availability_screen.dart';
import '../admin_customers/customers_screen.dart';
import '../admin_invoices/invoices_screen.dart';
import '../admin_notifications/admin_notifications_screen.dart';
import '../admin_notifications/send_notification_screen.dart';
import '../admin_offers/offers_screen.dart';
import '../admin_bookings/admin_bookings_screen.dart';
import 'add_event_screen.dart';

const List<String> _fullWeekdays = [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday',
  'Friday', 'Saturday', 'Sunday',
];
const List<String> _fullMonths = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  late Future<_DashboardStats> _future;
  late Future<List<Map<String, dynamic>>> _activityFuture;
  String _adminName = 'Owner';
  String? _weatherLabel;

  @override
  void initState() {
    super.initState();
    _future = _loadStats();
    _activityFuture = _loadRecentActivity();
    _loadAdminName();
    _loadWeather();
  }


  Future<void> _loadAdminName() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      final row = await Supabase.instance.client
          .from('tblUser')
          .select('FirstName, Surname')
          .eq('UserID', user.id)
          .maybeSingle();
      if (row == null || !mounted) return;
      final name =
          '${row['FirstName'] ?? ''} ${row['Surname'] ?? ''}'.trim();
      if (name.isNotEmpty) setState(() => _adminName = name);
    } catch (e) {
      debugPrint('Could not load admin name: $e');
    }
  }

  Future<void> _loadWeather() async {
    try {
      // Headley, Newbury approx. Open-Meteo needs no API key.
      final uri = Uri.parse(
        'https://api.open-meteo.com/v1/forecast?latitude=51.35&longitude=-1.28&current=temperature_2m,weather_code',
      );
      final response = await http.get(uri).timeout(
            const Duration(seconds: 8),
          );
      if (response.statusCode != 200) return;
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final current = data['current'] as Map<String, dynamic>?;
      if (current == null || !mounted) return;
      final temp = (current['temperature_2m'] as num?)?.round();
      final code = (current['weather_code'] as num?)?.toInt() ?? -1;
      final label = switch (code) {
        0 => 'Sunny',
        1 || 2 => 'Partly cloudy',
        3 => 'Cloudy',
        45 || 48 => 'Foggy',
        >= 51 && <= 67 => 'Rain',
        >= 71 && <= 77 => 'Snow',
        >= 80 && <= 82 => 'Showers',
        >= 95 => 'Thunderstorm',
        _ => 'Weather',
      };
      setState(() => _weatherLabel = '$label • $temp°C • Headley');
    } catch (e) {
      debugPrint('Could not load weather: $e');
    }
  }

  String get _initials {
    final parts =
        _adminName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'O';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  Future<List<Map<String, dynamic>>> _loadRecentActivity() async {
    try {
      final rows = await Supabase.instance.client
          .from('tblActivityLog')
          .select('Action, Description, CreatedAt, ReferenceID')
          .order('CreatedAt', ascending: false)
          .limit(8);
      return (rows as List)
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList();
    } catch (e) {
      debugPrint('Could not load recent activity: $e');
      return [];
    }
  }

  void _refreshActivity() {
    // Block-body setState: assigning a Future inside setState
    // throws "setState() callback argument returned a Future".
    setState(() {
      _activityFuture = _loadRecentActivity();
    });
  }

  String _timeAgo(DateTime when) {
    final diff = DateTime.now().difference(when);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${when.day}/${when.month}/${when.year}';
  }

  IconData _iconForAction(String action) {
    switch (action) {
      case 'event_added':
        return Icons.event_available_outlined;
      case 'booking_cancelled':
        return Icons.event_busy_outlined;
      case 'notification_sent':
        return Icons.send_outlined;
      case 'offer_created':
        return Icons.local_offer_outlined;
      case 'livery_added':
        return Icons.home_outlined;
      case 'booking_created':
        return Icons.add_circle_outline;
      default:
        return Icons.history_outlined;
    }
  }

  /// Tapping a booking activity entry opens a pop-up with that
  /// booking's details, instead of a whole new screen.
  Future<void> _openActivity(Map<String, dynamic> item) async {
    final action = (item['Action'] ?? '').toString();
    final referenceId = (item['ReferenceID'] ?? '').toString();
    if (referenceId.isEmpty) return;
    if (action != 'booking_cancelled' && action != 'booking_created') return;

    final bookingData = await _loadBookingData(referenceId);
    if (!mounted) return;
    if (bookingData == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not load that booking.')),
      );
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.cardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => _buildBookingSheet(
        sheetContext,
        bookingData,
        (item['Description'] ?? '').toString(),
      ),
    );
  }

  /// Loads one booking's display details, in the same shape as the
  /// Admin Bookings list builds them.
  Future<Map<String, String>?> _loadBookingData(String bookingId) async {
    try {
      final client = Supabase.instance.client;
      final row = await client
          .from('tblBooking')
          .select('BookingID, UserID, SessionID, EventID, NumberOfPeople, Status, ConfirmedDate, ExternalName')
          .eq('BookingID', bookingId)
          .maybeSingle();
      if (row == null) return null;

      final booking = await Booking.resolveDisplayInfo(
          Booking.fromJson(Map<String, dynamic>.from(row as Map)));

      String rider = booking.externalName ?? 'Customer';
      final userId = booking.userId;
      if (userId != null) {
        final userRow = await client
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

      final date = booking.sessionOrEventDate;
      final dateText = date == null
          ? 'Date to be confirmed'
          : '${date.day}/${date.month}/${date.year}';
      final shortId = (booking.bookingId ?? '').length >= 8
          ? booking.bookingId!.substring(0, 8).toUpperCase()
          : (booking.bookingId ?? '');
      return {
        'bookingId': booking.bookingId ?? '',
        'id': shortId.isEmpty ? 'BK' : 'BK-$shortId',
        'rider': rider,
        'arena': booking.sessionOrEventName ?? 'April Farm Booking',
        'date': dateText,
        'time': booking.sessionOrEventTime ?? 'Time to be confirmed',
        'status': booking.status,
        'guests': '${booking.numberOfPeople}',
      };
    } catch (e) {
      debugPrint('Could not load booking for activity: $e');
      return null;
    }
  }

  Widget _buildBookingSheet(
    BuildContext sheetContext,
    Map<String, String> data,
    String description,
  ) {
    final status = data['status'] ?? '';
    final statusColor = status == 'Cancelled'
        ? Colors.redAccent
        : status == 'Confirmed'
            ? Colors.green
            : Colors.orange;
    return SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
              Row(
                children: [
                  Expanded(
                    child: Text(
                      data['id'] ?? 'Booking',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                description,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              _buildSheetRow('Rider', data['rider'] ?? 'Customer'),
              const Divider(color: Colors.white10, height: 24),
              _buildSheetRow(
                  'Facility', data['arena'] ?? 'April Farm Booking'),
              const Divider(color: Colors.white10, height: 24),
              _buildSheetRow('Date', data['date'] ?? 'Date to be confirmed'),
              const Divider(color: Colors.white10, height: 24),
              _buildSheetRow('Time', data['time'] ?? 'Time to be confirmed'),
              const Divider(color: Colors.white10, height: 24),
              _buildSheetRow('Guests', data['guests'] ?? '1'),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryOrange,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => Navigator.pop(sheetContext),
                  child: const Text(
                    'Close',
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

  Widget _buildSheetRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        ),
        Flexible(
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

  Widget _buildActivityTile(Map<String, dynamic> item) {
    final action = (item['Action'] ?? '').toString();
    final referenceId = (item['ReferenceID'] ?? '').toString();
    final tappable = (action == 'booking_cancelled' ||
            action == 'booking_created') &&
        referenceId.isNotEmpty;
    return ListTile(
      leading: Icon(
        _iconForAction(action),
        color: AppColors.primaryOrange,
        size: 22,
      ),
      title: Text(
        (item['Description'] ?? '').toString(),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 14,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _timeAgo(DateTime.tryParse(
                    (item['CreatedAt'] ?? '').toString()) ??
                DateTime.now()),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          if (tappable) ...[
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right,
              color: AppColors.textSecondary,
              size: 16,
            ),
          ],
        ],
      ),
      onTap: tappable ? () => _openActivity(item) : null,
    );
  }

  Future<_DashboardStats> _loadStats() async {
    final client = Supabase.instance.client;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final rows = await client
        .from('tblBooking')
        .select('BookingID, UserID, SessionID, EventID, NumberOfPeople, Status, ConfirmedDate, ExternalName');

    int todayCount = 0;
    int confirmedCount = 0;
    int cancelledCount = 0;
    final pending = <Booking>[];
    final todayBookings = <Booking>[];
    for (final row in (rows as List)) {
      final booking =
          Booking.fromJson(Map<String, dynamic>.from(row as Map));
      if (booking.status == 'Cancelled') {
        cancelledCount++;
        continue;
      }
      final resolved = await Booking.resolveDisplayInfo(booking);
      if (booking.status == 'Pending') {
        pending.add(resolved);
      } else {
        confirmedCount++;
      }
      final date = resolved.sessionOrEventDate;
      if (date != null &&
          DateTime(date.year, date.month, date.day) == today) {
        todayCount++;
        todayBookings.add(resolved);
      }
    }

    int activeOffers = 0;
    try {
      final offerRows = await client
          .from('tblOffer')
          .select('StartDate, EndDate');
      for (final row in (offerRows as List)) {
        final map = Map<String, dynamic>.from(row as Map);
        DateTime? parse(dynamic value) {
          if (value == null) return null;
          return DateTime.tryParse(value.toString());
        }

        final start = parse(map['StartDate']);
        final end = parse(map['EndDate']);
        if (start != null && today.isBefore(DateTime(start.year, start.month, start.day))) {
          continue;
        }
        if (end != null && today.isAfter(DateTime(end.year, end.month, end.day))) {
          continue;
        }
        activeOffers++;
      }
    } catch (e) {
      debugPrint('Could not load offers: $e');
    }

    return _DashboardStats(
      bookingsToday: todayCount,
      confirmedBookings: confirmedCount,
      cancellations: cancelledCount,
      activeOffers: activeOffers,
      pendingBookings: pending,
      todayBookings: todayBookings,
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final todayText =
        '${_fullWeekdays[now.weekday - 1]}, ${now.day} ${_fullMonths[now.month - 1]} ${now.year}';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Row(
          children: [
            AppLogo(size: 34),
            SizedBox(width: 10),
            Text(
              'April Farm Admin',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 19,
              ),
            ),
          ],
        ),
        actions: [
          CircleAvatar(
            radius: 17,
            backgroundColor: AppColors.primaryOrange.withValues(alpha: 0.2),
            child: Text(
              _initials,
              style: const TextStyle(
                color: AppColors.primaryOrange,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 2),
          IconButton(
            icon: const Icon(
              Icons.notifications_outlined,
              color: AppColors.textPrimary,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AdminNotificationsScreen(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(
              Icons.settings_outlined,
              color: AppColors.textPrimary,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AdminSettingsScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Welcome back 👋',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'Farm & Livery Operations • Today\'s Overview',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                _buildChip(
                  icon: Icons.calendar_today_outlined,
                  label: todayText,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                _buildChip(
                  icon: Icons.wb_sunny_outlined,
                  label: _weatherLabel ?? 'Headley weather…',
                  color: AppColors.amber,
                ),
                const SizedBox(width: 8),
                _buildChip(
                  icon: Icons.circle,
                  label: 'System Status: All Arenas Open',
                  color: AppColors.statusGreen,
                ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            FutureBuilder<_DashboardStats>(
              future: _future,
              builder: (context, snapshot) {
                final stats = snapshot.data;
                String value(int? v) => v == null ? '—' : '$v';
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildMetricCard(
                        icon: Icons.calendar_month_outlined,
                        title: value(stats?.bookingsToday),
                        subtitle: 'Bookings Today',
                        color: AppColors.primaryOrange,
                      ),
                      const SizedBox(width: 12),
                      _buildMetricCard(
                        icon: Icons.verified_outlined,
                        title: value(stats?.confirmedBookings),
                        subtitle: 'Confirmed Bookings',
                        color: AppColors.statusGreen,
                      ),
                      const SizedBox(width: 12),
                      _buildMetricCard(
                        icon: Icons.local_offer_outlined,
                        title: value(stats?.activeOffers),
                        subtitle: 'Active Offers',
                        color: const Color(0xFFF59E0B),
                      ),
                      const SizedBox(width: 12),
                      _buildMetricCard(
                        icon: Icons.cancel_outlined,
                        title: value(stats?.cancellations),
                        subtitle: 'Cancellations',
                        color: AppColors.statusRed,
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 28),
            FutureBuilder<_DashboardStats>(
              future: _future,
              builder: (context, snapshot) =>
                  _buildPendingSection(snapshot.data),
            ),
            const SizedBox(height: 28),
            FutureBuilder<_DashboardStats>(
              future: _future,
              builder: (context, snapshot) =>
                  _buildLiveArenaSection(snapshot.data),
            ),
            const SizedBox(height: 28),
            const Text(
              'Quick Operations',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.72,
              children: [
                _buildActionTile(
                  icon: Icons.event_available_outlined,
                  title: 'Add Event',
                  color: AppColors.primaryOrange,
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const AddEventScreen())),
                ),
                _buildActionTile(
                  icon: Icons.add_circle_outline,
                  title: 'Add Booking',
                  color: AppColors.primaryOrange,
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const AddBookingScreen())),
                ),
                _buildActionTile(
                  icon: Icons.event_busy_outlined,
                  title: 'Availability',
                  color: AppColors.primaryOrange,
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const ManageAvailabilityScreen())),
                ),
                _buildActionTile(
                  icon: Icons.send_outlined,
                  title: 'Notify',
                  color: AppColors.primaryOrange,
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const SendNotificationScreen())),
                ),
                _buildActionTile(
                  icon: Icons.calendar_month_outlined,
                  title: 'Calendar',
                  color: AppColors.primaryOrange,
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const ArenaDiaryScreen())),
                ),
                _buildActionTile(
                  icon: Icons.people_outline,
                  title: 'Customers',
                  color: AppColors.primaryOrange,
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const CustomersScreen())),
                ),
                _buildActionTile(
                  icon: Icons.local_offer_outlined,
                  title: 'Offers',
                  color: AppColors.primaryOrange,
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const OffersScreen())),
                ),
                _buildActionTile(
                  icon: Icons.receipt_long_outlined,
                  title: 'Invoices',
                  color: AppColors.primaryOrange,
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const InvoicesScreen())),
                ),
              ],
            ),
            const SizedBox(height: 28),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Recent Activity',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh,
                      color: AppColors.textSecondary, size: 20),
                  tooltip: 'Refresh',
                  onPressed: _refreshActivity,
                ),
              ],
            ),
            const SizedBox(height: 12),
            FutureBuilder<List<Map<String, dynamic>>>(
              future: _activityFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: CircularProgressIndicator(
                        color: AppColors.primaryOrange,
                      ),
                    ),
                  );
                }
                final items = snapshot.data ?? [];
                if (items.isEmpty) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.cardSurface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Text(
                      'No activity yet — things you do as admin, '
                      'like adding an event or cancelling a booking, '
                      'will show up here.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  );
                }
                return Container(
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      for (int i = 0; i < items.length; i++) ...[
                        if (i > 0)
                          const Divider(
                              color: AppColors.background, height: 1),
                        _buildActivityTile(items[i]),
                      ],
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: icon == Icons.circle ? 8 : 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color == AppColors.textSecondary
                  ? AppColors.textPrimary
                  : color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
  }) {
    return Container(
      width: 104,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 10),
          Text(
            subtitle,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              color: color,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppColors.cardSurface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 26),
              const SizedBox(height: 7),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _setBookingStatus(Booking booking, String status) async {
    if (booking.bookingId == null) return;
    try {
      await Supabase.instance.client
          .from('tblBooking')
          .update({'Status': status})
          .eq('BookingID', booking.bookingId!);
      await logActivity(
        status == 'Confirmed' ? 'booking_approved' : 'booking_cancelled',
        '${status == 'Confirmed' ? 'Approved' : 'Declined'} booking: ${booking.displayTitle}',
      );
      if (!mounted) return;
      setState(() {
        _future = _loadStats();
        _activityFuture = _loadRecentActivity();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Booking $status.')),
      );
    } catch (e) {
      debugPrint('Could not update booking: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update that booking.')),
      );
    }
  }

  Widget _buildPendingSection(_DashboardStats? stats) {
    final pending = stats?.pendingBookings ?? const <Booking>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Pending Approvals (${pending.length})',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AdminBookingsScreen(),
                ),
              ),
              child: const Text(
                'View All',
                style: TextStyle(color: AppColors.primaryOrange),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (pending.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.cardSurface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Text(
              'Nothing waiting for approval right now.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          )
        else
          for (final booking in pending.take(3)) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primaryOrange.withValues(alpha: 0.22),
                    AppColors.cardSurface,
                  ],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppColors.primaryOrange.withValues(alpha: 0.45),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    booking.displayTitle,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    [
                      if (booking.sessionOrEventDate != null)
                        '${booking.sessionOrEventDate!.day}/${booking.sessionOrEventDate!.month}/${booking.sessionOrEventDate!.year}',
                      if (booking.sessionOrEventTime != null)
                        booking.sessionOrEventTime!,
                      '${booking.numberOfPeople} guest(s)',
                    ].join(' • '),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryOrange,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () =>
                              _setBookingStatus(booking, 'Confirmed'),
                          child: const Text(
                            'Approve',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.25),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () =>
                              _setBookingStatus(booking, 'Cancelled'),
                          child: const Text(
                            'Decline',
                            style: TextStyle(color: AppColors.textPrimary),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
      ],
    );
  }


  String _liveLabel(Booking booking) {
    if (booking.status == 'Pending') return 'PENDING';
    final time = booking.sessionOrEventTime ?? '';
    final match = RegExp(r'(\d{1,2}):(\d{2})\s*-\s*(\d{1,2}):(\d{2})')
        .firstMatch(time);
    if (match == null) return booking.status.toUpperCase();
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day,
        int.parse(match.group(1)!), int.parse(match.group(2)!));
    final end = DateTime(now.year, now.month, now.day,
        int.parse(match.group(3)!), int.parse(match.group(4)!));
    if (now.isBefore(start)) return 'UPCOMING';
    if (now.isAfter(end)) return 'COMPLETED';
    return 'IN PROGRESS';
  }

  Widget _buildLiveArenaSection(_DashboardStats? stats) {
    final bookings = stats?.todayBookings ?? const <Booking>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Live Arena Status',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cardSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
          ),
          child: bookings.isEmpty
              ? const Text(
                  'No bookings in the arena today.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                )
              : Column(
                  children: [
                    for (int i = 0; i < bookings.length; i++) ...[
                      if (i > 0) const SizedBox(height: 14),
                      Row(
                        children: [
                          Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: bookings[i].status == 'Pending'
                                  ? AppColors.amber
                                  : AppColors.statusGreen,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  bookings[i].displayTitle,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (bookings[i].sessionOrEventTime != null)
                                  Text(
                                    bookings[i].sessionOrEventTime!,
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: (bookings[i].status == 'Pending'
                                      ? AppColors.amber
                                      : AppColors.statusGreen)
                                  .withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              _liveLabel(bookings[i]),
                              style: TextStyle(
                                color: bookings[i].status == 'Pending'
                                    ? AppColors.amber
                                    : AppColors.statusGreen,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _DashboardStats {
  final int bookingsToday;
  final int confirmedBookings;
  final int cancellations;
  final int activeOffers;
  final List<Booking> pendingBookings;
  final List<Booking> todayBookings;

  const _DashboardStats({
    required this.bookingsToday,
    required this.confirmedBookings,
    required this.cancellations,
    required this.activeOffers,
    this.pendingBookings = const [],
    this.todayBookings = const [],
  });
}