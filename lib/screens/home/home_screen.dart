import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app_colours.dart';
import '../../app_logo.dart';
import '../../models/booking.dart';
import '../../providers/booking_provider.dart';
import '../booking/booking_service_screen.dart';
import '../booking/events_screen.dart';
import '../my_bookings/booking_detail_screen.dart';
import '../messages/messages_screen.dart';
import '../booking/service_details_screen.dart';
import '../profile/my_horses_screen.dart';
import '../notifications/notifications_screen.dart';
import '../profile/profile_screen.dart';

const List<String> _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _firstName;
  String? _weatherLabel;
  List<Map<String, dynamic>> _events = [];

  @override
  void initState() {
    super.initState();
    _loadFirstName();
    _loadWeather();
    _loadEvents();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadBookings());
  }

  Future<void> _loadFirstName() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      final row = await Supabase.instance.client
          .from('tblUser')
          .select('FirstName')
          .eq('UserID', user.id)
          .maybeSingle();
      final name = row?['FirstName']?.toString().trim();
      if (!mounted) return;
      if (name != null && name.isNotEmpty) {
        setState(() => _firstName = name);
      }
    } catch (e) {
      debugPrint('Could not load first name for Home: $e');
    }
  }

  Future<void> _loadWeather() async {
    try {
      final uri = Uri.parse(
        'https://api.open-meteo.com/v1/forecast?latitude=51.35&longitude=-1.28&current=temperature_2m,weather_code',
      );
      final response =
          await http.get(uri).timeout(const Duration(seconds: 8));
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

  Future<void> _loadEvents() async {
    try {
      final today = DateTime.now();
      final rows = await Supabase.instance.client
          .from('tblEvent')
          .select('EventID, EventName, Date, StartTime, EndTime, EventPrice, Capacity')
          .gte('Date',
              '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}')
          .order('Date', ascending: true)
          .limit(3);
      if (!mounted) return;
      setState(() {
        _events = (rows as List)
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList();
      });
    } catch (e) {
      debugPrint('Could not load events for Home: $e');
    }
  }

  Future<void> _loadBookings() async {
    if (!mounted) return;
    try {
      await context.read<BookingProvider>().loadCustomerBookings();
    } catch (e) {
      debugPrint('Could not load bookings for Home: $e');
    }
  }

  String _formatDate(DateTime date) {
    return '${_weekdays[date.weekday - 1]} ${date.day} ${_months[date.month - 1]} ${date.year}';
  }

  void _open(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final dayPart = hour < 12
        ? 'Morning'
        : hour < 18
            ? 'Afternoon'
            : 'Evening';
    final greeting =
        _firstName == null ? '$dayPart' : '$dayPart, $_firstName';
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeOut,
          builder: (context, value, child) => Opacity(
            opacity: value,
            child: Transform.translate(
              offset: Offset(0, 14 * (1 - value)),
              child: child,
            ),
          ),
          child: SingleChildScrollView(
          padding: const EdgeInsets.all(14.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const AppLogo(size: 40),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'April Farm',
                      style: GoogleFonts.fraunces(
                        color: AppColors.cream,
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.notifications_outlined,
                      color: AppColors.textPrimary,
                    ),
                    onPressed: () => _open(const NotificationsScreen()),
                  ),
                  GestureDetector(
                    onTap: () => _open(const ProfileScreen()),
                    child: CircleAvatar(
                    radius: 17,
                    backgroundColor:
                        AppColors.primaryOrange.withValues(alpha: 0.2),
                    child: Text(
                      (_firstName ?? 'A')[0].toUpperCase(),
                      style: const TextStyle(
                        color: AppColors.primaryOrange,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                greeting,
                style: GoogleFonts.fraunces(
                  color: AppColors.cream,
                  fontSize: 32,
                  fontWeight: FontWeight.w600,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'A little time in the saddle awaits.',
                style: GoogleFonts.fraunces(
                  color: AppColors.orangePale,
                  fontSize: 16,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildChip(
                      Icons.wb_sunny_outlined,
                      _weatherLabel ?? 'Headley weather…',
                      AppColors.amber,
                    ),
                    const SizedBox(width: 8),
                    _buildChip(
                      Icons.location_on_outlined,
                      'Headley, Newbury',
                      AppColors.statusGreen,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Stack(
                  children: [
                    Image.asset(
                      'Assets/Images/arena.jpg',
                      height: 150,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        height: 150,
                        color: AppColors.greenTint,
                      ),
                    ),
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.55),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 16,
                      bottom: 14,
                      child: Text(
                        'Headley, Newbury',
                        style: GoogleFonts.fraunces(
                          color: AppColors.cream,
                          fontSize: 20,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _buildNextBooking(context),
              const SizedBox(height: 24),
              Text(
                'Quick Actions',
                style: GoogleFonts.fraunces(
                  color: AppColors.cream,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 2.6,
                children: [
                  _buildQuickAction(
                    icon: Icons.school_outlined,
                    label: 'Book Lesson',
                    color: AppColors.primaryOrange,
                    onTap: () => _open(const ServiceDetailsScreen(
                      serviceTitle: 'Private Lessons',
                      price: 'From £45/hr',
                      description: '1-on-1 instruction with Sharon Quant, UKCC Level 3 coach, in the 50m x 60m sand/fibre arena at Headley.',
                    )),
                  ),
                  _buildQuickAction(
                    icon: Icons.stadium_outlined,
                    label: 'Arena Hire',
                    color: AppColors.statusGreen,
                    onTap: () => _open(const MessagesScreen(
                      prefill: 'Hi Sharon, I would like to hire the arena. Please could you tell me about availability and prices?',
                      enquiryType: 'arena_hire',
                    )),
                  ),
                  _buildQuickAction(
                    icon: Icons.groups_outlined,
                    label: 'Clinics',
                    color: AppColors.sky,
                    onTap: () => _open(const EventTypesScreen()),
                  ),
                  _buildQuickAction(
                    icon: Icons.pets_outlined,
                    label: 'My Horses',
                    color: AppColors.violet,
                    onTap: () => _open(const MyHorsesScreen()),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _buildArenaAvailability(context),
              const SizedBox(height: 24),
              Text(
                'Upcoming Events & Clinics',
                style: GoogleFonts.fraunces(
                  color: AppColors.cream,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              if (_events.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Text(
                    'No upcoming events right now. Check back soon.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                )
              else
                for (final event in _events) ...[
                  _buildEventCard(event),
                  const SizedBox(height: 12),
                ],
              if (_events.isNotEmpty)
                OutlinedButton(
                  onPressed: () => _open(const EventTypesScreen()),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.cream,
                    side: BorderSide(color: AppColors.orangeSoft.withValues(alpha: 0.6)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  child: const Text('Show all events & clinics'),
                ),
            ],
          ),
          ),
        ),
      ),
    );
  }

  Widget _buildChip(IconData icon, String label, Color color) {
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
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNextBooking(BuildContext context) {
    final bookings = context.watch<BookingProvider>().userBookings;
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final upcoming = bookings
        .where(
          (b) =>
              b.status != 'Cancelled' &&
              b.sessionOrEventDate != null &&
              !b.sessionOrEventDate!.isBefore(todayStart),
        )
        .toList()
      ..sort((a, b) => a.sessionOrEventDate!.compareTo(b.sessionOrEventDate!));

    if (upcoming.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: AppColors.heroGreen,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Next Booking',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 6),
            const Text(
              'Nothing booked yet',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Book a lesson, arena hire or clinic and it will show up here.',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.orangeSoft,
                foregroundColor: const Color(0xFF2B1A0E),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              onPressed: () => _open(const BookingServiceScreen()),
              child: const Text(
                'Book Now',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      );
    }

    final Booking booking = upcoming.first;
    final days = booking.sessionOrEventDate!.difference(todayStart).inDays;
    final countdown = days == 0
        ? 'Today'
        : days == 1
            ? 'Tomorrow'
            : 'In $days days';
    return GestureDetector(
      onTap: () => _open(BookingDetailScreen(booking: booking)),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: AppColors.heroGreen,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Next Booking',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 6),
            Text(
              booking.displayTitle,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '📅 ${_formatDate(booking.sessionOrEventDate!)}'
              '${booking.sessionOrEventTime != null ? ' • ${booking.sessionOrEventTime}' : ''}',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 4),
            const Text(
              '📍 April Farm, Headley',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '● $countdown • ${booking.status}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildArenaAvailability(BuildContext context) {
    final bookings = context.watch<BookingProvider>().userBookings;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayCount = bookings.where((b) {
      final d = b.sessionOrEventDate;
      return b.status != 'Cancelled' &&
          d != null &&
          DateTime(d.year, d.month, d.day) == today;
    }).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Live Arena Availability',
                style: GoogleFonts.fraunces(
                  color: AppColors.cream,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: AppColors.textSecondary,
              size: 20,
            ),
          ],
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () => _open(const BookingServiceScreen()),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.cardSurface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        todayCount == 0
                            ? 'Arena quiet today'
                            : '$todayCount booking(s) in the arena today',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.statusGreen.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'OPEN',
                        style: TextStyle(
                          color: AppColors.statusGreen,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: (todayCount / 8).clamp(0.04, 1.0),
                    minHeight: 7,
                    backgroundColor: Colors.white.withValues(alpha: 0.08),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.statusGreen,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  '50m x 60m sand/fibre arena • Tap to book a slot',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEventCard(Map<String, dynamic> event) {
    final date = DateTime.tryParse('${event['Date'] ?? ''}');
    final price = event['EventPrice'];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              'Assets/Images/arena.jpg',
              width: 72,
              height: 72,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                width: 72,
                height: 72,
                color: AppColors.deepGreen,
                child: const Icon(Icons.landscape_outlined,
                    color: Colors.white70),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (event['EventName'] ?? 'Event').toString(),
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    if (date != null) _formatDate(date),
                    if (price != null) '£$price',
                  ].join(' • '),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.orangeSoft,
                    foregroundColor: const Color(0xFF2B1A0E),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  onPressed: () => _open(EventDetailsScreen(event: event, eventTypeName: 'Event')),
                  child: const Text(
                    'Book Now',
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                color.withValues(alpha: 0.22),
                AppColors.cardSurface,
              ],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withValues(alpha: 0.28)),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                  border: Border.all(color: color.withValues(alpha: 0.35)),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
