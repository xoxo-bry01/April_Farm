import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../app_colours.dart';
import '../../../services/activity_log.dart';

/// Add a real livery to tblLivery (UserID, StartDate, EndDate).
/// The owner is picked from real accounts in tblUser.
class AddLiveryScreen extends StatefulWidget {
  const AddLiveryScreen({super.key});

  @override
  State<AddLiveryScreen> createState() => _AddLiveryScreenState();
}

class _AddLiveryScreenState extends State<AddLiveryScreen> {
  List<Map<String, dynamic>> _customers = [];
  String? _selectedUserId;
  DateTime? _startDate;
  DateTime? _endDate;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadCustomers();
  }

  Future<void> _loadCustomers() async {
    try {
      // Everyone except admins can own a livery. Filtering to the
      // exact Customer type hid real accounts whose type was not
      // saved, so we exclude the Admin type instead.
      // Admin UserTypeID: 2d8f2149-ebc6-4f37-8779-fa989d3b71f9
      final rows = await Supabase.instance.client
          .from('tblUser')
          .select('UserID, FirstName, Surname, EmailAddress, UserTypeID')
          .neq('UserTypeID', '2d8f2149-ebc6-4f37-8779-fa989d3b71f9')
          .order('FirstName', ascending: true);
      if (!mounted) return;
      setState(() {
        _customers = (rows as List)
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Could not load customers: $e');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = e.toString();
      });
    }
  }

  String _customerLabel(Map<String, dynamic> customer) {
    final name =
        '${customer['FirstName'] ?? ''} ${customer['Surname'] ?? ''}'.trim();
    final email = (customer['EmailAddress'] ?? '').toString();
    return name.isEmpty ? email : '$name ($email)';
  }

  Future<void> _pickDate(bool isStart) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: (isStart ? _startDate : _endDate) ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
      } else {
        _endDate = picked;
      }
    });
  }

  String _dateText(DateTime? date) {
    if (date == null) return 'Choose a date';
    return '${date.day}/${date.month}/${date.year}';
  }

  String _dateForDb(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  Future<void> _saveLivery() async {
    if (_selectedUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please choose a customer.')),
      );
      return;
    }
    if (_startDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please choose a start date.')),
      );
      return;
    }
    if (_endDate != null && _endDate!.isBefore(_startDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('End date cannot be before the start date.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await Supabase.instance.client.from('tblLivery').insert({
        'UserID': _selectedUserId,
        'StartDate': _dateForDb(_startDate!),
        'EndDate': _endDate == null ? null : _dateForDb(_endDate!),
      });
      await logActivity('livery_added', 'Added a livery');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Livery added.')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      debugPrint('Failed to add livery: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not add this livery. Please try again.')),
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
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Add Livery',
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
                      'Customer',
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
                      child: _customers.isEmpty
                          ? Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 16),
                              child: Text(
                                _loadError == null
                                    ? 'No customers yet.'
                                    : 'Could not load customers. Check the debug console.',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            )
                          : DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedUserId,
                                hint: const Text(
                                  'Choose a customer',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                dropdownColor: AppColors.cardSurface,
                                isExpanded: true,
                                style: const TextStyle(
                                    color: AppColors.textPrimary),
                                items: _customers.map((customer) {
                                  return DropdownMenuItem(
                                    value: customer['UserID'].toString(),
                                    child: Text(_customerLabel(customer)),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(
                                        () => _selectedUserId = val);
                                  }
                                },
                              ),
                            ),
                    ),
                    const SizedBox(height: 20),
                    _buildDateField(
                        'Start Date', _startDate, () => _pickDate(true)),
                    const SizedBox(height: 16),
                    _buildDateField(
                        'End Date (leave blank if ongoing)', _endDate,
                        () => _pickDate(false)),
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
                        onPressed: _isSaving ? null : _saveLivery,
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
                                'Add Livery',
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

  Widget _buildDateField(String label, DateTime? date, VoidCallback onTap) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              color: AppColors.cardSurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _dateText(date),
              style: const TextStyle(color: AppColors.textPrimary),
            ),
          ),
        ),
      ],
    );
  }
}