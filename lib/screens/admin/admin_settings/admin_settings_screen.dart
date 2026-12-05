import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../app_colours.dart';
import '../../profile/logout_confirm_screen.dart';
import 'app_settings_screen.dart';
import 'business_profile_screen.dart';
import 'staff_management_screen.dart';

/// Admin Settings, now reachable from the Settings tab at the bottom.
/// The top card is the admin's own profile — real name and email
/// from tblUser, the same way the customer Profile screen works.
/// Below it are Business Profile, Staff Management and App Settings,
/// then Log Out.
class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  late Future<Map<String, String>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadAdminProfile();
  }

  Future<Map<String, String>> _loadAdminProfile() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) return {'name': 'Admin', 'email': ''};
    try {
      final row = await client
          .from('tblUser')
          .select('FirstName, Surname, EmailAddress')
          .eq('UserID', user.id)
          .maybeSingle();
      if (row == null) {
        return {
          'name': (user.email ?? 'Admin').split('@').first,
          'email': user.email ?? '',
        };
      }
      final map = Map<String, dynamic>.from(row as Map);
      final name =
          '${map['FirstName'] ?? ''} ${map['Surname'] ?? ''}'.trim();
      return {
        'name': name.isEmpty ? 'Admin' : name,
        'email': (map['EmailAddress'] ?? user.email ?? '').toString(),
      };
    } catch (e) {
      debugPrint('Could not load admin profile: $e');
      return {'name': 'Admin', 'email': user.email ?? ''};
    }
  }

  String _initials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'A';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'Admin Settings',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          FutureBuilder<Map<String, String>>(
            future: _future,
            builder: (context, snapshot) {
              final profile = snapshot.data ??
                  {'name': 'Admin', 'email': ''};
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor:
                          AppColors.primaryOrange.withValues(alpha: 0.2),
                      child: Text(
                        _initials(profile['name'] ?? 'Admin'),
                        style: const TextStyle(
                          color: AppColors.primaryOrange,
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile['name'] ?? 'Admin',
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            profile['email'] ?? '',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Administrator',
                            style: TextStyle(
                              color: AppColors.primaryOrange,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          _buildSettingsTile(
            context,
            title: 'Business Profile',
            subtitle: 'Manage livery name, contact details & operating hours',
            icon: Icons.storefront_outlined,
            screen: const BusinessProfileScreen(),
          ),
          const SizedBox(height: 12),
          _buildSettingsTile(
            context,
            title: 'Staff Management',
            subtitle: 'Add staff members, roles, and permissions',
            icon: Icons.people_outline,
            screen: const StaffManagementScreen(),
          ),
          const SizedBox(height: 12),
          _buildSettingsTile(
            context,
            title: 'App Settings',
            subtitle: 'Configure booking rules, notifications & preferences',
            icon: Icons.tune,
            screen: const AppSettingsScreen(),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.logout, color: Colors.redAccent),
              label: const Text(
                'Log Out',
                style: TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.redAccent),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const LogoutConfirmScreen(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Widget screen,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.primaryOrange.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.primaryOrange, size: 22),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
        trailing: const Icon(
          Icons.chevron_right,
          color: AppColors.textSecondary,
        ),
        onTap: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
        },
      ),
    );
  }
}
