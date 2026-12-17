import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../app_colours.dart';
import '../../../widgets/yard_header.dart';
import 'customer_detail_screen.dart';

/// Customer Directory: real accounts from tblUser.
/// Admins are hidden. Search filters by name, email or username.
class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  List<Map<String, dynamic>> _customers = [];
  String _search = '';
  bool _isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadCustomers();
  }

  Future<void> _loadCustomers() async {
    try {
      final rows = await Supabase.instance.client
          .from('tblUser')
          .select('UserID, FirstName, Surname, EmailAddress, Username, UserTypeID')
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

  String _nameOf(Map<String, dynamic> customer) {
    final name =
        '${customer['FirstName'] ?? ''} ${customer['Surname'] ?? ''}'.trim();
    if (name.isNotEmpty) return name;
    final username = (customer['Username'] ?? '').toString();
    if (username.isNotEmpty) return username;
    return (customer['EmailAddress'] ?? 'Customer').toString();
  }

  List<Map<String, dynamic>> get _visible {
    if (_search.isEmpty) return _customers;
    final query = _search.toLowerCase();
    return _customers.where((customer) {
      final haystack =
          '${_nameOf(customer)} ${customer['EmailAddress'] ?? ''} ${customer['Username'] ?? ''}'
              .toLowerCase();
      return haystack.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: YardHeader(eyebrow: 'THE PEOPLE WHO MAKE THE YARD', title: 'Customers', subtitle: 'Familiar faces & a few new friends.'),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: TextField(
              onChanged: (value) => setState(() => _search = value.trim()),
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Search customers...',
                hintStyle: TextStyle(
                  color: AppColors.textSecondary.withValues(alpha: 0.5),
                ),
                prefixIcon: const Icon(
                  Icons.search,
                  color: AppColors.textSecondary,
                ),
                filled: true,
                fillColor: AppColors.cardSurface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.orangeSoft,
                    ),
                  )
                : _visible.isEmpty
                    ? Center(
                        child: Text(
                          _loadError == null
                              ? 'No customers found.'
                              : 'Could not load customers.',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                        itemCount: _visible.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final customer = _visible[index];
                          return _buildCustomerCard(context, customer);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerCard(
    BuildContext context,
    Map<String, dynamic> customer,
  ) {
    final name = _nameOf(customer);
    final email = (customer['EmailAddress'] ?? '').toString();
    final username = (customer['Username'] ?? '').toString();
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CustomerDetailScreen(
              userId: customer['UserID'].toString(),
              name: name,
              email: email,
              username: username,
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: AppColors.orangeSoft,
              child: Text(
                name.split(' ').where((w) => w.isNotEmpty).take(2).map((w) => w[0].toUpperCase()).join(),
                style: const TextStyle(
                  color: Color(0xFF2B1A0E),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    email,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  if (username.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      '@$username',
                      style: const TextStyle(
                        color: AppColors.orangeSoft,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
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