import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../app_colours.dart';
import '../../../widgets/yard_header.dart';

/// Staff: real admin and coach accounts from tblUser.
/// Sharon works alone for now, so this may only show her.
/// It is ready for the day she takes staff on.
class StaffManagementScreen extends StatefulWidget {
  const StaffManagementScreen({super.key});

  @override
  State<StaffManagementScreen> createState() => _StaffManagementScreenState();
}

class _StaffManagementScreenState extends State<StaffManagementScreen> {
  late Future<List<Map<String, dynamic>>> _future;
  String _search = '';

  static const _adminType = '2d8f2149-ebc6-4f37-8779-fa989d3b71f9';
  static const _coachType = 'f037a6c9-febf-4a17-8d97-b2a6fd4ab646';

  @override
  void initState() {
    super.initState();
    _future = _loadStaff();
  }

  Future<List<Map<String, dynamic>>> _loadStaff() async {
    try {
      final rows = await Supabase.instance.client
          .from('tblUser')
          .select('FirstName, Surname, EmailAddress, UserTypeID')
          .inFilter('UserTypeID', [_adminType, _coachType])
          .order('FirstName', ascending: true);
      return (rows as List)
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList();
    } catch (e) {
      debugPrint('Could not load staff: $e');
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.orangeSoft,
              ),
            );
          }
          final staff = snapshot.data ?? [];
          final visible = staff.where((p) => '${p['FirstName'] ?? ''} ${p['Surname'] ?? ''} ${p['EmailAddress'] ?? ''}'.toLowerCase().contains(_search.toLowerCase())).toList();
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const YardHeader(eyebrow: 'GOOD PEOPLE. A GREAT YARD.', title: 'Our team', subtitle: 'A small team, with a whole lot of heart.'),
              const SizedBox(height: 20),
              YardSearch(hint: 'Search staff...', onChanged: (v) => setState(() => _search = v.trim())),
              const SizedBox(height: 20),
              if (visible.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Text(
                    'No staff accounts yet.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              else
                for (final person in visible) ...[
                  _buildStaffCard(person),
                  const SizedBox(height: 12),
                ],
              const SizedBox(height: 36),
              const Icon(Icons.people_outline, color: AppColors.orangeSoft, size: 44),
              const SizedBox(height: 14),
              const Text('Room for the right people.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.cream, fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              const Text('Sharon currently runs the yard solo.\nFuture team members will feel at home here.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.5)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStaffCard(Map<String, dynamic> person) {
    final name =
        '${person['FirstName'] ?? ''} ${person['Surname'] ?? ''}'.trim();
    final role =
        person['UserTypeID']?.toString() == _adminType ? 'Admin' : 'Coach';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.orangeSoft,
            child: Text(
              name.isEmpty ? '?' : name[0].toUpperCase(),
              style: const TextStyle(
                color: const Color(0xFF2B1A0E),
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
                  name.isEmpty ? 'Staff member' : name,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  (person['EmailAddress'] ?? '').toString(),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.statusGreen.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              role,
              style: const TextStyle(
                color: AppColors.statusGreen,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
