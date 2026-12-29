import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app_colours.dart';
import 'auth_gate.dart';
import 'onboarding_screen.dart';

class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({super.key, this.email});

  /// Passed from Register/AuthGate because a brand-new signup may
  /// not have a session yet, so currentUser can be null.
  final String? email;

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  bool _isLoading = false;

  Future<void> _resendEmail() async {
    final email = widget.email ??
        Supabase.instance.client.auth.currentUser?.email;

    if (email == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No active user session found to resend email.'),
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await Supabase.instance.client.auth.resend(
        type: OtpType.signup,
        email: email,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Verification email sent again. Check your inbox.'),
        ),
      );
    } on AuthException catch (error) {
      if (!mounted) return;
      final message = error.message.toLowerCase();
      final rateLimited = (error.code ?? '').contains('rate_limit') ||
          message.contains('rate limit') ||
          message.contains('too many') ||
          (message.contains('wait') && message.contains('second'));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            rateLimited
                ? 'Too many emails just now. Wait a minute, '
                    'then tap Resend again.'
                : error.message,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Something went wrong. Please try again.'),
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

  /// "I have verified" must actually check. Refresh the session
  /// and only continue when Supabase says the email is confirmed;
  /// AuthGate then still checks the account role.
  Future<void> _proceedToOnboarding() async {
    setState(() => _isLoading = true);
    try {
      final response =
          await Supabase.instance.client.auth.refreshSession();
      final user = response.user ??
          Supabase.instance.client.auth.currentUser;
      if (!mounted) return;
      if (user == null || user.emailConfirmedAt == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Not verified yet. Open the link in your email, '
              'then go back and log in.',
            ),
          ),
        );
        return;
      }
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const OnboardingScreen()),
        (route) => false,
      );
    } catch (e) {
      debugPrint('Could not check email verification: $e');
      if (!mounted) return;
      // No session (came here from login/register): clicking the
      // email link confirms the account in Supabase even if the
      // localhost redirect page cannot load on a phone. The way
      // in is back to login, not this button.
      final noSession =
          Supabase.instance.client.auth.currentUser == null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            noSession
                ? 'If you have clicked the email link, tap '
                    'Back to login and sign in. The link may '
                    'show an error page on a phone, but it '
                    'still verifies you.'
                : 'Could not check verification yet. '
                    'Open the email link, then try again.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _logOut() async {
    await Supabase.instance.client.auth.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthGate()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(
          color: AppColors.orangeSoft,
        ),
        title: const Text(
          'Email Verification',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.primaryOrange.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.mark_email_unread_outlined,
                  size: 64,
                  color: AppColors.primaryOrange,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Verify your email',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                widget.email == null
                    ? 'We have sent a verification link to your email address. Please check your inbox and confirm your account to continue.'
                    : 'We have sent a verification link to ${widget.email}. Check that inbox, click the link, then go back and log in.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 40),

              // I've Verified / Continue Button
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
                  onPressed: _proceedToOnboarding,
                  child: const Text(
                    'I Have Verified My Email',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Resend Email Button
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: _isLoading ? null : _resendEmail,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primaryOrange,
                          ),
                        )
                      : const Text(
                          'Resend Verification Email',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
              TextButton(
                onPressed: _isLoading
                    ? null
                    : () {
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        } else {
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(
                              builder: (_) => const AuthGate(),
                            ),
                            (route) => false,
                          );
                        }
                      },
                child: const Text(
                  'Back to login',
                  style: TextStyle(
                    color: AppColors.orangeSoft,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: _isLoading ? null : _logOut,
                child: const Text(
                  'Log out',
                  style: TextStyle(
                    color: AppColors.orangeSoft,
                    fontWeight: FontWeight.w600,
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
