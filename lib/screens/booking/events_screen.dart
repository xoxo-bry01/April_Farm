import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app_colours.dart';
import '../../providers/booking_provider.dart';
import 'booking_success_screen.dart';

// ---------------------------------------------------------------------------
// Small helpers shared by the three screens in this file.
// ---------------------------------------------------------------------------

const List<String> _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// "2026-12-12" -> "Sat 12 Dec 2026"
String _formatDate(dynamic value) {
  final date = DateTime.tryParse(value?.toString() ?? '');
  if (date == null) return 'Date to be confirmed';
  return '${_weekdays[date.weekday - 1]} ${date.day} ${_months[date.month - 1]} ${date.year}';
}

/// "10:00:00" + "12:00:00" -> "10:00 - 12:00"
String _formatTimeRange(dynamic start, dynamic end) {
  String short(dynamic value) {
    final text = value?.toString() ?? '';
    return text.length >= 5 ? text.substring(0, 5) : text;
  }

  final startText = short(start);
  final endText = short(end);
  if (startText.isEmpty) return 'Time to be confirmed';
  return endText.isEmpty ? startText : '$startText - $endText';
}

String _formatPrice(num? value) {
  if (value == null || value == 0) return 'Free';
  return '£${value.toStringAsFixed(2)}';
}

