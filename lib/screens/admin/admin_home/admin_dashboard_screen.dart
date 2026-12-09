import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../app_colours.dart';
import '../../../app_logo.dart';
import '../../../models/booking.dart';
import '../../auth/login_screen.dart';
import '../admin_arena_diary/arena_diary_screen.dart';
import '../admin_bookings/add_booking_screen.dart';
import '../admin_calendar/manage_availability_screen.dart';
import '../admin_notifications/admin_notifications_screen.dart';
import '../admin_notifications/send_notification_screen.dart';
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

  @override
  void initState() {
    super.initState();
    _future = _loadStats();
    _activityFuture = _loadRecentActivity();
  }

  Future<List<Map<String, dynamic>>> _loadRecentActivity() async {
    try {
      final rows = await Supabase.instance.client
          .from('tblActivityLog')
          .select('Action, Description, CreatedAt')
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
    for (final row in (rows as List)) {
      final booking =
          Booking.fromJson(Map<String, dynamic>.from(row as Map));
      if (booking.status == 'Cancelled') {
        cancelledCount++;
        continue;
      }
      confirmedCount++;
      final resolved = await Booking.resolveDisplayInfo(booking);
      final date = resolved.sessionOrEventDate;
      if (date != null &&
          DateTime(date.year, date.month, date.day) == today) {
        todayCount++;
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
              'Dashboard',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 22,
              ),
            ),
          ],
        ),
        actions: [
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
            tooltip: 'Log out',
            icon: const Icon(
              Icons.logout,
              color: AppColors.textPrimary,
            ),
            onPressed: () => _confirmLogout(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Today's Overview",
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              todayText,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 16),
            FutureBuilder<_DashboardStats>(
              future: _future,
              builder: (context, snapshot) {
                final stats = snapshot.data;
                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _buildMetricCard(
                            title: stats == null
                                ? '—'
                                : '${stats.bookingsToday}',
                            subtitle: 'Bookings Today',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildMetricCard(
                            title: stats == null
                                ? '—'
                                : '${stats.confirmedBookings}',
                            subtitle: 'Confirmed Bookings',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildMetricCard(
                            title: stats == null
                                ? '—'
                                : '${stats.activeOffers}',
                            subtitle: 'Active Offers',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildMetricCard(
                            title: stats == null
                                ? '—'
                                : '${stats.cancellations}',
                            subtitle: 'Cancellations',
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 28),
            const Text(
              'Quick Actions',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  _buildActionTile(
                    icon: Icons.event_available_outlined,
                    title: 'Add Event',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AddEventScreen(),
                        ),
                      );
                    },
                  ),
                  const Divider(color: AppColors.background, height: 1),
                  _buildActionTile(
                    icon: Icons.add,
                    title: 'Add Booking',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AddBookingScreen(),
                        ),
                      );
                    },
                  ),
                  const Divider(color: AppColors.background, height: 1),
                  _buildActionTile(
                    icon: Icons.event_busy_outlined,
                    title: 'Manage Availability',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ManageAvailabilityScreen(),
                        ),
                      );
                    },
                  ),
                  const Divider(color: AppColors.background, height: 1),
                  _buildActionTile(
                    icon: Icons.send_outlined,
                    title: 'Send Notification',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SendNotificationScreen(),
                        ),
                      );
                    },
                  ),
                  const Divider(color: AppColors.background, height: 1),
                  _buildActionTile(
                    icon: Icons.calendar_month_outlined,
                    title: 'View Calendar',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ArenaDiaryScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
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
                        ListTile(
                          leading: Icon(
                            _iconForAction(
                                (items[i]['Action'] ?? '').toString()),
                            color: AppColors.primaryOrange,
                            size: 22,
                          ),
                          title: Text(
                            (items[i]['Description'] ?? '').toString(),
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 14,
                            ),
                          ),
                          trailing: Text(
                            _timeAgo(DateTime.tryParse(
                                    (items[i]['CreatedAt'] ?? '')
                                        .toString()) ??
                                DateTime.now()),
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ),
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

  Future<void> _confirmLogout(BuildContext context) async {
    final shouldLogOut = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.cardSurface,
        title: const Text(
          'Log out?',
          style: TextStyle(color: AppColors.textPrimary),
        ),
        content: const Text(
          'You will need to sign in again to manage April Farm.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Log Out',
              style: TextStyle(color: AppColors.primaryOrange),
            ),
          ),
        ],
      ),
    );

    if (shouldLogOut != true) return;

    await Supabase.instance.client.auth.signOut();
    if (!context.mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Widget _buildMetricCard({required String title, required String subtitle}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primaryOrange, size: 22),
      title: Text(
        title,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right,
        color: AppColors.textSecondary,
        size: 20,
      ),
      onTap: onTap,
    );
  }
}

class _DashboardStats {
  final int bookingsToday;
  final int confirmedBookings;
  final int cancellations;
  final int activeOffers;

  const _DashboardStats({
    required this.bookingsToday,
    required this.confirmedBookings,
    required this.cancellations,
    required this.activeOffers,
  });
}