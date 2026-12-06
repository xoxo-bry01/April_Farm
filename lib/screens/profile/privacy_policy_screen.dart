import 'package:flutter/material.dart';
import '../../app_colours.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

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
          'Privacy Policy',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: const SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Section(
                title: '1. What we collect',
                body:
                    'When you create an account we collect your name, email address and phone number. We also store your bookings, horses, livery records, saved payment methods (last four digits only) and notification preferences.',
              ),
              _Section(
                title: '2. How we use it',
                body:
                    'We use your details to run your bookings, manage livery, send booking confirmations and updates, and to contact you about your account. We do not sell your details to anyone.',
              ),
              _Section(
                title: '3. Photos',
                body:
                    'If you add a photo of a horse, it is stored in April Farm storage and shown in the app to you and to yard staff who manage that horse.',
              ),
              _Section(
                title: '4. How your data is stored',
                body:
                    'Your data is stored securely with our database provider, Supabase. Only you can see your own bookings, horses and payment methods. Yard staff can see the bookings and records they need to run the yard.',
              ),
              _Section(
                title: '5. Your rights',
                body:
                    'You can ask to see, correct or delete your personal data at any time by contacting April Farm. You can also delete your horses and saved cards yourself in the app.',
              ),
              _Section(
                title: '6. Contact',
                body:
                    'Questions about your data? Email admin@aprilfarm.com or call April Farm on 07989 436059.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final String body;

  const _Section({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}