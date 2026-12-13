import 'dart:math';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../app_colours.dart';
import 'add_available_slot_screen.dart';

/// A random version-4 UUID, so we do not depend on a database default
/// for BlockedHoursID (same pattern as Add Event / Add Horse).
String _newUuid() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  String hex(int i) => bytes[i].toRadixString(16).padLeft(2, '0');
  return '${hex(0)}${hex(1)}${hex(2)}${hex(3)}-${hex(4)}${hex(5)}-'
      '${hex(6)}${hex(7)}-${hex(8)}${hex(9)}-'
      '${hex(10)}${hex(11)}${hex(12)}${hex(13)}${hex(14)}${hex(15)}';
}

class _Slot {
  final String label;
  final int startHour;
  final int endHour;

  const _Slot(this.label, this.startHour, this.endHour);
}

/// Manage Availability: real per-date slot controls saved to tblBlockedHours.
///
/// There is no "available slots" table — availability is the absence of a
/// blocked row. Switching a slot off inserts a tblBlockedHours row for that
/// date and hour; switching it on deletes every blocked row overlapping
/// that hour. The Daily arena diary reads the same table, so anything
/// blocked here shows as Blocked there.
class ManageAvailabilityScreen extends StatefulWidget {
  const ManageAvailabilityScreen({super.key});

  @override
  State<ManageAvailabilityScreen> createState() =>
      _ManageAvailabilityScreenState();
}

class _ManageAvailabilityScreenState extends State<ManageAvailabilityScreen> {
  static const List<_Slot> _slots = [
    _Slot('08:00 AM - 09:00 AM', 8, 9),
    _Slot('09:00 AM - 10:00 AM', 9, 10),
    _Slot('10:00 AM - 11:00 AM', 10, 11),
    _Slot('11:00 AM - 12:00 PM', 11, 12),
    _Slot('01:00 PM - 02:00 PM', 13, 14),
    _Slot('02:00 PM - 03:00 PM', 14, 15),
    _Slot('03:00 PM - 04:00 PM', 15, 16),
  ];

  static const List<String> _weekdays = [
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
  ];
  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  late DateTime _selectedDate;
  List<Map<String, dynamic>> _blocked = [];
  bool _isLoading = true;
  String? _loadError;
  final Set<int> _savingSlots = {};

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _loadBlocked();
  }

  String _dateKey(DateTime date) =>
      date.toIso8601String().substring(0, 10);

  String _dateLabel(DateTime date) =>
      '${_weekdays[date.weekday - 1]} ${date.day} '
      '${_months[date.month - 1]} ${date.year}';

  String _timeForDb(int hour) =>
      '${hour.toString().padLeft(2, '0')}:00:00';

  Future<void> _loadBlocked() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final rows = await Supabase.instance.client
          .from('tblBlockedHours')
          .select('BlockedHoursID, StartTime, EndTime, Reason')
          .eq('Date', _dateKey(_selectedDate))
          .order('StartTime', ascending: true);
      if (!mounted) return;
      setState(() {
        _blocked = (rows as List)
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Could not load blocked hours: $e');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = 'Could not load availability. Please try again.';
      });
    }
  }

  bool _isSlotClosed(_Slot slot) {
    final slotStart = _timeForDb(slot.startHour);
    final slotEnd = _timeForDb(slot.endHour);
    return _blocked.any((row) {
      final start = (row['StartTime'] ?? '').toString();
      final end = (row['EndTime'] ?? '').toString();
      return start.compareTo(slotEnd) < 0 && end.compareTo(slotStart) > 0;
    });
  }

  void _changeDate(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    if (day == _selectedDate) return;
    setState(() => _selectedDate = day);
    _loadBlocked();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2025, 1, 1),
      lastDate: DateTime(2030, 12, 31),
    );
    if (picked != null) _changeDate(picked);
  }

  Future<void> _onToggle(int index, bool open) async {
    if (_savingSlots.contains(index)) return;
    final slot = _slots[index];
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You need to be signed in.')),
      );
      return;
    }

    final slotStart = _timeForDb(slot.startHour);
    final slotEnd = _timeForDb(slot.endHour);
    final dateKey = _dateKey(_selectedDate);
    final previousBlocked = List<Map<String, dynamic>>.from(_blocked);
    String? newId;

    // Optimistic update so the switch moves straight away.
    setState(() {
      _savingSlots.add(index);
      if (open) {
        _blocked.removeWhere((row) {
          final start = (row['StartTime'] ?? '').toString();
          final end = (row['EndTime'] ?? '').toString();
          return start.compareTo(slotEnd) < 0 && end.compareTo(slotStart) > 0;
        });
      } else {
        newId = _newUuid();
        _blocked.add({
          'BlockedHoursID': newId,
          'StartTime': slotStart,
          'EndTime': slotEnd,
          'Reason': 'Closed by admin',
        });
      }
    });

    try {
      final client = Supabase.instance.client;
      if (open) {
        await client
            .from('tblBlockedHours')
            .delete()
            .eq('Date', dateKey)
            .lt('StartTime', slotEnd)
            .gt('EndTime', slotStart);
      } else {
        await client.from('tblBlockedHours').insert({
          'BlockedHoursID': newId,
          'Date': dateKey,
          'StartTime': slotStart,
          'EndTime': slotEnd,
          'Reason': 'Closed by admin',
          'CreatedBy': user.id,
        });
      }
    } catch (e) {
      debugPrint('Could not save availability: $e');
      if (!mounted) return;
      // Revert the optimistic change and tell the admin it did not save.
      setState(() => _blocked = previousBlocked);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not save — please try again.')),
      );
    } finally {
      if (mounted) setState(() => _savingSlots.remove(index));
    }
  }

  Future<void> _openBlockCustomHours() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => const BlockCustomHoursScreen(),
      ),
    );
    if (changed == true) _loadBlocked();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'Manage Availability',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Date selector: < Tue 8 Dec 2026 >
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left,
                        color: AppColors.textPrimary),
                    onPressed: () => _changeDate(
                        _selectedDate.subtract(const Duration(days: 1))),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: _pickDate,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          _dateLabel(_selectedDate),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right,
                        color: AppColors.textPrimary),
                    onPressed: () => _changeDate(
                        _selectedDate.add(const Duration(days: 1))),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Open Slot Controls',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Switch a slot on to make it bookable, or off to block it for the selected date.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Switching a slot off blocks that hour — it shows as Blocked in the Arena Diary.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 16),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(
                  child: CircularProgressIndicator(
                      color: AppColors.primaryOrange),
                ),
              )
            else if (_loadError != null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Column(
                    children: [
                      Text(
                        _loadError!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 15),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _loadBlocked,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryOrange,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                ),
              )
            else
              ..._slots.asMap().entries.map((entry) {
                final index = entry.key;
                final slot = entry.value;
                final closed = _isSlotClosed(slot);
                final saving = _savingSlots.contains(index);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.cardSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: closed
                            ? Colors.grey.shade800
                            : AppColors.primaryOrange.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                slot.label,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                closed ? 'Blocked' : 'Open',
                                style: TextStyle(
                                  color: closed
                                      ? AppColors.statusRed
                                      : AppColors.statusGreen,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (saving)
                          const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: AppColors.primaryOrange,
                              strokeWidth: 2,
                            ),
                          )
                        else
                          Switch(
                            value: !closed,
                            activeThumbColor: AppColors.primaryOrange,
                            onChanged: (value) => _onToggle(index, value),
                          ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _openBlockCustomHours,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryOrange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Block Custom Hours',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ),
      ),
    );
  }
}