import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../app_colours.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  // Email is shown, not edited here: changing it needs a verification
  // email from Supabase Auth, so it stays read-only on this screen.
  String _email = '';
  DateTime? _dateOfBirth;

  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  String _formatDob(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _loadProfile() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      _email = user.email ?? '';
      try {
        final row = await Supabase.instance.client
            .from('tblUser')
            .select('FirstName, Surname, Username, Telephone, DateOfBirth, EmailAddress')
            .eq('UserID', user.id)
            .maybeSingle();
        if (row != null) {
          _firstNameController.text = (row['FirstName'] ?? '').toString();
          _lastNameController.text = (row['Surname'] ?? '').toString();
          _usernameController.text = (row['Username'] ?? '').toString();
          _phoneController.text = (row['Telephone'] ?? '').toString();
          final rowEmail = (row['EmailAddress'] ?? '').toString();
          if (rowEmail.isNotEmpty) _email = rowEmail;
          final dobRaw = row['DateOfBirth'];
          if (dobRaw != null) {
            _dateOfBirth = DateTime.tryParse(dobRaw.toString());
          }
        }
      } catch (e) {
        debugPrint('Could not load profile for editing: $e');
      }
    }
    if (!mounted) return;
    setState(() => _isLoading = false);
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth ?? DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked != null) {
      setState(() => _dateOfBirth = picked);
    }
  }

  bool _usernameLooksOk(String username) {
    // Letters, numbers, dots and underscores only, 3-20 characters.
    final ok = RegExp(r'^[a-z0-9._]{3,20}$').hasMatch(username);
    return ok;
  }

  Future<void> _saveChanges() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You need to be signed in to save.')),
      );
      return;
    }

    final firstName = _firstNameController.text.trim();
    final surname = _lastNameController.text.trim();
    final username = _usernameController.text.trim().toLowerCase();
    if (firstName.isEmpty || surname.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your first and last name.')),
      );
      return;
    }
    if (username.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please choose a username.')),
      );
      return;
    }
    if (!_usernameLooksOk(username)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Username must be 3-20 characters: '
                'lowercase letters, numbers, dots and underscores only.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      // Usernames must be unique: check nobody else already has this one.
      final clash = await Supabase.instance.client
          .from('tblUser')
          .select('UserID')
          .eq('Username', username)
          .neq('UserID', user.id)
          .maybeSingle();
      if (clash != null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('That username is already taken. Try another one.')),
        );
        setState(() => _isSaving = false);
        return;
      }

      await Supabase.instance.client.from('tblUser').update({
        'FirstName': firstName,
        'Surname': surname,
        'Username': username,
        'Telephone': _phoneController.text.trim(),
        'DateOfBirth': _dateOfBirth == null
            ? null
            : _dateOfBirth!.toIso8601String().split('T').first,
      }).eq('UserID', user.id);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved.')),
      );
      Navigator.pop(context);
    } catch (e) {
      debugPrint('Failed to save profile: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not save your profile. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _label(String text) => Text(
        text,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.bold,
        ),
      );

  InputDecoration _fieldDecoration({String? hint}) => InputDecoration(
        filled: true,
        fillColor: AppColors.cardSurface,
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.textSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      );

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
          'Edit Profile',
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
                    _label('First Name'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _firstNameController,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: _fieldDecoration(),
                    ),
                    const SizedBox(height: 20),
                    _label('Last Name'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _lastNameController,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: _fieldDecoration(),
                    ),
                    const SizedBox(height: 20),

                    _label('Username'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _usernameController,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: _fieldDecoration(
                          hint: 'e.g. bryanna.rides'),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Required — your unique handle, shown as @username. '
                      'Lowercase letters, numbers, dots and underscores.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 20),

                    _label('Date of Birth'),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: _pickDob,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 16),
                        decoration: BoxDecoration(
                          color: AppColors.cardSurface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _dateOfBirth == null
                                    ? 'Tap to choose your birthday'
                                    : _formatDob(_dateOfBirth!),
                                style: TextStyle(
                                  color: _dateOfBirth == null
                                      ? AppColors.textSecondary
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.calendar_today_outlined,
                              color: AppColors.textSecondary,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    _label('Phone Number'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: _fieldDecoration(),
                    ),
                    const SizedBox(height: 20),

                    _label('Email Address'),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 16),
                      decoration: BoxDecoration(
                        color: AppColors.cardSurface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _email.isEmpty ? 'No email on file' : _email,
                        style: const TextStyle(
                            color: AppColors.textSecondary),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Email can\'t be changed here — it is your sign-in address.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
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
                        onPressed: _isSaving ? null : _saveChanges,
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
                                'Save Changes',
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
      ),
    );
  }
}