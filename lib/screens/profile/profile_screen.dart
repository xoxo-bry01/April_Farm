import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../app_colours.dart';
import 'about_screen.dart';
import 'account_settings_screen.dart';
import 'edit_profile_screen.dart';
import 'help_support_screen.dart';
import 'logout_confirm_screen.dart';
import 'my_horses_screen.dart';
import 'payment_methods_screen.dart';
import 'permissions_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isLoading = true;
  String _firstName = '';
  String _surname = '';
  String _username = '';
  String _email = '';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = Supabase.instance.client.auth.currentUser;
    // Fall back to the signed-in email so the screen is never blank,
    // even if there is no tblUser row for this account yet.
    var email = user?.email ?? '';
    var firstName = '';
    var surname = '';
    var username = '';

    if (user != null) {
      try {
        final row = await Supabase.instance.client
            .from('tblUser')
            .select('FirstName, Surname, Username, EmailAddress')
            .eq('UserID', user.id)
            .maybeSingle();
        if (row != null) {
          firstName = (row['FirstName'] ?? '').toString();
          surname = (row['Surname'] ?? '').toString();
          username = (row['Username'] ?? '').toString();
          final rowEmail = (row['EmailAddress'] ?? '').toString();
          if (rowEmail.isNotEmpty) email = rowEmail;
        }
      } catch (e) {
        debugPrint('Could not load profile from tblUser: $e');
      }
    }

    if (!mounted) return;
    setState(() {
      _firstName = firstName;
      _surname = surname;
      _username = username;
      _email = email;
      _isLoading = false;
    });
  }

  String get _displayName {
    final name = '$_firstName $_surname'.trim();
    if (name.isNotEmpty) return name;
    // No name in tblUser yet: use the part of the email before @.
    if (_email.contains('@')) return _email.split('@').first;
    if (_email.isNotEmpty) return _email;
    return 'April Farm Rider';
  }

  String get _initials {
    final first = _firstName.isNotEmpty
        ? _firstName[0]
        : (_displayName.isNotEmpty ? _displayName[0] : 'A');
    final last = _surname.isNotEmpty
        ? _surname[0]
        : '';
    return (first + last).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'Profile',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              // User Card — now shows the real signed-in person.
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: _isLoading
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: CircularProgressIndicator(
                            color: AppColors.primaryOrange,
                          ),
                        ),
                      )
                    : Row(
                        children: [
                          CircleAvatar(
                            radius: 32,
                            backgroundColor: AppColors.primaryOrange,
                            child: Text(
                              _initials,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _displayName,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (_username.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    '@$_username',
                                    style: const TextStyle(
                                      color: AppColors.primaryOrange,
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 4),
                                Text(
                                  _email,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.edit_outlined,
                              color: AppColors.primaryOrange,
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const EditProfileScreen(),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 20),

              // Menu Options mapped to your exact files
              _buildOption(
                context,
                icon: Icons.pets_outlined,
                title: 'My Horses',
                subtitle: 'Manage registered horses',
                targetScreen: const MyHorsesScreen(),
              ),
              _buildOption(
                context,
                icon: Icons.credit_card_outlined,
                title: 'Payment Methods',
                subtitle: 'Saved cards & payment details',
                targetScreen: const PaymentMethodsScreen(),
              ),
              _buildOption(
                context,
                icon: Icons.settings_outlined,
                title: 'Account Settings',
                subtitle: 'Preferences & credentials',
                targetScreen: const AccountSettingsScreen(),
              ),
              _buildOption(
                context,
                icon: Icons.shield_outlined,
                title: 'Permissions',
                subtitle: 'Notifications, photos & camera',
                targetScreen: const PermissionsScreen(),
              ),
              _buildOption(
                context,
                icon: Icons.help_outline,
                title: 'Help & Support',
                subtitle: 'FAQs & contact admin',
                targetScreen: const HelpSupportScreen(),
              ),
              _buildOption(
                context,
                icon: Icons.info_outline,
                title: 'About App',
                subtitle: 'Terms, conditions & version',
                targetScreen: const AboutScreen(),
              ),
              const SizedBox(height: 16),

              // Logout Button linking to logout_confirm_screen
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.redAccent),
                    padding: const EdgeInsets.symmetric(vertical: 16),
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
                  icon: const Icon(Icons.logout, color: Colors.redAccent),
                  label: const Text(
                    'Log Out',
                    style: TextStyle(
                      color: Colors.redAccent,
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

  Widget _buildOption(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget targetScreen,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => targetScreen),
          );
        },
        leading: Icon(icon, color: AppColors.primaryOrange),
        title: Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 15,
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
      ),
    );
  }
}