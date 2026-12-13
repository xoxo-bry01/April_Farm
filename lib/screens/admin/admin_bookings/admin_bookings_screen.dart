import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../app_colours.dart';
import '../../../models/booking.dart';
import 'add_booking_screen.dart';
import 'booking_detail_admin_screen.dart';

class AdminBookingsScreen extends StatefulWidget {
  const AdminBookingsScreen({super.key});

  @override
  State<AdminBookingsScreen> createState() => _AdminBookingsScreenState();
}

class _AdminBookingsScreenState extends State<AdminBookingsScreen> {
  int _selectedFilterIndex = 0;
  final List<String> _filters = ['All', 'Pending', 'Confirmed', 'Cancelled'];

  late Future<List<Map<String, String>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadBookings();
  }

  Future<List<Map<String, String>>> _loadBookings() async {
    final client = Supabase.instance.client;

    final rows = await client
        .from('tblBooking')
        .select('BookingID, UserID, SessionID, EventID, NumberOfPeople, Status, ConfirmedDate, ExternalName')
        .order('ConfirmedDate', ascending: false);

    final bookings = (rows as List)
        .map((row) => Booking.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList();

    // Rider names in one query, so we don't query tblUser per booking.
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
        if (name.isNotEmpty) {
          namesById[map['UserID'].toString()] = name;
        }
      }
    }

    final List<Map<String, String>> result = [];
    for (final booking in bookings) {
      final resolved = await Booking.resolveDisplayInfo(booking);
      final rider = (booking.userId != null && namesById.containsKey(booking.userId))
          ? namesById[booking.userId]!
          : (booking.externalName ?? 'Customer');
      final date = resolved.sessionOrEventDate;
      final dateText = date == null
          ? 'Date to be confirmed'
          : '${date.day}/${date.month}/${date.year}';
      final shortId = (booking.bookingId ?? '').length >= 8
          ? booking.bookingId!.substring(0, 8).toUpperCase()
          : (booking.bookingId ?? '');
      result.add({
        'bookingId': booking.bookingId ?? '',
        'id': shortId.isEmpty ? 'BK' : 'BK-$shortId',
        'rider': rider,
        'arena': resolved.sessionOrEventName ?? 'April Farm Booking',
        'date': dateText,
        'time': resolved.sessionOrEventTime ?? 'Time to be confirmed',
        'status': booking.status,
        'guests': '${booking.numberOfPeople}',
      });
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'Admin Bookings',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: AppColors.primaryOrange),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddBookingScreen()),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Filter Chips
              SizedBox(
                height: 38,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _filters.length,
                  itemBuilder: (context, index) {
                    final isSelected = _selectedFilterIndex == index;
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedFilterIndex = index;
                        });
                      },
                      child: Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primaryOrange
                              : AppColors.cardSurface,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _filters[index],
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : AppColors.textSecondary,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),

              // Booking Items — real bookings from tblBooking.
              Expanded(
                child: FutureBuilder<List<Map<String, String>>>(
                  future: _future,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primaryOrange,
                        ),
                      );
                    }
                    if (snapshot.hasError) {
                      return const Center(
                        child: Text(
                          'Could not load bookings. Please try again.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 15,
                          ),
                        ),
                      );
                    }
                    final all = snapshot.data ?? [];
                    final filteredBookings = _selectedFilterIndex == 0
                        ? all
                        : all
                            .where((b) =>
                                b['status'] == _filters[_selectedFilterIndex])
                            .toList();
                    if (filteredBookings.isEmpty) {
                      return const Center(
                        child: Text(
                          'No bookings yet',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 15,
                          ),
                        ),
                      );
                    }
                    return ListView.builder(
                      itemCount: filteredBookings.length,
                      itemBuilder: (context, index) {
                        final item = filteredBookings[index];
                        Color statusColor = item['status'] == 'Confirmed'
                            ? Colors.green
                            : item['status'] == 'Pending'
                                ? Colors.orange
                                : Colors.redAccent;

                        return GestureDetector(
                          onTap: () async {
                            final changed = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => BookingDetailAdminScreen(
                                    bookingData: item),
                              ),
                            );
                            if (changed == true && mounted) {
                              setState(() {
                                _future = _loadBookings();
                              });
                            }
                          },
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.cardSurface,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item['id']!,
                                      style: const TextStyle(
                                        color: AppColors.primaryOrange,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      item['rider']!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${item['arena']} • ${item['date']}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: statusColor.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    item['status']!,
                                    style: TextStyle(
                                      color: statusColor,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