PreferredSizeWidget _buildAppBar(BuildContext context, String title) {
  return AppBar(
    backgroundColor: AppColors.background,
    elevation: 0,
    leading: IconButton(
      icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
      onPressed: () => Navigator.pop(context),
    ),
    title: Text(
      title,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
}

Widget _messageView(String message, {VoidCallback? onRetry}) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 15,
              height: 1.4,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            TextButton(
              onPressed: onRetry,
              child: const Text(
                'Try again',
                style: TextStyle(color: AppColors.primaryOrange),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Screen 1: the sections (event types) the owner has set up.
// Reads tblEventType, so a new type added by the owner appears automatically.
// ---------------------------------------------------------------------------

class EventTypesScreen extends StatefulWidget {
  const EventTypesScreen({super.key});

  @override
  State<EventTypesScreen> createState() => _EventTypesScreenState();
}

class _EventTypesScreenState extends State<EventTypesScreen> {
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final rows = await Supabase.instance.client
        .from('tblEventType')
        .select('EventTypeID, EventType')
        .order('EventType', ascending: true);
    return List<Map<String, dynamic>>.from(rows);
  }

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(context, 'Events & Clinics'),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryOrange),
            );
          }
          if (snapshot.hasError) {
            debugPrint('Could not load tblEventType: ${snapshot.error}');
            return _messageView(
              'We could not load events right now. Please try again.',
              onRetry: _reload,
            );
          }
          final rawTypes = snapshot.data ?? [];
          // Youngstars / Young Stars Club are the same programme
          // seeded twice, so show one Youngstars card that loads
          // events from every matching type.
          final young = rawTypes.where((t) {
            final n = (t['EventType'] ?? '').toString().toLowerCase().replaceAll(' ', '');
            return n.contains('youngstar') || n.contains('youngstars');
          }).toList();
          final types = rawTypes.where((t) => !young.contains(t)).toList();
          if (young.isNotEmpty) {
            types.add({
              'EventTypeID': young.first['EventTypeID'],
              'EventType': 'Youngstars',
              'MergedIDs': young.map((t) => t['EventTypeID'].toString()).toList(),
            });
          }
          if (types.isEmpty) {
            return _messageView(
              'No events have been added yet. Please check back soon.',
              onRetry: _reload,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: types.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) => _buildTypeCard(types[index]),
          );
        },
      ),
    );
  }

  Widget _buildTypeCard(Map<String, dynamic> type) {
    final name = type['EventType']?.toString() ?? 'Events';
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => EventListScreen(
              eventTypeId: type['EventTypeID'].toString(),
              eventTypeName: name,
              mergedTypeIds: (type['MergedIDs'] as List?)?.map((x) => x.toString()).toList(),
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.event_outlined,
                color: AppColors.primaryOrange,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                name,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Screen 2: upcoming events of one type (only what the owner has uploaded).
// ---------------------------------------------------------------------------

class EventListScreen extends StatefulWidget {
  final String eventTypeId;
  final String eventTypeName;
  final List<String>? mergedTypeIds;

  const EventListScreen({
    super.key,
    required this.eventTypeId,
    required this.eventTypeName,
    this.mergedTypeIds,
  });

  @override
  State<EventListScreen> createState() => _EventListScreenState();
}

class _EventListScreenState extends State<EventListScreen> {
  late Future<List<Map<String, dynamic>>> _future;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final now = DateTime.now();
    final today =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final rows = await Supabase.instance.client
        .from('tblEvent')
        .select(
          'EventID, EventName, Description, Date, StartTime, EndTime, Capacity, EventPrice',
        )
        .inFilter('EventTypeID', widget.mergedTypeIds ?? [widget.eventTypeId])
        .gte('Date', today)
        .order('Date', ascending: true)
        .order('StartTime', ascending: true);
    return List<Map<String, dynamic>>.from(rows);
  }

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(context, widget.eventTypeName),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryOrange),
            );
          }
          if (snapshot.hasError) {
            debugPrint('Could not load tblEvent: ${snapshot.error}');
            return _messageView(
              'We could not load these events right now. Please try again.',
              onRetry: _reload,
            );
          }
          final events = snapshot.data ?? [];
          if (events.isEmpty) {
            return _messageView(
              'There are no upcoming ${widget.eventTypeName.toLowerCase()} right now. Please check back soon.',
              onRetry: _reload,
            );
          }
          final shown = events.where((ev) => (ev['EventName'] ?? '').toString().toLowerCase().contains(_query)).toList();
          return Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: TextField(
                onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                style: const TextStyle(color: AppColors.cream, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Search ${widget.eventTypeName.toLowerCase()}…',
                  hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary, size: 18),
                  filled: true, fillColor: AppColors.cardSurface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide.none),
                ),
              ),
            ),
            Expanded(child: shown.isEmpty
              ? _messageView('No events match your search.')
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: shown.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) => _buildEventCard(shown[index]),
                )),
          ]);
        },
      ),
    );
  }

  Widget _buildEventCard(Map<String, dynamic> event) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => EventDetailsScreen(
              event: event,
              eventTypeName: widget.eventTypeName,
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset('Assets/Images/arena.jpg', width: 72, height: 72, fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(width: 72, height: 72, color: AppColors.deepGreen, child: const Icon(Icons.landscape_outlined, color: Colors.white70))),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event['EventName']?.toString() ?? 'Event',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _formatDate(event['Date']),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _formatTimeRange(event['StartTime'], event['EndTime']),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _formatPrice(event['EventPrice'] as num?),
                    style: const TextStyle(
                      color: AppColors.primaryOrange,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.orangeSoft, foregroundColor: const Color(0xFF2B1A0E), padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999))),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => EventDetailsScreen(event: event, eventTypeName: widget.eventTypeName))),
                    child: const Text('Buy Tickets', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Screen 3: one event's details + book it. Saves to tblBooking with the real
// EventID, so it satisfies the booking_session_or_event rule in the database.
// ---------------------------------------------------------------------------

class EventDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> event;
  final String eventTypeName;

  const EventDetailsScreen({
    super.key,
    required this.event,
    required this.eventTypeName,
  });

  @override
  State<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends State<EventDetailsScreen> {
  int _numberOfPeople = 1;
  bool _isBooking = false;

  /// Customers can book up to 10 places, or fewer if the event is smaller.
  int get _maxPeople {
    final capacity = (widget.event['Capacity'] as num?)?.toInt() ?? 10;
    if (capacity < 1) return 1;
    return capacity > 10 ? 10 : capacity;
  }

  double get _pricePerPerson =>
      (widget.event['EventPrice'] as num?)?.toDouble() ?? 0;

  Future<void> _bookEvent() async {
    if (_isBooking) return;
    setState(() => _isBooking = true);
    try {
      await context.read<BookingProvider>().addCustomerBooking(
            numberOfPeople: _numberOfPeople,
            eventId: widget.event['EventID'].toString(),
          );
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const BookingSuccessScreen(),
        ),
        (route) => route.isFirst,
      );
    } catch (e) {
      debugPrint('Failed to book event: $e');
      if (!mounted) return;
      // The technical detail only shows while developing (flutter run).
      final detail = kDebugMode ? ': $e' : '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not complete your booking$detail'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isBooking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;
    final description = event['Description']?.toString() ?? '';
    final total = _pricePerPerson * _numberOfPeople;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(context, widget.eventTypeName),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.cardSurface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            event['EventName']?.toString() ?? 'Event',
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (description.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(
                              description,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 14,
                                height: 1.4,
                              ),
                            ),
                          ],
                          const Divider(
                            color: AppColors.textSecondary,
                            height: 28,
                          ),
                          _buildRow('Date', _formatDate(event['Date'])),
                          const SizedBox(height: 10),
                          _buildRow(
                            'Time',
                            _formatTimeRange(
                              event['StartTime'],
                              event['EndTime'],
                            ),
                          ),
                          const SizedBox(height: 10),
                          _buildRow(
                            'Price per person',
                            _formatPrice(event['EventPrice'] as num?),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Number of People',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.cardSurface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'People',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.remove_circle_outline,
                                  color: AppColors.primaryOrange,
                                ),
                                onPressed: _numberOfPeople > 1
                                    ? () => setState(() => _numberOfPeople--)
                                    : null,
                              ),
                              Text(
                                '$_numberOfPeople',
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.add_circle_outline,
                                  color: AppColors.primaryOrange,
                                ),
                                onPressed: _numberOfPeople < _maxPeople
                                    ? () => setState(() => _numberOfPeople++)
                                    : null,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildRow(
                      'Total',
                      _formatPrice(total),
                      isHighlighted: true,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Online payment is coming soon, so you will not be charged yet.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryOrange,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _isBooking ? null : _bookEvent,
                child: _isBooking
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Confirm Booking',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(String label, String value, {bool isHighlighted = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        ),
        Text(
          value,
          style: TextStyle(
            color:
                isHighlighted ? AppColors.primaryOrange : AppColors.textPrimary,
            fontSize: 14,
            fontWeight: isHighlighted ? FontWeight.bold : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
