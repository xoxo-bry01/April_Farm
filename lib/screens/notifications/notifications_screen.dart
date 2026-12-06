import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../app_colours.dart';
import 'notification_detail_screen.dart';

/// Customer notifications, loaded for real from tblNotification.
/// A notification is linked to a livery, so this loads the signed-in
/// customer's liveries first and shows notifications for those —
/// plus broadcast notifications, which have no livery attached.
/// The old screen read from an in-memory list that was never filled
/// from the database, which is why it always said "No new
/// notifications."
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadNotifications();
  }

  Future<List<Map<String, dynamic>>> _loadNotifications() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return [];

    // My liveries, so we can find notifications linked to them.
    final liveryRows = await client
        .from('tblLivery')
        .select('LiveryID')
        .eq('UserID', user.id);
    final liveryIds = (liveryRows as List)
        .map((row) => (row as Map)['LiveryID'].toString())
        .toList();

    // Broadcasts (no livery) plus mine.
    final rows = await client
        .from('tblNotification')
        .select('NotificationID, LiveryID, Title, Message, DateCreated, IsRead')
        .order('DateCreated', ascending: false);
    final all = (rows as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
    return all.where((row) {
      final liveryId = row['LiveryID']?.toString();
      if (liveryId == null || liveryId.isEmpty) return true;
      return liveryIds.contains(liveryId);
    }).toList();
  }

  Future<void> _openNotification(Map<String, dynamic> notification) async {
    final id = notification['NotificationID']?.toString();
    if (id != null && id.isNotEmpty) {
      try {
        await Supabase.instance.client
            .from('tblNotification')
            .update({'IsRead': true})
            .eq('NotificationID', id);
      } catch (e) {
        debugPrint('Could not mark notification as read: $e');
      }
    }
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NotificationDetailScreen(
          title: (notification['Title'] ?? 'Notification').toString(),
          message: (notification['Message'] ?? '').toString(),
          date: _dateText(notification['DateCreated']),
          notificationId: notification['NotificationID']?.toString(),
        ),
      ),
    );
    if (mounted) {
      setState(() {
        _future = _loadNotifications();
      });
    }
  }

  String _dateText(dynamic value) {
    if (value == null) return '';
    final parsed = DateTime.tryParse(value.toString());
    if (parsed == null) return value.toString();
    return '${parsed.day}/${parsed.month}/${parsed.year}';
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
          ),
        ),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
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
          final notifications = snapshot.data ?? [];
          if (notifications.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No notifications yet.',
                  textAlign: TextAlign.center,
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 15),
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: notifications.length,
            itemBuilder: (ctx, index) {
              final notification = notifications[index];
              final isRead = notification['IsRead'] == true;
              return Card(
                color: isRead
                    ? AppColors.cardSurface.withValues(alpha: 0.5)
                    : AppColors.cardSurface,
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  leading: Stack(
                    children: [
                      Icon(
                        isRead
                            ? Icons.notifications_outlined
                            : Icons.notifications_active,
                        color: isRead
                            ? AppColors.textSecondary
                            : AppColors.primaryOrange,
                      ),
                      if (!isRead)
                        Positioned(
                          right: 0,
                          top: 0,
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              color: AppColors.primaryOrange,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          (notification['Title'] ?? 'Notification')
                              .toString(),
                          style: TextStyle(
                            color: isRead
                                ? AppColors.textSecondary
                                : AppColors.textPrimary,
                            fontSize: 14,
                            fontWeight: isRead
                                ? FontWeight.normal
                                : FontWeight.bold,
                          ),
                        ),
                      ),
                      if (!isRead)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primaryOrange,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'New',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                  subtitle: Text(
                    (notification['Message'] ?? '').toString(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  onTap: () => _openNotification(notification),
                ),
              );
            },
          );
        },
      ),
    );
  }
}