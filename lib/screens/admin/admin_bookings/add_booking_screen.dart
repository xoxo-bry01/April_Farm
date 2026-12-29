import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../app_colours.dart';
import '../../../services/activity_log.dart';

class AddBookingScreen extends StatefulWidget {
  const AddBookingScreen({super.key});

  @override
  State<AddBookingScreen> createState() => _AddBookingScreenState();
}

class _AddBookingScreenState extends State<AddBookingScreen> {
  final TextEditingController _riderController = TextEditingController();
  List<Map<String, dynamic>> _events = [];
  String? _selectedEventId;
  int _numberOfPeople = 1;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  @override
  void dispose() {
    _riderController.dispose();
    super.dispose();
  }

  Future<void> _loadEvents() async {
    try {
      final rows = await Supabase.instance.client
          .from('tblEvent')
          .select('EventID, EventName, Date, StartTime, EndTime, EventPrice')
          .order('Date', ascending: true);
      if (!mounted) return;
      setState(() {
        _events = (rows as List)
            .map((r) => Map<String, dynamic>.from(r as Map))
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Could not load events: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  String _eventLabel(Map<String, dynamic> event) {
    final date = (event['Date'] ?? '').toString();
    final start = (event['StartTime'] ?? '').toString();
    final time = start.length >= 5 ? start.substring(0, 5) : start;
    return '${event['EventName']} — $date $time';
  }

  Future<void> _createBooking() async {
    final rider = _riderController.text.trim();
    if (rider.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter the rider name.')),
      );
      return;
    }
    if (_selectedEventId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please choose an event.')),
      );
      return;
    }
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You need to be signed in.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await Supabase.instance.client.from('tblBooking').insert({
        'UserID': user.id,
        // Explicit null: manual bookings link an event, not a session.
        'SessionID': null,
        'EventID': _selectedEventId,
        'NumberOfPeople': _numberOfPeople,
        'Status': 'Confirmed',
        'ConfirmedDate': DateTime.now().toIso8601String(),
        'ExternalName': rider,
      });
      final event = _events.firstWhere(
        (e) => e['EventID'].toString() == _selectedEventId,
        orElse: () => <String, dynamic>{},
      );
      final eventName = (event['EventName'] ?? 'an event').toString();
      await logActivity(
        'booking_created',
        'Created booking for $rider: $eventName',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking created.')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      debugPrint('Failed to create booking: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not create this booking. Please try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.orangeSoft),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Add Manual Booking',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(
                  color: AppColors.primaryOrange,
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Rider Name',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _riderController,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        hintText: 'Enter rider full name',
                        hintStyle:
                            const TextStyle(color: AppColors.textSecondary),
                        filled: true,
                        fillColor: AppColors.cardSurface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Event',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: AppColors.cardSurface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: _events.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Text(
                                'No events yet — add one from the Dashboard first.',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            )
                          : DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedEventId,
                                hint: const Text(
                                  'Choose an event',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                dropdownColor: AppColors.cardSurface,
                                isExpanded: true,
                                style: const TextStyle(
                                    color: AppColors.textPrimary),
                                items: _events.map((event) {
                                  final id =
                                      event['EventID'].toString();
                                  return DropdownMenuItem(
                                    value: id,
                                    child: Text(_eventLabel(event)),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(
                                        () => _selectedEventId = val);
                                  }
                                },
                              ),
                            ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Number of People',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline,
                              color: AppColors.primaryOrange),
                          onPressed: _numberOfPeople > 1
                              ? () => setState(() => _numberOfPeople--)
                              : null,
                        ),
                        Text(
                          '$_numberOfPeople',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline,
                              color: AppColors.primaryOrange),
                          onPressed: _numberOfPeople < 10
                              ? () => setState(() => _numberOfPeople++)
                              : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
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
                        onPressed: _isSaving ? null : _createBooking,
                        child: _isSaving
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Create Booking',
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
}