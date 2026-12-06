import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../app_colours.dart';

class AccountSettingsScreen extends StatefulWidget {
  const AccountSettingsScreen({super.key});

  @override
  State<AccountSettingsScreen> createState() => _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends State<AccountSettingsScreen> {
  bool _emailNotifications = true;
  bool _pushNotifications = true;
  bool _smsReminders = false;
  bool _loading = true;
  bool _sendingReset = false;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      setState(() => _loading = false);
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
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _savePreference(String column, bool value) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      await Supabase.instance.client
          .from('tblUser')
          .update({column: value})
          .eq('UserID', user.id);
    } catch (e) {
      debugPrint('Could not save $column: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save that setting: $e')),
      );
    }
  }

  void _setPush(bool value) {
    setState(() => _pushNotifications = value);
    _savePreference('PushNotifications', value);
  }

  void _setEmail(bool value) {
    setState(() => _emailNotifications = value);
    _savePreference('EmailNotifications', value);
  }

  void _setSms(bool value) {
    setState(() => _smsReminders = value);
    _savePreference('SmsReminders', value);
  }

  Future<void> _changePassword() async {
    final user = Supabase.instance.client.auth.currentUser;
    final email = user?.email;
    if (email == null || email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No email on this account.')),
      );
      return;
    }
    setState(() => _sendingReset = true);
    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Password reset link sent to $email.')),
      );
    } catch (e) {
      debugPrint('Password reset failed: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not send reset link: $e')),
      );
    } finally {
      if (mounted) setState(() => _sendingReset = false);
    }
  }

  void _twoFactorInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardSurface,
        title: const Text('Two-Factor Authentication',
            style: TextStyle(color: AppColors.textPrimary)),
        content: const Text(
          'Two-factor authentication is not set up in this app yet. '
          'It needs an authenticator app and extra sign-in steps, '
          'so it is planned for a later update.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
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
          'Account Settings',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(
                    color: AppColors.primaryOrange),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Security',
                      style: TextStyle(
                        color: AppColors.primaryOrange,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.cardSurface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(
                              Icons.lock_outline,
                              color: AppColors.textPrimary,
                            ),
                            title: const Text(
                              'Change Password',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: const Text(
                              'We will email you a reset link',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            trailing: _sendingReset
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.primaryOrange,
                                    ),
                                  )
                                : const Icon(
                                    Icons.chevron_right,
                                    color: AppColors.textSecondary,
                                  ),
                            onTap: _sendingReset ? null : _changePassword,
                          ),
                          const Divider(color: Colors.white10, height: 1),
                          ListTile(
                            leading: const Icon(
                              Icons.security,
                              color: AppColors.textPrimary,
                            ),
                            title: const Text(
                              'Two-Factor Authentication',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: const Text(
                              'Not set up yet',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            trailing: const Icon(
                              Icons.chevron_right,
                              color: AppColors.textSecondary,
                            ),
                            onTap: _twoFactorInfo,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Notifications',
                      style: TextStyle(
                        color: AppColors.primaryOrange,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.cardSurface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          SwitchListTile(
                            activeThumbColor: AppColors.primaryOrange,
                            title: const Text(
                              'Push Notifications',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: const Text(
                              'Receive updates about arena bookings',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            value: _pushNotifications,
                            onChanged: _setPush,
                          ),
                          const Divider(color: Colors.white10, height: 1),
                          SwitchListTile(
                            activeThumbColor: AppColors.primaryOrange,
                            title: const Text(
                              'Email Updates',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: const Text(
                              'Receive invoices and receipts',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            value: _emailNotifications,
                            onChanged: _setEmail,
                          ),
                          const Divider(color: Colors.white10, height: 1),
                          SwitchListTile(
                            activeThumbColor: AppColors.primaryOrange,
                            title: const Text(
                              'SMS Reminders',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            subtitle: const Text(
                              'Text alerts 1 hour before scheduled slots',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            value: _smsReminders,
                            onChanged: _setSms,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}