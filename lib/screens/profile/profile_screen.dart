import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app_colours.dart';
import '../notifications/notifications_screen.dart';
import 'about_screen.dart';
import 'account_settings_screen.dart';
import 'edit_profile_screen.dart';
import 'help_support_screen.dart';
import 'logout_confirm_screen.dart';
import 'my_horses_screen.dart';
import 'payment_methods_screen.dart';
import 'permissions_screen.dart';
import 'privacy_policy_screen.dart';
import 'terms_of_service_screen.dart';

/// Your profile, matching Bryanna's design: serif name, gradient
/// initials or uploaded photo, APRIL FARM RIDER pill, settings rows.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _name = '';
  String _email = '';
  String? _photoBase64;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      _email = user?.email ?? '';
      if (user != null) {
        final row = await Supabase.instance.client
            .from('tblUser')
            .select('FirstName, Surname, Username, EmailAddress, ProfileImage')
            .eq('UserID', user.id)
            .maybeSingle();
        if (row != null) {
          final first = (row['FirstName'] ?? '').toString().trim();
          final surname = (row['Surname'] ?? '').toString().trim();
          _name = [first, surname].where((s) => s.isNotEmpty).join(' ');
          if (_name.isEmpty) _name = (row['Username'] ?? '').toString();
          final rowEmail = (row['EmailAddress'] ?? '').toString();
          if (rowEmail.isNotEmpty) _email = rowEmail;
          final photo = (row['ProfileImage'] ?? '').toString();
          if (photo.isNotEmpty) _photoBase64 = photo;
        }
      }
    } catch (e) {
      debugPrint('Could not load profile: $e');
    }
    if (_name.isEmpty && _email.contains('@')) {
      _name = _email.split('@').first;
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  String get _initials {
    final parts = _name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'AF';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Future<void> _pickPhoto() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 70,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final encoded = base64Encode(bytes);
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;
      await Supabase.instance.client
          .from('tblUser')
          .update({'ProfileImage': encoded}).eq('UserID', user.id);
      if (!mounted) return;
      setState(() => _photoBase64 = encoded);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile photo updated.')),
      );
    } catch (e) {
      debugPrint('Could not upload profile photo: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save photo: $e')),
      );
    }
  }

  Widget _row(IconData icon, String label, Widget screen) {
    return InkWell(
      onTap: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => screen)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        child: Row(children: [
          Icon(icon, color: AppColors.orangeSoft, size: 22),
          const SizedBox(width: 16),
          Expanded(
              child: Text(label,
                  style: const TextStyle(
                      color: AppColors.cream, fontSize: 15))),
          const Icon(Icons.chevron_right,
              color: AppColors.textSecondary, size: 20),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: _loading
            ? const Center(
                child:
                    CircularProgressIndicator(color: AppColors.orangeSoft))
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
                children: [
                  const Text('MAKE YOURSELF AT HOME',
                      style: TextStyle(
                          color: AppColors.orangeSoft,
                          fontSize: 11,
                          letterSpacing: 2.2,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text('Your profile',
                      style: GoogleFonts.fraunces(
                          color: AppColors.cream,
                          fontSize: 34,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  const Text('All the little things that make it yours.',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 13)),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 32),
                    decoration: BoxDecoration(
                      color: AppColors.cardSurface,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.06)),
                    ),
                    child: Column(children: [
                      GestureDetector(
                        onTap: _pickPhoto,
                        child: Stack(children: [
                          Container(
                            width: 120,
                            height: 120,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: AppColors.warmSunset,
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: _photoBase64 != null
                                ? Image.memory(base64Decode(_photoBase64!),
                                    fit: BoxFit.cover)
                                : Center(
                                    child: Text(_initials,
                                        style: GoogleFonts.fraunces(
                                            color: const Color(0xFF2B1A0E),
                                            fontSize: 40,
                                            fontWeight: FontWeight.w600)),
                                  ),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(
                                  color: AppColors.orangeSoft,
                                  shape: BoxShape.circle),
                              child: const Icon(Icons.camera_alt_outlined,
                                  size: 16, color: Color(0xFF2B1A0E)),
                            ),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 8),
                      const Text('Tap photo to change it',
                          style: TextStyle(
                              color: AppColors.textSecondary, fontSize: 11)),
                      const SizedBox(height: 16),
                      Text(_name,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.fraunces(
                              color: AppColors.cream,
                              fontSize: 30,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      const Text('A little happier at the yard.',
                          style: TextStyle(
                              color: AppColors.textSecondary, fontSize: 13)),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                            color: AppColors.peachTint,
                            borderRadius: BorderRadius.circular(999)),
                        child: const Text('APRIL FARM RIDER',
                            style: TextStyle(
                                color: AppColors.amber,
                                fontSize: 10,
                                letterSpacing: 1.4,
                                fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(height: 18),
                      OutlinedButton.icon(
                        onPressed: () async {
                          await Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const EditProfileScreen()));
                          _load();
                        },
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('Edit profile'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.cream,
                          side: BorderSide(
                              color: AppColors.orangeSoft
                                  .withValues(alpha: 0.6)),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999)),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.cardSurface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.06)),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(children: [
                      _row(Icons.fence_outlined, 'My Horses',
                          const MyHorsesScreen()),
                      const Divider(height: 1, color: Colors.white10),
                      _row(Icons.credit_card_outlined, 'Payment Methods',
                          const PaymentMethodsScreen()),
                      const Divider(height: 1, color: Colors.white10),
                      _row(Icons.notifications_outlined, 'Notifications',
                          const NotificationsScreen()),
                      const Divider(height: 1, color: Colors.white10),
                      _row(Icons.settings_outlined, 'Account Settings',
                          const AccountSettingsScreen()),
                      const Divider(height: 1, color: Colors.white10),
                      _row(Icons.lock_outline, 'Permissions',
                          const PermissionsScreen()),
                      const Divider(height: 1, color: Colors.white10),
                      _row(Icons.help_outline, 'Help & Support',
                          const HelpSupportScreen()),
                      const Divider(height: 1, color: Colors.white10),
                      _row(Icons.info_outline, 'About', const AboutScreen()),
                      const Divider(height: 1, color: Colors.white10),
                      _row(Icons.description_outlined, 'Terms',
                          const TermsOfServiceScreen()),
                      const Divider(height: 1, color: Colors.white10),
                      _row(Icons.shield_outlined, 'Privacy',
                          const PrivacyPolicyScreen()),
                    ]),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const LogoutConfirmScreen())),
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
    );
  }
}
