import 'dart:math';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app_colours.dart';
import '../../../services/activity_log.dart';

const List<String> _shortMonths = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String _two(int value) => value.toString().padLeft(2, '0');

/// A random version-4 UUID, so we do not depend on a database default.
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

class AddEventScreen extends StatefulWidget {
  const AddEventScreen({super.key});

  @override
  State<AddEventScreen> createState() => _AddEventScreenState();
}

class _AddEventScreenState extends State<AddEventScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _capacityController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();

  List<Map<String, dynamic>> _eventTypes = [];
  String? _selectedTypeId;
  DateTime? _date;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  bool _isLoadingTypes = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadEventTypes();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _capacityController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _loadEventTypes() async {
    try {
      final rows = await Supabase.instance.client
          .from('tblEventType')
          .select('EventTypeID, EventType')
          .order('EventType', ascending: true);
      if (!mounted) return;
      setState(() {
        _eventTypes = List<Map<String, dynamic>>.from(rows);
        _isLoadingTypes = false;
      });
    } catch (e) {
      debugPrint('Could not load tblEventType: $e');
      if (!mounted) return;
      setState(() {
        _isLoadingTypes = false;
      });
    }
  }

  Widget _darkPickerTheme(BuildContext context, Widget? child) {
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: const ColorScheme.dark(
          primary: AppColors.primaryOrange,
          onPrimary: Colors.white,
          surface: AppColors.cardSurface,
          onSurface: AppColors.textPrimary,
        ),
      ),
      child: child!,
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
      builder: _darkPickerTheme,
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: (isStart ? _startTime : _endTime) ??
          const TimeOfDay(hour: 10, minute: 0),
      builder: _darkPickerTheme,
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startTime = picked;
        } else {
          _endTime = picked;
        }
      });
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> _saveEvent() async {
    if (_isSaving) return;

    final name = _nameController.text.trim();
    final description = _descriptionController.text.trim();
    final capacity = int.tryParse(_capacityController.text.trim());
    final price =
        double.tryParse(_priceController.text.trim().replaceAll('£', ''));

    if (_selectedTypeId == null) {
      _showMessage('Please choose an event type.');
      return;
    }
    if (name.isEmpty) {
      _showMessage('Please enter an event name.');
      return;
    }
    if (description.isEmpty) {
      _showMessage('Please add a short description.');
      return;
    }
    if (_date == null) {
      _showMessage('Please choose a date.');
      return;
    }
    if (_startTime == null || _endTime == null) {
      _showMessage('Please choose a start and end time.');
      return;
    }
    final startMinutes = _startTime!.hour * 60 + _startTime!.minute;
    final endMinutes = _endTime!.hour * 60 + _endTime!.minute;
    if (endMinutes <= startMinutes) {
      _showMessage('The end time must be after the start time.');
      return;
    }
    if (capacity == null || capacity < 1) {
      _showMessage('Please enter how many places are available.');
      return;
    }
    if (price == null || price < 0) {
      _showMessage('Please enter a price (use 0 for a free event).');
      return;
    }

    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      _showMessage('Please sign in again.');
      return;
    }

    setState(() => _isSaving = true);
    try {
      await Supabase.instance.client.from('tblEvent').insert({
        'EventID': _newUuid(),
        'EventTypeID': _selectedTypeId,
        'EventName': name,
        'Description': description,
        'Date': '${_date!.year}-${_two(_date!.month)}-${_two(_date!.day)}',
        'StartTime': '${_two(_startTime!.hour)}:${_two(_startTime!.minute)}:00',
        'EndTime': '${_two(_endTime!.hour)}:${_two(_endTime!.minute)}:00',
        'Capacity': capacity,
        'EventPrice': price,
        'CreatedBy': user.id,
        // No coach is assigned yet. Sent as empty on purpose.
        'Coach': null,
      });
      await logActivity('event_created', 'Created event: "$name"');
      if (!mounted) return;
      _showMessage('Event added. Customers can now see and book it.');
      Navigator.pop(context);
    } catch (e) {
      debugPrint('Failed to add event: $e');
      if (!mounted) return;
      final detail = kDebugMode ? ': $e' : '';
      _showMessage('Could not add the event$detail');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: AppColors.textSecondary),
      prefixIcon: Icon(icon, color: AppColors.textSecondary),
      filled: true,
      fillColor: AppColors.cardSurface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _pickerTile({
    required String label,
    required String? value,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.textSecondary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                value ?? label,
                style: TextStyle(
                  color: value == null
                      ? AppColors.textSecondary
                      : AppColors.textPrimary,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateText = _date == null
        ? null
        : '${_date!.day} ${_shortMonths[_date!.month - 1]} ${_date!.year}';
    final startText = _startTime == null
        ? null
        : '${_two(_startTime!.hour)}:${_two(_startTime!.minute)}';
    final endText = _endTime == null
        ? null
        : '${_two(_endTime!.hour)}:${_two(_endTime!.minute)}';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Add Event',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _sectionLabel('Event type'),
            if (_isLoadingTypes)
              const Center(
                child: CircularProgressIndicator(
                  color: AppColors.primaryOrange,
                ),
              )
            else if (_eventTypes.isEmpty)
              const Text(
                'No event types found. Add one in the database first.',
                style: TextStyle(color: AppColors.textSecondary),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _eventTypes.map((type) {
                  final id = type['EventTypeID'].toString();
                  final isSelected = id == _selectedTypeId;
                  return ChoiceChip(
                    label: Text(type['EventType']?.toString() ?? 'Event'),
                    selected: isSelected,
                    showCheckmark: false,
                    selectedColor: AppColors.primaryOrange,
                    backgroundColor: AppColors.cardSurface,
                    labelStyle: TextStyle(
                      color:
                          isSelected ? Colors.white : AppColors.textSecondary,
                      fontWeight: FontWeight.bold,
                    ),
                    side: BorderSide.none,
                    onSelected: (_) => setState(() => _selectedTypeId = id),
                  );
                }).toList(),
              ),
            const SizedBox(height: 20),
            TextField(
              controller: _nameController,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: _inputDecoration('Event name', Icons.title),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _descriptionController,
              maxLines: 4,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: _inputDecoration(
                'Description (what customers will see)',
                Icons.notes,
              ),
            ),
            const SizedBox(height: 16),
            _pickerTile(
              label: 'Choose a date',
              value: dateText,
              icon: Icons.calendar_today_outlined,
              onTap: _pickDate,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _pickerTile(
                    label: 'Start time',
                    value: startText,
                    icon: Icons.schedule,
                    onTap: () => _pickTime(isStart: true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _pickerTile(
                    label: 'End time',
                    value: endText,
                    icon: Icons.schedule,
                    onTap: () => _pickTime(isStart: false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _capacityController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: _inputDecoration('Places', Icons.groups_outlined),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _priceController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration:
                        _inputDecoration('Price (£)', Icons.payments_outlined),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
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
                onPressed: _isSaving ? null : _saveEvent,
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
                        'Save Event',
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
}