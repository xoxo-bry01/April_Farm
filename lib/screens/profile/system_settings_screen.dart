import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app_colours.dart';
import 'about_screen.dart';
import 'account_settings_screen.dart';
import 'help_support_screen.dart';
import 'logout_confirm_screen.dart';
import 'permissions_screen.dart';
import 'privacy_policy_screen.dart';
import 'profile_screen.dart';
import 'terms_of_service_screen.dart';

/// System settings for the customer app.
///
/// This is deliberately separate from Your Profile: the bottom
/// Settings tab opens this screen, while the top avatar on Home
/// opens ProfileScreen. Notification toggles below save to the
/// same tblUser columns Account Settings already uses
/// (PushNotifications / EmailNotifications / SmsReminders), so
/// both screens always read the same real values.
class SystemSettingsScreen extends StatefulWidget {
  const SystemSettingsScreen({super.key});

  @override
  State<SystemSettingsScreen> createState() => _SystemSettingsScreenState();
}

class _SystemSettingsScreenState extends State<SystemSettingsScreen> {
  bool _pushNotifications = true;
  bool _emailNotifications = true;
  bool _smsReminders = false;
  bool _loading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadError = 'Sign in to change notification settings.';
        });
      }
      return;
    }
    try {
      final row = await Supabase.instance.client
          .from('tblUser')
          .select('PushNotifications, EmailNotifications, SmsReminders')
          .eq('UserID', user.id)
          .maybeSingle();
      if (row != null && mounted) {
        setState(() {
          _pushNotifications = (row['PushNotifications'] as bool?) ?? true;
          _emailNotifications =
              (row['EmailNotifications'] as bool?) ?? true;
          _smsReminders = (row['SmsReminders'] as bool?) ?? false;
        });
      }
    } catch (e) {
      debugPrint('Could not load notification preferences: $e');
      if (mounted) {
        setState(() => _loadError =
            'Could not load your saved notification settings.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _savePreference(
      String column, bool value, bool previous) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      await Supabase.instance.client
          .from('tblUser')
          .update({column: value}).eq('UserID', user.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Setting saved.')),
      );
    } catch (e) {
      debugPrint('Could not save $column: $e');
      if (!mounted) return;
      // Put the toggle back so the screen never pretends it saved.
      setState(() {
        if (column == 'PushNotifications') _pushNotifications = previous;
        if (column == 'EmailNotifications') {
          _emailNotifications = previous;
        }
        if (column == 'SmsReminders') _smsReminders = previous;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save that setting: $e')),
      );
    }
  }

  void _setPush(bool value) {
    final previous = _pushNotifications;
    setState(() => _pushNotifications = value);
    _savePreference('PushNotifications', value, previous);
  }

  void _setEmail(bool value) {
    final previous = _emailNotifications;
    setState(() => _emailNotifications = value);
    _savePreference('EmailNotifications', value, previous);
  }

  void _setSms(bool value) {
    final previous = _smsReminders;
    setState(() => _smsReminders = value);
    _savePreference('SmsReminders', value, previous);
  }

  void _open(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          color: AppColors.orangeSoft,
          fontSize: 11,
          letterSpacing: 2.2,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _card(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.softCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }

  Widget _iconBadge(IconData icon, Color tint, Color iconColour) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: iconColour, size: 21),
    );
  }

  Widget _row({
    required IconData icon,
    required Color tint,
    required Color iconColour,
    required String label,
    required String subtitle,
    required Widget screen,
  }) {
    return InkWell(
      onTap: () => _open(screen),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Row(children: [
          _iconBadge(icon, tint, iconColour),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: AppColors.cream,
                        fontSize: 15,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right,
              color: AppColors.textSecondary, size: 20),
        ]),
      ),
    );
  }

  Widget _toggleRow({
    required IconData icon,
    required Color tint,
    required Color iconColour,
    required String label,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      child: Row(children: [
        _iconBadge(icon, tint, iconColour),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(
                      color: AppColors.cream,
                      fontSize: 15,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(subtitle,
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 12)),
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: _loading ? null : onChanged,
          activeThumbColor: AppColors.orangeSoft,
          activeTrackColor: AppColors.peachTint,
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
              children: [
                const Text('THE YARD, YOUR WAY',
                    style: TextStyle(
                        color: AppColors.orangeSoft,
                        fontSize: 11,
                        letterSpacing: 2.2,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text('Settings',
                    style: GoogleFonts.fraunces(
                        color: AppColors.cream,
                        fontSize: 34,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                const Text(
                    'Notifications, account and app preferences. '
                    'Your photo and horses live in your profile.',
                    style: TextStyle(
                        color: AppColors.textSecondary, fontSize: 13)),
                const SizedBox(height: 24),

                // Profile shortcut, clearly separate from settings.
                InkWell(
                  onTap: () => _open(const ProfileScreen()),
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF3A2A1E),
                          Color(0xFF232B25),
                          Color(0xFF1E3328),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                          color: AppColors.orangeSoft
                              .withValues(alpha: 0.25)),
                    ),
                    child: Row(children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: AppColors.warmSunset,
                        ),
                        child: const Icon(Icons.person_outline,
                            color: Color(0xFF2B1A0E), size: 26),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Your profile',
                                style: GoogleFonts.fraunces(
                                    color: AppColors.cream,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600)),
                            const SizedBox(height: 2),
                            const Text(
                                'Photo, name, horses and payment methods',
                                style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12)),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_outward,
                          color: AppColors.orangeSoft, size: 20),
                    ]),
                  ),
                ),
                const SizedBox(height: 28),

                _sectionTitle('Notifications'),
                if (_loadError != null) ...[
                  Text(_loadError!,
                      style: const TextStyle(
                          color: AppColors.statusRed, fontSize: 12)),
                  const SizedBox(height: 10),
                ],
                _card([
                  _toggleRow(
                    icon: Icons.notifications_outlined,
                    tint: AppColors.peachTint,
                    iconColour: AppColors.orangePale,
                    label: 'Push notifications',
                    subtitle: 'Updates about bookings and the yard',
                    value: _pushNotifications,
                    onChanged: _setPush,
                  ),
                  const Divider(height: 1, color: Colors.white10),
                  _toggleRow(
                    icon: Icons.mail_outline,
                    tint: AppColors.greenTint,
                    iconColour: AppColors.greenPale,
                    label: 'Email updates',
                    subtitle: 'Invoices, receipts and booking emails',
                    value: _emailNotifications,
                    onChanged: _setEmail,
                  ),
                  const Divider(height: 1, color: Colors.white10),
                  _toggleRow(
                    icon: Icons.sms_outlined,
                    tint: const Color(0xFF2C2A3A),
                    iconColour: AppColors.violet,
                    label: 'SMS reminders',
                    subtitle: 'Text alerts before scheduled slots',
                    value: _smsReminders,
                    onChanged: _setSms,
                  ),
                ]),
                const SizedBox(height: 8),
                const Text('Changes save to your account straight away.',
                    style: TextStyle(
                        color: AppColors.textSecondary, fontSize: 11)),
                const SizedBox(height: 28),

                _sectionTitle('Account'),
                _card([
                  _row(
                    icon: Icons.manage_accounts_outlined,
                    tint: AppColors.peachTint,
                    iconColour: AppColors.orangePale,
                    label: 'Account settings',
                    subtitle: 'Password and account security',
                    screen: const AccountSettingsScreen(),
                  ),
                  const Divider(height: 1, color: Colors.white10),
                  _row(
                    icon: Icons.lock_outline,
                    tint: AppColors.greenTint,
                    iconColour: AppColors.greenPale,
                    label: 'Permissions',
                    subtitle: 'Notifications, photos and camera access',
                    screen: const PermissionsScreen(),
                  ),
                ]),
                const SizedBox(height: 28),

                _sectionTitle('Support and about'),
                _card([
                  _row(
                    icon: Icons.help_outline,
                    tint: const Color(0xFF22303A),
                    iconColour: AppColors.sky,
                    label: 'Help & Support',
                    subtitle: 'Get help with April Farm',
                    screen: const HelpSupportScreen(),
                  ),
                  const Divider(height: 1, color: Colors.white10),
                  _row(
                    icon: Icons.fence_outlined,
                    tint: AppColors.peachTint,
                    iconColour: AppColors.orangePale,
                    label: 'About',
                    subtitle: 'About April Farm in Headley',
                    screen: const AboutScreen(),
                  ),
                  const Divider(height: 1, color: Colors.white10),
                  _row(
                    icon: Icons.description_outlined,
                    tint: AppColors.greenTint,
                    iconColour: AppColors.greenPale,
                    label: 'Terms',
                    subtitle: 'Terms of service',
                    screen: const TermsOfServiceScreen(),
                  ),
                  const Divider(height: 1, color: Colors.white10),
                  _row(
                    icon: Icons.shield_outlined,
                    tint: const Color(0xFF2C2A3A),
                    iconColour: AppColors.violet,
                    label: 'Privacy',
                    subtitle: 'How your information is handled',
                    screen: const PrivacyPolicyScreen(),
                  ),
                ]),
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _open(const LogoutConfirmScreen()),
                    icon: const Icon(Icons.logout, size: 18),
                    label: const Text('Log Out'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.orangeSoft,
                      backgroundColor: AppColors.peachTint,
                      side: BorderSide(
                          color:
                              AppColors.orangeSoft.withValues(alpha: 0.4)),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18)),
                      padding: const EdgeInsets.symmetric(vertical: 18),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Text('A P R I L   F A R M',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.fraunces(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                        letterSpacing: 2)),
                const SizedBox(height: 6),
                const Text(
                    'A little closer to the life you love. · v1.0 preview',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: AppColors.textSecondary, fontSize: 11)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
