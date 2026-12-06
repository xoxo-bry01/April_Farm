import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../app_colours.dart';
import '../../../models/booking.dart';
import 'notification_history_screen.dart';
import 'send_notification_screen.dart';

/// Admin notifications: real activity, not hard-coded tiles.
/// Shows recent bookings from tblBooking (with the rider's name and
/// the event/session they booked) and the alerts the admin has sent
/// from tblNotification, newest first.
class AdminNotificationsScreen extends StatefulWidget {
  const AdminNotificationsScreen({super.key});

  @override
  State<AdminNotificationsScreen> createState() =>
      _AdminNotificationsScreenState();
}

class _AdminNotificationsScreenState extends State<AdminNotificationsScreen> {
  late Future<List<_AdminActivity>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadActivity();
  }

  Future<List<_AdminActivity>> _loadActivity() async {
    final client = Supabase.instance.client;
    final List<_AdminActivity> items = [];

    // Recent bookings.
    final bookingRows = await client
        .from('tblBooking')
        .select('BookingID, UserID, SessionID, EventID, NumberOfPeople, Status, ConfirmedDate, ExternalName')
        .order('ConfirmedDate', ascending: false)
        .limit(20);

    final bookings = (bookingRows as List)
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

    for (final booking in bookings) {
      final resolved = await Booking.resolveDisplayInfo(booking);
      final rider = (booking.userId != null && namesById.containsKey(booking.userId))
          ? namesById[booking.userId]!
          : (booking.externalName ?? 'Customer');
      final what = resolved.sessionOrEventName ?? 'a booking';
      final eventDate = resolved.sessionOrEventDate;
      final when = eventDate != null
          ? ' for ${eventDate.day}/${eventDate.month}/${eventDate.year}'
          : '';
      final statusText = booking.status == 'Cancelled'
          ? 'cancelled $what$when'
          : 'booked $what$when';
      // confirmedDate is already a DateTime in the Booking model,
      // so there is nothing to parse.
      final date = booking.confirmedDate;
      items.add(_AdminActivity(
        title: booking.status == 'Cancelled'
            ? 'Booking Cancelled'
            : 'New Booking',
        subtitle: '$rider $statusText.',
        date: date,
        icon: Icons.calendar_today,
        color: booking.status == 'Cancelled'
            ? AppColors.statusRed
            : AppColors.primaryOrange,
      ));
    }

    // Alerts the admin has sent.
    try {
      final notificationRows = await client
          .from('tblNotification')
          .select('Title, Message, DateCreated')
          .order('DateCreated', ascending: false)
          .limit(20);
      for (final row in (notificationRows as List)) {
        final map = Map<String, dynamic>.from(row as Map);
        items.add(_AdminActivity(
          title: 'Alert Sent: ${(map['Title'] ?? 'Notification').toString()}',
          subtitle: (map['Message'] ?? '').toString(),
          date: map['DateCreated'] == null
              ? null
              : DateTime.tryParse(map['DateCreated'].toString()),
          icon: Icons.send_outlined,
          color: AppColors.statusGreen,
        ));
      }
    } catch (e) {
      debugPrint('Could not load sent notifications: $e');
    }

    items.sort((a, b) {
      final aDate = a.date ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDate = b.date ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });
    return items;
  }

  String _timeAgo(DateTime? date) {
    if (date == null) return '';
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'Notifications',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history, color: AppColors.textPrimary),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const NotificationHistoryScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: FutureBuilder<List<_AdminActivity>>(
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
                  'Could not load notifications. Please try again.',
                  textAlign: TextAlign.center,
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 15),
                ),
              ),
            );
          }
          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No activity yet.\nBookings and sent alerts will show up here.',
                  textAlign: TextAlign.center,
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 15),
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16.0),
            children: items
                .map((item) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _buildNotificationTile(
                        title: item.title,
                        subtitle: item.subtitle,
                        time: _timeAgo(item.date),
                        icon: item.icon,
                        color: item.color,
                      ),
                    ))
                .toList(),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryOrange,
        onPressed: () async {
          final sent = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SendNotificationScreen()),
          );
          if (sent == true && mounted) {
            setState(() {
              _future = _loadActivity();
            });
          }
        },
        icon: const Icon(Icons.send, color: Colors.white),
        label: const Text(
          'Send Alert',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildNotificationTile({
    required String title,
    required String subtitle,
    required String time,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    Text(
                      time,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminActivity {
  final String title;
  final String subtitle;
  final DateTime? date;
  final IconData icon;
  final Color color;

  const _AdminActivity({
    required this.title,
    required this.subtitle,
    required this.date,
    required this.icon,
    required this.color,
  });
}