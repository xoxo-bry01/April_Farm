import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../app_colours.dart';
import '../../../models/booking.dart';

/// Daily arena diary: today's real bookings plus today's blocked hours.
/// Nothing here is hard-coded — everything comes from tblBooking,
/// tblEvent / tblSession (for date and time) and tblBlockedHours.
class ArenaDiaryDailyView extends StatefulWidget {
  const ArenaDiaryDailyView({super.key});

  @override
  State<ArenaDiaryDailyView> createState() => _ArenaDiaryDailyViewState();
}

class _ArenaDiaryDailyViewState extends State<ArenaDiaryDailyView> {
  late Future<List<_DiaryEntry>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadToday();
  }

  Future<List<_DiaryEntry>> _loadToday() async {
    final client = Supabase.instance.client;
    final today = DateTime.now();
    final todayKey = DateTime(today.year, today.month, today.day);

    final rows = await client
        .from('tblBooking')
        .select('BookingID, UserID, SessionID, EventID, NumberOfPeople, Status, ConfirmedDate, ExternalName')
        .order('ConfirmedDate', ascending: false);

    final bookings = (rows as List)
        .map((row) => Booking.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList();

    // Rider names in one query.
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

    final List<_DiaryEntry> entries = [];
    for (final booking in bookings) {
      if (booking.status == 'Cancelled') continue;
      final resolved = await Booking.resolveDisplayInfo(booking);
      final date = resolved.sessionOrEventDate;
      if (date == null) continue;
      if (DateTime(date.year, date.month, date.day) != todayKey) continue;
      final rider = (booking.userId != null && namesById.containsKey(booking.userId))
          ? namesById[booking.userId]!
          : (booking.externalName ?? 'Customer');
      entries.add(_DiaryEntry(
        time: resolved.sessionOrEventTime ?? 'Time to be confirmed',
        title: resolved.sessionOrEventName ?? 'April Farm Booking',
        client: '$rider • ${booking.numberOfPeople} guest${booking.numberOfPeople == 1 ? '' : 's'}',
        isBlocked: false,
      ));
    }

    // Blocked hours for today.
    try {
      final blockedRows = await client
          .from('tblBlockedHours')
          .select('StartTime, EndTime, Reason')
          .eq('Date', todayKey.toIso8601String().substring(0, 10))
          .order('StartTime', ascending: true);
      for (final row in (blockedRows as List)) {
        final map = Map<String, dynamic>.from(row as Map);
        String short(dynamic value) {
          final text = (value ?? '').toString();
          return text.length >= 5 ? text.substring(0, 5) : text;
        }

        entries.add(_DiaryEntry(
          time: '${short(map['StartTime'])} - ${short(map['EndTime'])}',
          title: 'Blocked Out',
          client: (map['Reason'] ?? 'Maintenance').toString(),
          isBlocked: true,
        ));
      }
    } catch (e) {
      debugPrint('Could not load blocked hours: $e');
    }

    entries.sort((a, b) => a.time.compareTo(b.time));
    return entries;
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    const weekdays = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday',
      'Friday', 'Saturday', 'Sunday',
    ];
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    final todayText =
        '${weekdays[today.weekday - 1]}, ${today.day} ${months[today.month - 1]} ${today.year}';

    return FutureBuilder<List<_DiaryEntry>>(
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
        final entries = snapshot.data ?? [];
        return ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            Text(
              todayText,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            if (entries.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Text(
                    'No bookings today',
                    style: TextStyle(
                        color: AppColors.textSecondary, fontSize: 15),
                  ),
                ),
              )
            else
              ...entries.map((entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _buildSlotCard(
                      entry.time,
                      entry.title,
                      entry.client,
                      entry.isBlocked,
                    ),
                  )),
          ],
        );
      },
    );
  }

  Widget _buildSlotCard(
    String time,
    String title,
    String client,
    bool isBlocked,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isBlocked
            ? AppColors.cardSurface.withValues(alpha: 0.5)
            : AppColors.cardSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isBlocked
              ? Colors.grey.shade800
              : AppColors.primaryOrange.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                time,
                style: const TextStyle(
                  color: AppColors.primaryOrange,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                client,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          Icon(
            isBlocked ? Icons.block : Icons.check_circle_outline,
            color: isBlocked ? AppColors.statusRed : AppColors.statusGreen,
          ),
        ],
      ),
    );
  }
}

class _DiaryEntry {
  final String time;
  final String title;
  final String client;
  final bool isBlocked;

  const _DiaryEntry({
    required this.time,
    required this.title,
    required this.client,
    required this.isBlocked,
  });
}
