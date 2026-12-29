import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app_colours.dart';
import '../../../models/booking.dart';
import '../../messages/messages_screen.dart';
import '../../profile/horse_detail_screen.dart';

/// Admin deep-dive into one customer: who they are, how to contact
/// them, their horses, livery, bookings, and chat with them.
class CustomerDetailScreen extends StatefulWidget {
  final String userId;
  final String name;
  final String email;
  final String username;

  const CustomerDetailScreen({
    super.key,
    required this.userId,
    required this.name,
    required this.email,
    required this.username,
  });

  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  Map<String, dynamic>? _user;
  List<Map<String, dynamic>> _horses = [];
  List<Map<String, dynamic>> _livery = [];
  List<_BookingLine> _bookings = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final client = Supabase.instance.client;
    try {
      _user = await client
          .from('tblUser')
          .select(
              'FirstName, Surname, Username, EmailAddress, Telephone, DateOfBirth, ProfileImage, PushNotifications, EmailNotifications, SmsReminders')
          .eq('UserID', widget.userId)
          .maybeSingle();
    } catch (e) {
      debugPrint('Could not load customer: $e');
    }
    try {
      final rows = await client
          .from('tblHorse')
          .select('HorseID, Name, Breed, Height, Age, Notes, ImageURL')
          .eq('UserID', widget.userId)
          .order('Name', ascending: true);
      _horses = (rows as List)
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList();
    } catch (e) {
      debugPrint('Could not load customer horses: $e');
    }
    try {
      final rows = await client
          .from('tblLivery')
          .select('LiveryID, StartDate, EndDate')
          .eq('UserID', widget.userId);
      _livery = (rows as List)
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList();
    } catch (e) {
      debugPrint('Could not load customer livery: $e');
    }
    try {
      final rows = await client
          .from('tblBooking')
          .select(
              'BookingID, UserID, SessionID, EventID, NumberOfPeople, Status, ConfirmedDate, ExternalName')
          .eq('UserID', widget.userId);
      final bookings = (rows as List)
          .map((row) => Booking.fromJson(Map<String, dynamic>.from(row as Map)))
          .toList();
      final lines = <_BookingLine>[];
      for (final booking in bookings) {
        final resolved = await Booking.resolveDisplayInfo(booking);
        lines.add(_BookingLine(
          title: resolved.sessionOrEventName ?? 'April Farm Booking',
          when: [
            if (resolved.sessionOrEventDate != null)
              '${resolved.sessionOrEventDate!.day}/${resolved.sessionOrEventDate!.month}/${resolved.sessionOrEventDate!.year}',
            if (resolved.sessionOrEventTime != null)
              resolved.sessionOrEventTime!,
          ].join(' '),
          status: booking.status,
        ));
      }
      _bookings = lines;
    } catch (e) {
      debugPrint('Could not load customer bookings: $e');
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  String get _fullName {
    final first = (_user?['FirstName'] ?? '').toString().trim();
    final surname = (_user?['Surname'] ?? '').toString().trim();
    final joined = [first, surname].where((s) => s.isNotEmpty).join(' ');
    return joined.isNotEmpty ? joined : widget.name;
  }

  String get _initials {
    final parts = _fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'AF';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String get _age {
    final dob = DateTime.tryParse((_user?['DateOfBirth'] ?? '').toString());
    if (dob == null) return 'Not added yet';
    final now = DateTime.now();
    var age = now.year - dob.year;
    if (now.month < dob.month ||
        (now.month == dob.month && now.day < dob.day)) {
      age--;
    }
    return '$age years old';
  }

  Widget _fact(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label.toUpperCase(),
              style: const TextStyle(
                  color: AppColors.orangeSoft,
                  fontSize: 10,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(value.isEmpty ? 'Not added yet' : value,
              style: const TextStyle(
                  color: AppColors.cream,
                  fontSize: 13,
                  fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }

  Widget _section(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 26, bottom: 12),
      child: Text(title,
          style: GoogleFonts.fraunces(
              color: AppColors.cream,
              fontSize: 21,
              fontWeight: FontWeight.w600)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final photo = (_user?['ProfileImage'] ?? '').toString();
    final phone = (_user?['Telephone'] ?? '').toString();
    final email = ((_user?['EmailAddress'] ?? '').toString().isNotEmpty
        ? _user!['EmailAddress'].toString()
        : widget.email);
    final contactPrefs = <String>[
      if (_user?['PushNotifications'] == true) 'Push notifications',
      if (_user?['EmailNotifications'] == true) 'Email',
      if (_user?['SmsReminders'] == true) 'Text reminders',
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.orangeSoft),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Customer',
            style: GoogleFonts.fraunces(
                color: AppColors.cream,
                fontSize: 21,
                fontWeight: FontWeight.w600)),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.orangeSoft))
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.06)),
                  ),
                  child: Column(children: [
                    Container(
                      width: 110,
                      height: 110,
                      decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: AppColors.warmSunset),
                      clipBehavior: Clip.antiAlias,
                      child: photo.isNotEmpty
                          ? Image.memory(base64Decode(photo),
                              fit: BoxFit.cover)
                          : Center(
                              child: Text(_initials,
                                  style: GoogleFonts.fraunces(
                                      color: const Color(0xFF2B1A0E),
                                      fontSize: 36,
                                      fontWeight: FontWeight.w600))),
                    ),
                    const SizedBox(height: 16),
                    Text(_fullName,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.fraunces(
                            color: AppColors.cream,
                            fontSize: 30,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    const Text('Rider · April Farm community',
                        style: TextStyle(
                            color: AppColors.textSecondary, fontSize: 13)),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MessagesScreen(
                              isAdmin: true,
                              customerId: widget.userId,
                              customerName: _fullName,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.chat_bubble_outline, size: 18),
                        label: Text('Chat with ${_fullName.split(' ').first}'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.orangeSoft,
                          foregroundColor: const Color(0xFF2B1A0E),
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999)),
                        ),
                      ),
                    ),
                  ]),
                ),
                _section('About them'),
                Row(children: [
                  _fact('Email', email),
                  const SizedBox(width: 12),
                  _fact('Phone', phone),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  _fact('Age', _age),
                  const SizedBox(width: 12),
                  _fact('Username',
                      ((_user?['Username'] ?? widget.username).toString())),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  _fact('How to contact them',
                      contactPrefs.isEmpty ? '' : contactPrefs.join(', ')),
                  const SizedBox(width: 12),
                  _fact(
                      'DIY Livery',
                      _livery.isEmpty
                          ? 'No livery place'
                          : 'Since ${(_livery.first['StartDate'] ?? '').toString()}'),
                ]),
                _section('Their horses (${_horses.length})'),
                if (_horses.isEmpty)
                  const Text('No horses added yet.',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 13))
                else
                  for (final horse in _horses)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: InkWell(
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    HorseDetailScreen(horse: horse))),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.cardSurface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: Colors.white.withValues(alpha: 0.06)),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Row(children: [
                            SizedBox(
                              width: 96,
                              height: 96,
                              child: (horse['ImageURL'] ?? '')
                                      .toString()
                                      .isNotEmpty
                                  ? Image.network(
                                      horse['ImageURL'].toString(),
                                      fit: BoxFit.cover)
                                  : Image.asset('Assets/Images/arena.jpg',
                                      fit: BoxFit.cover),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                        (horse['Name'] ?? 'Horse').toString(),
                                        style: GoogleFonts.fraunces(
                                            color: AppColors.cream,
                                            fontSize: 20,
                                            fontWeight: FontWeight.w600)),
                                    const SizedBox(height: 4),
                                    Text(
                                      [
                                        if ((horse['Breed'] ?? '')
                                            .toString()
                                            .isNotEmpty)
                                          horse['Breed'].toString(),
                                        if (horse['Age'] != null)
                                          '${horse['Age']} years',
                                      ].join(' · '),
                                      style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 12),
                                    ),
                                  ]),
                            ),
                            const Padding(
                              padding: EdgeInsets.only(right: 16),
                              child: Icon(Icons.north_east,
                                  color: AppColors.orangeSoft, size: 20),
                            ),
                          ]),
                        ),
                      ),
                    ),
                _section('Bookings (${_bookings.length})'),
                if (_bookings.isEmpty)
                  const Text('No bookings yet.',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 13))
                else
                  for (final booking in _bookings)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.cardSurface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.06)),
                        ),
                        child: Row(children: [
                          const Icon(Icons.calendar_month_outlined,
                              color: AppColors.orangeSoft, size: 22),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(booking.title,
                                      style: const TextStyle(
                                          color: AppColors.cream,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600)),
                                  if (booking.when.isNotEmpty)
                                    Text(booking.when,
                                        style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 12)),
                                ]),
                          ),
                          Text(booking.status.toUpperCase(),
                              style: const TextStyle(
                                  color: AppColors.amber,
                                  fontSize: 10,
                                  letterSpacing: 1.2,
                                  fontWeight: FontWeight.w700)),
                        ]),
                      ),
                    ),
              ],
            ),
    );
  }
}

class _BookingLine {
  final String title;
  final String when;
  final String status;

  const _BookingLine({
    required this.title,
    required this.when,
    required this.status,
  });
}
