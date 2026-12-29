import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app_colours.dart';
import 'email_verification_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _firstNameController = TextEditingController();

  final TextEditingController _lastNameController = TextEditingController();

  final TextEditingController _phoneController = TextEditingController();

  final TextEditingController _dobController = TextEditingController();

  final TextEditingController _emailController = TextEditingController();

  final TextEditingController _passwordController = TextEditingController();

  bool _isPasswordObscured = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _dobController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Minimum account age guard. April Farm's real age policy for
  // bookings/livery is Sharon's decision (16/18 may be required);
  // 13 is only a floor so a child account cannot be created by
  // accident. Confirm the real policy with Sharon.
  static const int _minimumAge = 13;
  static const int _maximumAge = 120;

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  /// Returns the number in +44 form, or null when it is not a valid
  /// UK mobile. Accepts 07xxxxxxxxx (11 digits) or +44 7xxxxxxxxx,
  /// spaces/dashes/brackets allowed. Rejects just "+44" and short
  /// or landline numbers.
  String? _normalisedUkMobile(String raw) {
    final compact = raw.replaceAll(RegExp(r'[\s\-()]'), '');
    final match =
        RegExp(r'^(?:\+44|0044|0)(7\d{9})$').firstMatch(compact);
    if (match == null) return null;
    return '+44${match.group(1)}';
  }

  bool _isValidEmail(String email) {
    return RegExp(
      r"^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+@[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?(?:\.[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?)+$",
    ).hasMatch(email);
  }

  /// Error message for the date of birth, or null when acceptable.
  String? _dobError(DateTime? dob) {
    if (dob == null) return 'Please choose your date of birth.';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (dob.isAfter(today)) {
      return 'Date of birth cannot be in the future.';
    }
    var age = today.year - dob.year;
    if (today.month < dob.month ||
        (today.month == dob.month && today.day < dob.day)) {
      age--;
    }
    if (age > _maximumAge) {
      return 'Please check your date of birth.';
    }
    if (age < _minimumAge) {
      return 'You must be at least $_minimumAge to create an account. '
          'Please ask a parent or guardian to contact April Farm.';
    }
    return null;
  }

  Future<void> _selectDateOfBirth(BuildContext context) async {
    final now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 25),
      firstDate: DateTime(now.year - _maximumAge),
      // Picker cannot select an under-age or future date; the
      // submit-time check below still guards typed/old values.
      lastDate: DateTime(now.year - _minimumAge, now.month, now.day),
      builder: (context, child) {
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
      },
    );

    if (picked != null) {
      final String month = picked.month.toString().padLeft(2, '0');
      final String day = picked.day.toString().padLeft(2, '0');

      setState(() {
        // Formatted as YYYY-MM-DD for Supabase / Postgres compliance
        _dobController.text = '${picked.year}-$month-$day';
      });
    }
  }

  Future<void> _handleRegister() async {
    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;
    final dob = DateTime.tryParse(_dobController.text.trim());

    if (firstName.isEmpty ||
        lastName.isEmpty ||
        _phoneController.text.trim().isEmpty ||
        _dobController.text.trim().isEmpty ||
        email.isEmpty ||
        password.isEmpty) {
      _showError('Please fill in all fields.');
      return;
    }
    if (firstName.length < 2 || lastName.length < 2) {
      _showError('Please enter your full first and last name.');
      return;
    }
    final phone = _normalisedUkMobile(_phoneController.text);
    if (phone == null) {
      _showError(
        'Enter a valid UK mobile number, like 07123 456789 '
        'or +44 7123 456789.',
      );
      return;
    }
    final dobError = _dobError(dob);
    if (dobError != null) {
      _showError(dobError);
      return;
    }
    if (!_isValidEmail(email)) {
      _showError('Enter a valid email address.');
      return;
    }
    if (password.length < 8 ||
        !RegExp(r'[A-Za-z]').hasMatch(password) ||
        !RegExp(r'\d').hasMatch(password)) {
      _showError(
        'Password must be at least 8 characters and include '
        'a letter and a number.',
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // With Confirm email ON in Supabase this returns a user but
      // NO session: the account cannot sign in until the email
      // link is clicked. Profile/role rows are never created by
      // this screen, and AuthGate blocks unverified users anyway.
      final response = await Supabase.instance.client.auth.signUp(
        email: email,
        password: password,
        data: {
          'first_name': firstName,
          'surname': lastName,
          'telephone': phone,
          'date_of_birth': _dobController.text.trim(),
        },
      );

      if (!mounted) return;

      final user = response.user;
      if (user == null) {
        _showError('Could not create your account. Please try again.');
        return;
      }
      // Supabase returns an obfuscated user with no identities
      // when the email is already registered (Confirm email ON).
      if ((user.identities ?? const []).isEmpty) {
        // Already registered (maybe just unverified). Never
        // dead-end: send them to Verify with the email filled
        // in, where Resend works, or they can go back to login.
        _showError(
          'An account with this email may already exist. '
          'If you have not verified yet, resend the '
          'verification email on the next screen.',
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) =>
                EmailVerificationScreen(email: email),
          ),
        );
        return;
      }
      // Defence in depth: if Confirm email is ever switched off
      // again, signUp would hand back a live session. Never let
      // registration land signed-in; the verify screen is next.
      if (response.session != null) {
        await Supabase.instance.client.auth.signOut();
        if (!mounted) return;
      }
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => EmailVerificationScreen(email: email),
        ),
      );
    } on AuthException catch (error) {
      if (!mounted) return;
      final message = error.message.toLowerCase();
      final alreadyExists =
          error.code == 'user_already_exists' ||
              message.contains('already registered') ||
              message.contains('already exists');
      final rateLimited = (error.code ?? '').contains('rate_limit') ||
          message.contains('rate limit') ||
          message.contains('too many');
      if (alreadyExists) {
        _showError(
          'An account with this email may already exist. '
          'If you have not verified yet, resend the '
          'verification email on the next screen.',
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) =>
                EmailVerificationScreen(email: email),
          ),
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            rateLimited
                ? 'Too many emails just now. Wait a minute, '
                    'then try again.'
                : error.message,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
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
          icon: const Icon(
            Icons.arrow_back,
            color: AppColors.orangeSoft,
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Create Account',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 6),

              const Text(
                'Join April Farm to book arenas and manage your schedule',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                ),
              ),

              const SizedBox(height: 28),

              // First Name & Last Name
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _firstNameController,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                      ),
                      decoration: _buildInputDecoration(
                        label: 'First Name',
                        icon: Icons.person_outline,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _lastNameController,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                      ),
                      decoration: _buildInputDecoration(
                        label: 'Last Name',
                        icon: Icons.person_outline,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Phone Number
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                ),
                decoration: _buildInputDecoration(
                  label: 'UK Mobile Number',
                  icon: Icons.phone_outlined,
                  hint: '07123 456789',
                ),
              ),

              const SizedBox(height: 16),

              // Date of Birth
              TextField(
                controller: _dobController,
                readOnly: true,
                onTap: () => _selectDateOfBirth(context),
                style: const TextStyle(
                  color: AppColors.textPrimary,
                ),
                decoration: _buildInputDecoration(
                  label: 'Date of Birth',
                  icon: Icons.calendar_today_outlined,
                ),
              ),

              const SizedBox(height: 16),

              // Email Address
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                ),
                decoration: _buildInputDecoration(
                  label: 'Email Address',
                  icon: Icons.email_outlined,
                ),
              ),

              const SizedBox(height: 16),

              // Password
              TextField(
                controller: _passwordController,
                obscureText: _isPasswordObscured,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                ),
                decoration: _buildInputDecoration(
                  label: 'Password (8+ chars, letter + number)',
                  icon: Icons.lock_outline,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _isPasswordObscured
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: AppColors.textSecondary,
                    ),
                    onPressed: () {
                      setState(() {
                        _isPasswordObscured = !_isPasswordObscured;
                      });
                    },
                  ),
                ),
              ),

              const SizedBox(height: 28),

              // Register Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryOrange,
                    padding: const EdgeInsets.symmetric(
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _isLoading ? null : _handleRegister,
                  child: _isLoading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Register',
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

  InputDecoration _buildInputDecoration({
    required String label,
    required IconData icon,
    Widget? suffixIcon,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.textSecondary),
      labelStyle: const TextStyle(
        color: AppColors.textSecondary,
      ),
      prefixIcon: Icon(
        icon,
        color: AppColors.textSecondary,
      ),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: AppColors.cardSurface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }
}
